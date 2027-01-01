import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../acervo/acervo.dart';
import '../aparencia.dart';
import '../acervo/nome.dart';
import '../biblioteca/icones.dart';
import '../arquivos/android.dart' show aoApertarVolume, usarBotoesDeVolume;
import '../arquivos/container.dart';
import '../arquivos/fonte.dart';
import '../tema.dart';
import 'ajustes.dart';
import 'conforto.dart';
import 'continuo.dart';
import 'estados.dart';
import 'grade.dart';
import 'mao.dart';
import 'miniaturas.dart';
import 'moldura.dart';
import 'paginas.dart';
import 'quadros.dart';
import 'regua.dart';
import 'tom.dart';
import 'virada.dart';
import '../estilos/textos.dart';

/// Uma imagem pronta para a tela: uma página, ou duas lado a lado.
class _Folha {
  _Folha(this.imagem, this.tamanho, [this.lombada, this.so = 0]);

  final ui.Image imagem;
  final Size tamanho;

  /// Fração da largura onde as duas páginas se encontram.
  final double? lombada;

  /// Livro fechado: 1 só tem a metade direita (capa), -1 só a esquerda
  /// (última página sozinha), 0 as duas.
  final int so;
}

/// Uma troca de página em andamento.
class _Virada {
  _Virada(this.folha, this.onde, {required this.voltando});

  /// O que estava na tela e o lugar.
  final _Folha folha;
  final Rect onde;
  final bool voltando;

  Lado get lado => Lado(folha.imagem, onde, folha.lombada);
}

class _SoAPagina extends CustomClipper<Rect> {
  _SoAPagina(this.onde);

  final Rect onde;

  @override
  Rect getClip(Size size) => onde;

  @override
  bool shouldReclip(_SoAPagina a) => a.onde != onde;
}

/// Leitor de teste. O comportamento de zoom, rolagem e mouse segue o do
/// YACReader (GPL-3.0): o zoom vale para todas as páginas e mira no cursor, a
/// roda rola antes de virar e arrastar move a página.
///
/// A posição e o tamanho da página são calculados aqui, sem rolagens do
/// Flutter, para zoom e deslocamento mudarem juntos no mesmo quadro.
class Leitor extends StatefulWidget {
  const Leitor({
    super.key,
    this.initialPath,
    this.acervo,
    this.direcaoPadrao,
    this.fila,
  });

  /// Ordem de leitura de uma coleção: manda na próxima edição.
  final List<Obra>? fila;

  /// Passa na frente do tipo da biblioteca. Nulo, vale o [Acervo.direcaoDe].
  /// Nos dois casos, a escolha da pessoa e o arquivo mandam mais.
  final Direcao? direcaoPadrao;

  final String? initialPath;

  /// Guarda onde a pessoa parou; sem ele a leitura não é lembrada.
  final Acervo? acervo;

  @override
  State<Leitor> createState() => _LeitorState();
}

class _LeitorState extends State<Leitor> with TickerProviderStateMixin {
  /// Segundos para percorrer cerca de 63% do caminho que falta.
  static const _suavidade = .06;
  static const _borda = 16.0;
  static const _chaveDasZonas = 'zonas_vistas';
  static const _chaveDasZonasManga = 'zonas_vistas_manga';
  static const _zoomMin = .3;
  static const _zoomMax = 5.0;
  static const _chave = 'transicao';
  static const _chaveDoRitmo = 'ritmo';
  static const _chaveDupla = 'dupla';
  static const _chaveDaCor = 'cor_da_capa';

  Direcao? _escolhida; // à mão, para este arquivo
  bool _declarado = false; // o arquivo diz que é mangá
  Direcao _daBiblioteca = Direcao.ocidental;

  Direcao get _automatica =>
      _declarado ? Direcao.manga : widget.direcaoPadrao ?? _daBiblioteca;

  bool get _rtl => (_escolhida ?? _automatica) == Direcao.manga;

  /// Sinal do eixo horizontal nos efeitos.
  double get _s => _rtl ? -1 : 1;

  /// Webtoon: rolagem contínua, feita em [LeitorContinuo].
  bool get _vertical => (_escolhida ?? _automatica) == Direcao.webtoon;
  bool get _duplaViva => _dupla && !_vertical;
  final _rolagem = ControleContinuo();
  final _tom = TomDaLeitura();
  final _conforto = Conforto();
  final _telaAcesa = TelaAcesa();
  late final AnimationController _sozinho;
  bool _semMargens = false; // como as páginas prontas foram feitas

  ({Offset ponto, bool dedo})? _lupa;
  int? _volta; // de onde a pessoa saltou
  Timer? _relogioDaVolta;
  bool _fimDaRolagem = false;

  bool _dupla = false;
  final _duplas = <int, _Folha>{}; // pelo índice da primeira página

  Ritmo _ritmo = Ritmo.normal;

  Transicao _transicao = Transicao.folhear;
  ui.FragmentShader? _shader;
  _Virada? _virada;
  late final AnimationController _virando;
  // Criada uma vez: cada CurvedAnimation se pendura no controlador.
  late final _curvaDaFolha = CurvedAnimation(
    parent: _virando,
    curve: const Cubic(.3, .1, .25, 1),
  );
  bool _apressada = false; // a folha no ar já foi acelerada
  int _pendentes = 0; // passos pedidos enquanto uma folha ainda virava

  Paginas? _paginas;
  final _prontas = <int, _Folha>{};
  final _preparando = <int>{};
  final _falhas = <int>{};
  Size _tela = Size.zero;

  int _atual = 0;
  int _visivel = 0; // segue na tela até a atual ficar pronta
  double _zoom = 1; // 1 = página inteira na tela
  double _zoomAlvo = 1;
  bool _largura = false;
  Offset? _pos; // canto da página; nulo = posição inicial
  double? _yAlvo; // destino da rolagem
  Offset _ancora = Offset.zero; // ponto que fica parado no zoom
  bool _doFim = false;
  bool _naBorda = false; // a roda já bateu no fim uma vez
  late final Ticker _relogio;
  Duration _ultimo = Duration.zero;

  bool _fixos = false; // barras abertas por Esc ou toque
  bool _porBorda = false; // barras abertas pelo mouse na borda
  bool _sobreBarras = false; // ponteiro ou dedo nos controles
  Timer? _sumico; // os controles vão embora sozinhos
  bool _semCursor = false;
  bool _arrastando = false;
  Offset? _mouse;
  Timer? _cursor;
  double _zoomDaPinca = 1;
  bool _abrindo = false;
  String? _erro;

  late final AppLifecycleListener _saida;

  Tamanho _tamanho = Tamanho.inteira;
  _Folha? _demo; // vizinha mostrada só na prévia da virada

  bool get _abertas => _fixos || _porBorda;

  static const _larguraDaTira = 92.0;
  static const _margemMinima = 92.0;
  static const _larguraMaximaDasAcoes = 216.0;

  /// Faixa preta de cada lado da página, na largura de agora.
  double get _margem {
    if (_vertical) return _rolagem.margem(_tela.width);
    final f = _folha;
    if (f == null) return 0;
    return (_tela.width - _medida(f).width) / 2;
  }

  /// Com faixa preta sobrando, os controles moram nas laterais e nada fica
  /// sobre a arte. Sem ela, barras finas por cima.
  bool get _temLaterais =>
      (_vertical || !_largura) &&
      _tela.height >= 360 &&
      _margem >= _margemMinima;

  double get _larguraDasAcoes => math.min(_margem, _larguraMaximaDasAcoes);

  void _contarSumico() {
    _sumico?.cancel();
    _sumico = Timer(const Duration(milliseconds: 3200), () {
      if (mounted && !_sobreBarras) _esconderBarras();
    });
  }

  void _esconderBarras() {
    _sumico?.cancel();
    _sobreBarras = false;
    if (!_abertas) return;
    setState(() => _fixos = _porBorda = false);
  }

  void _trocarBarras() {
    if (_abertas) return _esconderBarras();
    setState(() => _fixos = true);
    _contarSumico();
  }

  /// Enquanto o ponteiro ou o dedo está nos controles, eles ficam.
  Widget _segurar(Widget filho) => MouseRegion(
    onEnter: (_) {
      _sobreBarras = true;
      _sumico?.cancel();
    },
    onExit: (_) {
      _sobreBarras = false;
      _contarSumico();
    },
    child: Listener(
      onPointerDown: (_) => _sumico?.cancel(),
      onPointerUp: (e) {
        if (e.kind != PointerDeviceKind.mouse) _contarSumico();
      },
      child: filho,
    ),
  );

  Obra? _obra;
  Color? _destaque; // nulo até a capa chegar
  bool _corDaCapa = false; // escolha dos ajustes; o padrão é a cor do app
  Color _corDoApp = Cores.escuro.primary;
  Miniaturas? _miniaturas;
  var _marcadas = <int>{};
  String _aviso = '';
  bool _avisando = false;
  Timer? _relogioDoAviso;
  bool _fim = false; // o fim da edição está aberto
  double _proporcao = 2 / 3; // da última página boa

  bool _zonas = false; // camada que ensina as zonas de toque
  bool _zonasSaindo = false;
  bool _zonasVistas = true;
  bool _zonasVistasManga = true;
  Timer? _relogioDasZonas;

  /// Contexto de dentro do tema do leitor, para menus e painéis.
  final _dentro = GlobalKey();

  static bool get _celular =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    if (_celular) {
      unawaited(
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
      );
    }
    // Fechar a janela também precisa apagar o que foi extraído.
    _saida = AppLifecycleListener(
      onExitRequested: () async {
        await _paginas?.fechar();
        return ui.AppExitResponse.exit;
      },
    );
    _relogio = createTicker(_passo);
    _virando = AnimationController(vsync: this)
      ..addStatusListener((estado) {
        if (estado != AnimationStatus.completed) return;
        setState(_encerrarVirada);
        if (_pendentes == 0) {
          _retomar();
          return;
        }
        final sentido = _pendentes.sign;
        final resto = _pendentes - sentido;
        _passar(sentido, doFim: sentido < 0, apressado: true);
        _pendentes = resto;
      });
    _rolagem.addListener(() => setState(() {}));
    _sozinho =
        AnimationController(
          vsync: this,
          // É tempo de leitura, não enfeite: vale também sem animações.
          animationBehavior: AnimationBehavior.preserve,
        )..addStatusListener((estado) {
          if (estado == AnimationStatus.completed) _passarSozinho();
        });
    _conforto.addListener(_mudouOConforto);
    unawaited(_conforto.carregar());
    aoApertarVolume = (sentido) {
      if (!mounted || !(ModalRoute.isCurrentOf(context) ?? true)) return;
      sentido > 0 ? _avancar() : _voltar();
    };
    unawaited(_rolagem.carregar());
    unawaited(_tom.carregar());
    _preparativos();
    final inicial = widget.initialPath;
    if (inicial != null) _abrir(inicial);
  }

  // Conforto.

  void _mudouOConforto() {
    usarBotoesDeVolume(_conforto.volume);
    _conforto.telaAcesa && _paginas != null
        ? _telaAcesa.renovar()
        : _telaAcesa.soltar();
    if (_semMargens != _conforto.semMargens) {
      _semMargens = _conforto.semMargens;
      _refazerPaginas();
    }
    _contarSozinho();
    setState(() {});
  }

  /// As páginas prontas não servem mais: são preparadas de novo.
  void _refazerPaginas() {
    if (_paginas == null || _vertical) return;
    _parar();
    _virando.stop();
    setState(() {
      _encerrarVirada();
      _pendentes = 0;
      _descartarTudo();
      _pos = null;
    });
    _carregar();
  }

  /// Recomeça a contagem da página, ou para quando não é a hora.
  void _contarSozinho() {
    if (!_conforto.sozinho || _paginas == null) {
      _sozinho.stop();
      _sozinho.value = 0;
      return;
    }
    _sozinho.duration = Duration(seconds: _conforto.intervalo);
    _sozinho.forward(from: 0);
  }

  void _passarSozinho() {
    // Com um painel na frente ou a lupa na mão, a página espera.
    final livre =
        (ModalRoute.isCurrentOf(context) ?? true) &&
        _lupa == null &&
        !_abertas &&
        _visivel == _atual;
    if (livre) {
      final ultima = _vertical
          ? _fimDaRolagem
          : _seguinte(_atual) >= _paginas!.total;
      if (ultima) return _conforto.passarSozinho(null);
      final antes = _atual;
      _avancar();
      // Virou: [_lembrar] já recomeçou a contagem.
      if (antes != _atual) return;
    }
    _contarSozinho();
  }

  void _alternarSozinho() {
    if (_paginas == null) return;
    _conforto.passarSozinho(_conforto.sozinho ? null : _conforto.intervalo);
    _avisar(
      _conforto.sozinho
          ? tr('Passando a cada {0} s', [_conforto.intervalo])
          : tr('Parou de passar sozinho'),
    );
  }

  /// A página a que se volta depois de um salto. Arrastar a régua dá muitos
  /// saltos seguidos: vale o lugar de antes do primeiro.
  void _lembrarVolta(int destino) {
    if ((destino - _atual).abs() <= 2) return;
    _volta ??= _atual;
    if (_volta == destino) _volta = null;
    _relogioDaVolta?.cancel();
    _relogioDaVolta = Timer(const Duration(seconds: 8), () {
      if (mounted) setState(() => _volta = null);
    });
  }

  void _voltarAoLugar() {
    final volta = _volta;
    if (volta == null) return;
    _relogioDaVolta?.cancel();
    _ir(volta, salto: false);
    setState(() => _volta = null);
  }

  void _abrirLupa(Offset ponto, {required bool dedo}) {
    final f = _folha;
    if (f == null || _virada != null || _vertical) return;
    setState(() => _lupa = (ponto: ponto, dedo: dedo));
    // A lente pede os detalhes que a página na tela não precisava.
    final paginas = _paginas!;
    for (final i in [_visivel, if (_duplaViva) _visivel + 1]) {
      final pronta = _prontas[i];
      if (pronta == null || _preparando.contains(i)) continue;
      final tem = pronta.imagem.width / pronta.tamanho.width;
      if (tem >= _tetoDe(pronta.tamanho) - .03) continue;
      _preparando.add(i);
      unawaited(_preparar(paginas, i, inteira: true));
    }
  }

  void _moverLupa(Offset ponto) {
    final l = _lupa;
    if (l != null) setState(() => _lupa = (ponto: ponto, dedo: l.dedo));
  }

  void _fecharLupa() {
    if (_lupa != null) setState(() => _lupa = null);
  }

  /// Acabou a animação: as vizinhas que esperavam podem ser preparadas.
  void _retomar() {
    final paginas = _paginas;
    if (paginas == null || _vertical) return;
    unawaited(_trabalhar(paginas));
    _afinar();
  }

  @override
  void dispose() {
    _sumico?.cancel();
    _saida.dispose();
    _cursor?.cancel();
    _relogioDoAviso?.cancel();
    _relogioDasZonas?.cancel();
    _miniaturas?.fechar();
    if (_celular) {
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
    aoApertarVolume = null;
    usarBotoesDeVolume(false);
    _telaAcesa.soltar();
    _relogioDaVolta?.cancel();
    _sozinho.dispose();
    _conforto.dispose();
    _relogio.dispose();
    _rolagem.dispose();
    _tom.dispose();
    _curvaDaFolha.dispose();
    _virando.dispose();
    _encerrarVirada();
    _descartarTudo();
    _shader?.dispose();
    _paginas?.fechar();
    super.dispose();
  }

  Future<void> _preparativos() async {
    final guardado = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _transicao =
          Transicao.values.asNameMap()[guardado.getString(_chave)] ??
          _transicao;
      _ritmo =
          Ritmo.values.asNameMap()[guardado.getString(_chaveDoRitmo)] ?? _ritmo;
      _dupla = guardado.getBool(_chaveDupla) ?? false;
      _corDaCapa = guardado.getBool(_chaveDaCor) ?? false;
      _zonasVistas = !_celular || (guardado.getBool(_chaveDasZonas) ?? false);
      _zonasVistasManga =
          !_celular || (guardado.getBool(_chaveDasZonasManga) ?? false);
    });
    if (_dupla && _paginas != null) _alternarDupla(true);
    try {
      final programa = await ui.FragmentProgram.fromAsset('shaders/folha.frag');
      if (!mounted) return;
      final shader = programa.fragmentShader();
      await aquecer(shader);
      // Até aqui a página desliza: melhor que engasgar.
      if (!mounted) return shader.dispose();
      _shader = shader;
      _ensaiar();
    } catch (e) {
      // Sem shader a página desliza; a leitura não para.
      debugPrint('Virada de folha indisponível: $e');
    }
  }

  bool _ensaiado = false;
  bool _ensaiando = false;
  double _passoDoEnsaio = .05;

  /// A placa de vídeo só monta o shader quando ele aparece na tela. Um quadro
  /// dele escondido atrás da página, com a leitura parada, tira esse engasgo
  /// da primeira virada.
  void _ensaiar() {
    if (_ensaiado || _shader == null || _prontas.length < 2) return;
    _ensaiado = true;
    Timer(const Duration(milliseconds: 350), () {
      if (!mounted || _virada != null) return;
      setState(() => _ensaiando = true);
      unawaited(_ensaiarAteOFim());
    });
  }

  Future<void> _ensaiarAteOFim() async {
    for (final t in const [.05, .5, .95]) {
      _passoDoEnsaio = t;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || _virada != null) break;
      setState(() {});
    }
    if (mounted) setState(() => _ensaiando = false);
  }

  /// No tamanho e no lugar da página, que a cobre: a placa prepara coisas
  /// diferentes para um desenho pequeno, e aí o engasgo continuava.
  Widget _ensaio(_Folha folha) {
    final medida = _medida(folha);
    final onde = _posicao(medida) & medida;
    final lado = Lado(folha.imagem, onde);
    // Com a próxima página: a primeira ida dela à placa também engasgava.
    final proxima = _prontas[_atual + 1]?.imagem;
    return ClipRect(
      clipper: _SoAPagina(onde.shift(_desvio(folha, onde))),
      child: CustomPaint(
        size: Size.infinite,
        painter: FolhaVirando(
          shader: _shader!,
          antiga: lado,
          nova: proxima == null ? lado : Lado(proxima, onde),
          fundo: Estilo.de(context).fundoDoLeitor,
          t: AlwaysStoppedAnimation(_passoDoEnsaio),
        ),
      ),
    );
  }

  Future<void> _escolherTransicao(Transicao nova) async {
    setState(() => _transicao = nova);
    await (await SharedPreferences.getInstance()).setString(_chave, nova.name);
  }

  Color get _cor => _corDaCapa ? _destaque ?? _corDoApp : _corDoApp;

  Future<void> _escolherCor(bool daCapa) async {
    setState(() => _corDaCapa = daCapa);
    final guardado = await SharedPreferences.getInstance();
    await guardado.setBool(_chaveDaCor, daCapa);
  }

  void _avisar(String texto) {
    if (_paginas == null) return;
    _relogioDoAviso?.cancel();
    _relogioDoAviso = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _avisando = false);
    });
    setState(() {
      _aviso = texto;
      _avisando = true;
    });
  }

  void _descartarTudo() {
    for (final f in [..._prontas.values, ..._duplas.values]) {
      f.imagem.dispose();
    }
    _prontas.clear();
    _duplas.clear();
  }

  /// Uma página ou quadrinho aberto.
  Future<void> _alternarDupla(bool dupla) async {
    _parar();
    _virando.stop();
    setState(() {
      _encerrarVirada();
      _pendentes = 0;
      _dupla = dupla;
      _atual = _visivel = _encaixar(_atual);
      _pos = null;
      _doFim = false;
    });
    if (_paginas != null) {
      _carregar();
      // Só a revista aberta precisa saber quais páginas são largas.
      if (_duplaViva) unawaited(_medirPaginas(_paginas!));
    }
    final guardado = await SharedPreferences.getInstance();
    await guardado.setBool(_chaveDupla, dupla);
  }

  // Quadrinho aberto: a capa fica sozinha, depois vão os pares; página larga
  // (que já é dupla) ocupa a tela toda.

  final _largas = <int>{}; // vale para o livro todo, não só a janela

  bool _larga(int i) => _largas.contains(i);

  Future<void> _medirPaginas(Paginas paginas) async {
    for (var i = 0; i < paginas.total; i++) {
      final sabida = paginas.deitada(i);
      if (sabida != null) {
        if (sabida) _largas.add(i);
        continue;
      }
      try {
        final b = await ui.ImmutableBuffer.fromUint8List(
          await paginas.medir(i),
        );
        try {
          final d = await ui.ImageDescriptor.encoded(b);
          if (_paginas == paginas && d.width > d.height) _largas.add(i);
          d.dispose();
        } finally {
          b.dispose();
        }
      } catch (_) {}
      if (!mounted || _paginas != paginas) return;
    }
  }

  int _inicioDe(int i) {
    var j = 0;
    while (_seguinte(j) <= i) {
      j = _seguinte(j);
    }
    return j;
  }

  bool _emPar(int i) =>
      i > 0 &&
      i + 1 < _paginas!.total &&
      !_larga(i) &&
      !_larga(i + 1) &&
      // Página ilegível não pode esconder a vizinha boa.
      !_falhas.contains(i) &&
      !_falhas.contains(i + 1);

  int _encaixar(int i) => _duplaViva ? _inicioDe(i) : i;

  int _seguinte(int i) => i + (_duplaViva && _emPar(i) ? 2 : 1);

  int _anteriorDe(int i) => !_duplaViva || i == 0 ? i - 1 : _inicioDe(i - 1);

  /// O que aparece a partir da página [i]; nulo enquanto não está pronto.
  _Folha? _vista(int i) {
    final f = _prontas[i];
    if (!_dupla || f == null) return f;
    // Página larga é um quadrinho aberto: também vira na lombada.
    if (_larga(i)) {
      return _duplas[i] ??= _Folha(f.imagem.clone(), f.tamanho, .5);
    }
    final total = _paginas!.total;
    if (i == 0) {
      return total == 1 ? f : (_duplas[i] ??= _emOrdem(null, f));
    }
    // Sobrou uma no fim: é o livro fechando.
    if (i + 1 >= total) return _duplas[i] ??= _emOrdem(f, null);
    final outra = _prontas[i + 1];
    if (outra == null) return _falhas.contains(i + 1) ? f : null;
    if (_larga(i + 1)) return f;
    return _duplas[i] ??= _emOrdem(f, outra);
  }

  /// [antes] é lida primeiro: fica à esquerda, ou à direita no mangá.
  _Folha _emOrdem(_Folha? antes, _Folha? depois) =>
      _rtl ? _compor(depois, antes) : _compor(antes, depois);

  /// Junta duas páginas numa imagem. Faltando uma, o livro está fechado.
  _Folha _compor(_Folha? esquerda, _Folha? direita) {
    final altura = math.max(
      esquerda?.tamanho.height ?? 0,
      direita?.tamanho.height ?? 0,
    );
    double largura(_Folha f) => f.tamanho.width * altura / f.tamanho.height;
    final le = largura((esquerda ?? direita)!);
    final ld = largura((direita ?? esquerda)!);
    // As páginas podem estar reduzidas: a montagem não inventa pixels.
    final escala = math.min(
      1.0,
      [
        for (final f in [?esquerda, ?direita]) f.imagem.height / altura,
      ].reduce(math.max),
    );
    final gravador = ui.PictureRecorder();
    final tela = Canvas(gravador)..scale(escala);
    void desenhar(_Folha f, double x, double w) => tela.drawImageRect(
      f.imagem,
      Rect.fromLTWH(
        0,
        0,
        f.imagem.width.toDouble(),
        f.imagem.height.toDouble(),
      ),
      Rect.fromLTWH(x, 0, w, altura),
      Paint()..filterQuality = FilterQuality.medium,
    );
    if (esquerda != null) desenhar(esquerda, 0, le);
    if (direita != null) desenhar(direita, le, ld);
    final quadro = gravador.endRecording();
    final imagem = quadro.toImageSync(
      math.max(1, ((le + ld) * escala).round()),
      math.max(1, (altura * escala).round()),
    );
    quadro.dispose();
    return _Folha(
      imagem,
      Size(le + ld, altura),
      le / (le + ld),
      esquerda == null ? 1 : (direita == null ? -1 : 0),
    );
  }

  Future<void> _escolherRitmo(Ritmo novo) async {
    setState(() => _ritmo = novo);
    final guardado = await SharedPreferences.getInstance();
    await guardado.setString(_chaveDoRitmo, novo.name);
  }

  /// Folha no telefone, painel à direita no computador.
  Future<void> _ajustar() async {
    if (_paginas == null) return;
    if (_vertical) {
      await mostrarAjustesContinuos(
        _dentro.currentContext!,
        controle: _rolagem,
        tom: _tom,
        conforto: _conforto,
        direcao: _escolhida,
        escolherDirecao: _escolherDirecao,
      );
      return;
    }
    await mostrarAjustes(
      _dentro.currentContext!,
      ler: () => Ajustes(
        dupla: _dupla,
        tamanho: _tamanho,
        transicao: _transicao,
        ritmo: _ritmo,
        corDaCapa: _corDaCapa,
        direcao: _escolhida,
        automatica: _automatica,
      ),
      direcao: (v) {
        _escolherDirecao(v);
        _demonstrar();
      },
      corDaCapa: _escolherCor,
      temaAtual: () => _temaDoLeitor(_cor),
      dupla: (v) {
        if (v != _dupla) _alternarDupla(v);
      },
      tamanho: (v) {
        _cancelarDemo();
        switch (v) {
          case Tamanho.inteira:
            _zoomFixo(largura: false);
          case Tamanho.largura:
            _zoomFixo(largura: true);
          case Tamanho.altura:
            _ajustarAltura();
          case Tamanho.real:
            _tamanhoReal();
          case Tamanho.livre:
        }
      },
      transicao: (v) {
        _escolherTransicao(v);
        _demonstrar();
      },
      ritmo: (v) {
        _escolherRitmo(v);
        _demonstrar();
      },
      verDeNovo: _demonstrar,
      tom: _tom,
      conforto: _conforto,
    );
    if (!mounted) return;
    _cancelarDemo();
    // Trocou para mangá: as zonas aparecem com o painel já fora da frente.
    if (_paginas != null && _rtl && !_zonasVistasManga) {
      setState(_ensinarZonas);
    }
  }

  /// Escolhas da Aparência que valem na leitura.
  bool _opcao(String chave) =>
      context.getInheritedWidgetOfExactType<ComAparencia>()?.notifier?.ligado(
        chave,
      ) ??
      false;

  /// Troca o sentido na hora, mantendo a página.
  void _escolherDirecao(Direcao? nova) {
    final paginas = _paginas;
    if (paginas == null || nova == _escolhida) return;
    final antes = _rtl;
    _parar();
    _virando.stop();
    setState(() {
      _encerrarVirada();
      _pendentes = 0;
      _escolhida = nova;
      // Os pares montados estão na ordem antiga.
      if (_rtl != antes) {
        for (final f in _duplas.values) {
          f.imagem.dispose();
        }
        _duplas.clear();
        _pos = null;
      }
    });
    // A rolagem contínua não usa as páginas preparadas; fora dela, precisa.
    if (_vertical) {
      _descartarTudo();
    } else {
      _atual = _visivel = _encaixar(_atual);
      _carregar();
      if (_duplaViva) unawaited(_medirPaginas(paginas));
    }
    unawaited(
      widget.acervo?.guardarSentido(
        paginas.path,
        nova?.name,
        porArquivo: _opcao('sentidoPorArquivo'),
      ),
    );
  }

  /// Roda a virada uma vez com a página aberta, sem trocar de página.
  void _demonstrar() {
    final paginas = _paginas;
    if (paginas == null) return;
    _cancelarDemo();
    final saindo = _folha;
    if (_virada != null ||
        saindo == null ||
        _visivel != _atual ||
        _transicao == Transicao.instantaneo ||
        MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    var vizinha = _seguinte(_atual);
    var f = vizinha < paginas.total ? _vista(vizinha) : null;
    if (f == null) {
      vizinha = _anteriorDe(_atual);
      f = vizinha >= 0 ? _vista(vizinha) : null;
    }
    if (f == null) return;
    final outra = _Folha(f.imagem.clone(), f.tamanho, f.lombada, f.so);
    setState(() {
      _virada = _Virada(
        _Folha(
          saindo.imagem.clone(),
          saindo.tamanho,
          saindo.lombada,
          saindo.so,
        ),
        _posicao(_medida(saindo)) & _medida(saindo),
        voltando: vizinha < _atual,
      );
      _demo = outra;
      _curvaDaFolha.curve = const Cubic(.3, .1, .25, 1);
      _virando.duration = Duration(milliseconds: _ritmo.milissegundos);
      _virando.forward(from: 0);
    });
  }

  void _cancelarDemo() {
    if (_demo == null) return;
    _virando.stop();
    setState(_encerrarVirada);
    _retomar();
  }

  // Marcadores.

  /// Na revista aberta vale o par inteiro.
  bool get _marcada =>
      _marcadas.contains(_atual) ||
      (_seguinte(_atual) - _atual > 1 && _marcadas.contains(_atual + 1));

  void _alternarMarcador() {
    final paginas = _paginas;
    if (paginas == null) return;
    setState(() {
      if (_marcada) {
        _marcadas.remove(_atual);
        if (_seguinte(_atual) - _atual > 1) _marcadas.remove(_atual + 1);
      } else {
        _marcadas.add(_atual);
      }
    });
    unawaited(widget.acervo?.guardarMarcadores(paginas.path, {..._marcadas}));
  }

  /// Pela tecla ou pelo menu, o resultado aparece no aviso do alto.
  void _marcarPeloTeclado() {
    if (_paginas == null) return;
    _alternarMarcador();
    _avisar(_marcada ? tr('Página marcada') : tr('Marcador removido'));
  }

  void _proximoMarcador() {
    final ordem = _marcadas.toList()..sort();
    if (ordem.isEmpty) return;
    final depois = _seguinte(_atual);
    _ir(ordem.firstWhere((i) => i >= depois, orElse: () => ordem.first));
  }

  Future<void> _irPara() async {
    final paginas = _paginas;
    if (paginas == null) return;
    final escolhida = await mostrarGrade(
      _dentro.currentContext!,
      miniaturas: _miniaturas!,
      total: paginas.total,
      atual: _atual,
      marcadas: {..._marcadas},
      rtl: _rtl,
    );
    if (mounted && escolhida != null && _paginas == paginas) _ir(escolhida);
  }

  /// Um quadro por vez, na ordem da leitura.
  Future<void> _lerPorQuadros() async {
    final paginas = _paginas;
    if (paginas == null || _vertical) return;
    _esconderBarras();
    final saida = await lerQuadroAQuadro(
      _dentro.currentContext!,
      paginas: paginas,
      pagina: _atual,
      rtl: _rtl,
      tom: _tom,
    );
    if (!mounted || saida == null || _paginas != paginas) return;
    _ir(saida.pagina);
    if (saida.fim) await _fimDeEdicao();
  }

  // Obra, cor da capa e fim da edição.

  Future<Obra> _obraDe(String path) async {
    for (final o in widget.acervo?.obras ?? const <Obra>[]) {
      if (o.path == path) return o;
    }
    // Aberto pelo sistema: monta a obra só com o que o caminho diz.
    final estado = await FileStat.stat(path);
    final pasta = estado.type == FileSystemEntityType.directory;
    return Obra(
      path,
      Nome.de(
        pasta ? p.basename(path) : p.basenameWithoutExtension(path),
        pasta: p.basename(p.dirname(path)),
      ),
      estado.modified,
    );
  }

  Future<void> _vestir(Paginas paginas) async {
    final obra = await _obraDe(paginas.path);
    if (!mounted || _paginas != paginas) return;
    setState(() => _obra = obra);
    final acervo = widget.acervo;
    if (acervo == null) return;
    final marcadas = await acervo.marcadores(paginas.path);
    if (!mounted || _paginas != paginas) return;
    // O que foi marcado enquanto carregava continua valendo.
    setState(
      () =>
          _marcadas = {..._marcadas, ...marcadas}
            ..removeWhere((i) => i >= paginas.total),
    );
    final capa = await acervo.capa(obra);
    if (mounted && _paginas == paginas && capa.cor != Acervo.corSemCapa) {
      // Capa sem cor devolve o amarelo do Frames: aí vale o destaque do app.
      final daCapa = destaqueDe(capa.cor);
      setState(
        () => _destaque = daCapa == Cores.escuro.primary ? null : daCapa,
      );
    }
  }

  /// Nome na tela enquanto a obra não chega.
  Nome _nomeDe(String path) => _obra?.path == path
      ? _obra!.nome
      : Nome.de(p.basenameWithoutExtension(path));

  Obra? _proximaDe(String path) {
    final fila = widget.fila;
    final naFila = fila?.indexWhere((o) => o.path == path) ?? -1;
    if (naFila >= 0) {
      return naFila + 1 < fila!.length ? fila[naFila + 1] : null;
    }
    for (final serie in widget.acervo?.series.values ?? const <List<Obra>>[]) {
      final i = serie.indexWhere((o) => o.path == path);
      if (i >= 0) return i + 1 < serie.length ? serie[i + 1] : null;
    }
    return null;
  }

  Future<void> _fimDeEdicao() async {
    if (_fim || !mounted) return;
    _fim = true;
    final navegador = Navigator.of(context);
    final temVolta = navegador.canPop();
    final proxima = _proximaDe(_paginas!.path);
    final escolha = await mostrarFimDeEdicao(
      _dentro.currentContext!,
      acervo: widget.acervo,
      proxima: proxima,
      temVolta: temVolta,
      rtl: _rtl,
    );
    _fim = false;
    if (!mounted) return;
    switch (escolha) {
      case DepoisDoFim.proxima:
        await _abrir(proxima!.path);
      case DepoisDoFim.sair:
        temVolta ? navegador.pop() : await _escolher();
      case null:
    }
  }

  // Zonas de toque da primeira vez.

  void _ensinarZonas() {
    final chave = _rtl ? _chaveDasZonasManga : _chaveDasZonas;
    if (_rtl) {
      _zonasVistasManga = true;
    } else {
      _zonasVistas = true;
    }
    _zonas = true;
    _zonasSaindo = false;
    _relogioDasZonas?.cancel();
    _relogioDasZonas = Timer(
      const Duration(milliseconds: 2500),
      _dispensarZonas,
    );
    unawaited(
      SharedPreferences.getInstance().then((g) => g.setBool(chave, true)),
    );
  }

  void _dispensarZonas() {
    _relogioDasZonas?.cancel();
    if (mounted) setState(() => _zonasSaindo = true);
  }

  void _encerrarVirada() {
    _virada?.folha.imagem.dispose();
    _virada = null;
    _demo?.imagem.dispose();
    _demo = null;
  }

  Future<void> _escolher() async {
    final tipos = XTypeGroup(
      label: tr('Quadrinhos'),
      extensions: Fonte.extensoes,
    );
    final arquivo = await openFile(acceptedTypeGroups: [tipos]);
    if (arquivo != null) await _abrir(arquivo.path);
  }

  Future<void> _escolherPasta() async {
    final pasta = await getDirectoryPath();
    if (pasta != null) await _abrir(pasta);
  }

  var _pedido = 0; // só o último arquivo pedido vale
  String? _abrindoPath;

  Future<void> _abrir(String path) async {
    final pedido = ++_pedido;
    setState(() {
      _abrindoPath = path;
      _abrindo = true;
      _erro = null;
    });
    try {
      final paginas = await Paginas.abrir(path);
      if (!mounted || pedido != _pedido) {
        await paginas.fechar();
        return;
      }
      if (paginas.total == 0) {
        await paginas.fechar();
        throw ContainerException(path, tr('não há páginas nele'));
      }
      await widget.acervo?.lerGuardado();
      // O sentido é sabido antes da primeira página aparecer.
      final guardada = await widget.acervo?.sentidoDe(path);
      final declarado = await paginas.declaraManga();
      if (!mounted || pedido != _pedido) {
        await paginas.fechar();
        return;
      }
      _parar();
      _paginas?.fechar();
      _virando.stop();
      _pendentes = 0;
      // Quem terminou recomeça do início; os demais voltam onde pararam.
      final marca = widget.acervo?.progresso(path);
      // Na rolagem contínua, estar na última página não é ter terminado.
      final sentido =
          Direcao.values.asNameMap()[guardada] ??
          (declarado
              ? Direcao.manga
              : widget.direcaoPadrao ?? widget.acervo?.direcaoDe(path));
      final parou =
          marca == null ||
              (sentido == Direcao.webtoon
                  ? marca.noFim
                  : marca.pagina >= marca.total - 1)
          ? 0
          : marca.pagina.clamp(0, paginas.total - 1);
      _miniaturas?.fechar();
      _miniaturas = Miniaturas(paginas);
      setState(() {
        _marcadas = {};
        _destaque = null;
        _obra = null;
        _encerrarVirada();
        _descartarTudo();
        _preparando.clear();
        _falhas.clear();
        _largas.clear();
        _paginas = paginas;
        _escolhida = Direcao.values.asNameMap()[guardada];
        _declarado = declarado;
        // O que foi guardado já está lido, mesmo abrindo pelo sistema.
        _daBiblioteca = widget.acervo?.direcaoDe(path) ?? Direcao.ocidental;
        _atual = _visivel = _encaixar(parou);
        _pos = null;
        _doFim = false;
        _fimDaRolagem = false;
        _volta = null;
        _lupa = null;
      });
      _conforto.recomecar();
      _carregar();
      _lembrar();
      if (_duplaViva) unawaited(_medirPaginas(paginas));
      unawaited(_vestir(paginas));
    } catch (e) {
      if (!mounted || pedido != _pedido) return;
      _parar();
      _paginas?.fechar();
      final motivo = e is ContainerException
          ? trMotivo(e.reason)
          : tr('arquivo ilegível');
      _miniaturas?.fechar();
      _miniaturas = null;
      setState(() {
        _paginas = null;
        _erro = tr('Não consegui abrir {0}: {1}.', [p.basename(path), motivo]);
      });
    } finally {
      if (mounted && pedido == _pedido) setState(() => _abrindo = false);
    }
  }

  void _lembrar() {
    final paginas = _paginas;
    if (paginas == null) return;
    _conforto.chegou(_atual);
    if (_conforto.telaAcesa) _telaAcesa.renovar();
    _contarSozinho();
    unawaited(
      widget.acervo?.marcar(
        paginas.path,
        _atual,
        paginas.total,
        visiveis: !_vertical
            ? _seguinte(_atual) - _atual
            : (_fimDaRolagem ? 1 : 0),
      ),
    );
  }

  static const _ladoMaximo = 4096;

  void _rolouAte(int pagina, bool noFim) {
    setState(() {
      _atual = _visivel = pagina;
      _fimDaRolagem = noFim;
    });
    _lembrar();
  }

  Future<void> _fimDaContinua({required bool sozinho}) async {
    final proxima = _proximaDe(_paginas!.path);
    if (sozinho && proxima != null) return _abrir(proxima.path);
    await _fimDeEdicao();
  }

  /// Extrai e decodifica a vizinhança, para a virada não esperar nada.
  void _carregar() {
    // Na rolagem contínua cada página cuida de si.
    if (_vertical) return;
    final paginas = _paginas!;
    paginas.descartarLongeDe(_atual, dupla: _dupla);
    final janela = paginas.janela(_atual, dupla: _dupla);
    bool sai(int i, _Folha f) {
      final fora = !janela.contains(i) && i != _visivel;
      if (fora) f.imagem.dispose();
      return fora;
    }

    _prontas.removeWhere(sai);
    _duplas.removeWhere(sai);
    unawaited(_trabalhar(paginas));
  }

  int _trabalhando = 0;

  /// A página pedida vem primeiro e sozinha; depois as vizinhas, duas por vez.
  /// Com a folha no ar só trabalha quem está faltando na tela: decodificar
  /// durante a virada é o que a fazia engasgar.
  Future<void> _trabalhar(Paginas paginas) async {
    while (mounted && _paginas == paginas && !_vertical) {
      final falta = _faltaNaTela;
      if (!falta && (_virada != null || _trabalhando >= 2)) return;
      if (falta && _trabalhando >= 3) return;
      final i = paginas
          .janela(_atual, dupla: _dupla)
          .where(
            (i) =>
                !_prontas.containsKey(i) &&
                !_falhas.contains(i) &&
                !_preparando.contains(i),
          )
          .firstOrNull;
      if (i == null) return;
      if (_trabalhando > 0 && falta && !_daTela(i)) return;
      _preparando.add(i);
      _trabalhando++;
      try {
        // A segunda vaga é aberta aqui; a primeira segue no laço.
        if (!falta && _trabalhando < 2) unawaited(_trabalhar(paginas));
        await _preparar(paginas, i);
      } finally {
        _trabalhando--;
      }
    }
  }

  bool _daTela(int i) => i == _atual || (_duplaViva && i == _atual + 1);

  bool get _faltaNaTela {
    for (final i in [_atual, if (_duplaViva) _atual + 1]) {
      if (i < _paginas!.total &&
          !_prontas.containsKey(i) &&
          !_falhas.contains(i)) {
        return true;
      }
    }
    return false;
  }

  /// Quanto da página original a tela consegue mostrar, com folga para um
  /// pouco de zoom. Decodificar mais que isso só gasta memória e tempo.
  double _nitidezPara(Size tamanho, {bool agora = false}) {
    final tela = _tela.isEmpty ? MediaQuery.sizeOf(context) : _tela;
    final cabe = math.min(
      tela.width / tamanho.width,
      tela.height / tamanho.height,
    );
    final zoom = _largura
        ? tela.width / tamanho.width / cabe
        : math.max(1.0, _zoomAlvo);
    final precisa = cabe * zoom * MediaQuery.devicePixelRatioOf(context);
    return agora ? precisa : precisa * 1.25;
  }

  /// Depois do zoom, a página na tela é refeita com os detalhes que faltam.
  void _afinar() {
    final paginas = _paginas;
    if (paginas == null || _vertical || _virada != null) return;
    for (final i in [_visivel, if (_duplaViva) _visivel + 1]) {
      final f = _prontas[i];
      if (f == null || _preparando.contains(i)) continue;
      final tem = f.imagem.width / f.tamanho.width;
      if (tem >= _tetoDe(f.tamanho) - .01) continue;
      if (_nitidezPara(f.tamanho, agora: true) <= tem * 1.05) continue;
      _preparando.add(i);
      unawaited(_preparar(paginas, i, inteira: true));
    }
  }

  static double _tetoDe(Size tamanho) =>
      math.min(1, _ladoMaximo / tamanho.longestSide);

  Future<void> _preparar(Paginas paginas, int i, {bool inteira = false}) async {
    final aparar = _semMargens;
    bool vale() => mounted && _paginas == paginas && aparar == _semMargens;
    // Quem arrasta a barra deixa pedidos para trás: esses são descartados.
    bool perto() =>
        i == _visivel || paginas.janela(_atual, dupla: _dupla).contains(i);
    try {
      final dados = await paginas.ler(i);
      if (!vale() || !perto()) return;
      final buffer = await ui.ImmutableBuffer.fromUint8List(dados);
      Size tamanho;
      ui.Image? bruta;
      try {
        final descricao = await ui.ImageDescriptor.encoded(buffer);
        try {
          tamanho = Size(
            descricao.width.toDouble(),
            descricao.height.toDouble(),
          );
          if (!mounted || !vale() || !perto()) return;
          final teto = _tetoDe(tamanho);
          // Perto do tamanho original, reduzir não compensa.
          final nitidez = inteira || _nitidezPara(tamanho) > teto * .85
              ? teto
              : _nitidezPara(tamanho);
          final codec = await descricao.instantiateCodec(
            targetWidth: nitidez < 1
                ? math.max(1, (tamanho.width * nitidez).round())
                : null,
          );
          try {
            bruta = (await codec.getNextFrame()).image;
          } finally {
            codec.dispose();
          }
        } finally {
          descricao.dispose();
        }
      } finally {
        buffer.dispose();
      }
      if (!vale() || !perto()) {
        bruta.dispose();
        return;
      }
      final larga = tamanho.width > tamanho.height;
      var imagem = bruta;
      if (aparar) {
        (imagem, tamanho) = await apararMargens(imagem, tamanho);
        if (!vale() || !perto()) {
          imagem.dispose();
          return;
        }
      }
      void guardar() {
        _prontas.remove(i)?.imagem.dispose();
        _duplas.removeWhere((chave, f) {
          final usa = chave == i || chave + 1 == i;
          if (usa) f.imagem.dispose();
          return usa;
        });
        _prontas[i] = _Folha(imagem, tamanho);
        if (larga) _largas.add(i);
      }

      // Vizinha pronta não muda nada à vista: não precisa redesenhar.
      if (!_daTela(i) && i != _visivel && i != _visivel + 1) {
        guardar();
        return;
      }
      setState(() {
        guardar();
        _proporcao = tamanho.width / tamanho.height;
        if (!(_rtl ? _zonasVistasManga : _zonasVistas)) _ensinarZonas();
        if (_vista(_atual) != null || _falhas.contains(_atual)) {
          _visivel = _atual;
        }
      });
      _ensaiar();
    } catch (_) {
      // Qualquer falha aqui é página ilegível.
      if (!vale() || inteira) return;
      setState(() {
        _falhas.add(i);
        if (_vista(_atual) != null || _falhas.contains(_atual)) {
          _visivel = _atual;
        }
      });
    } finally {
      if (mounted && _paginas == paginas) _preparando.remove(i);
      // Mudou no meio: a página ainda é preciso, feita do jeito novo.
      if (mounted && _paginas == paginas && aparar != _semMargens) {
        unawaited(_trabalhar(paginas));
      }
    }
  }

  // Geometria da página visível.

  double _cabe(_Folha f) =>
      math.min(_tela.width / f.tamanho.width, _tela.height / f.tamanho.height);

  double _zoomDe(_Folha f) =>
      _largura ? _tela.width / f.tamanho.width / _cabe(f) : _zoom;

  Size _medida(_Folha f) => f.tamanho * (_cabe(f) * _zoomDe(f));

  /// Centraliza o que cabe e impede que o que não cabe saia da borda.
  Offset _limitar(Offset pos, Size s) {
    double eixo(double v, double pagina, double tela) =>
        pagina <= tela ? (tela - pagina) / 2 : v.clamp(tela - pagina, 0.0);
    return Offset(
      eixo(pos.dx, s.width, _tela.width),
      eixo(pos.dy, s.height, _tela.height),
    );
  }

  Offset _posicao(Size s) {
    final inicial = Offset(
      (_tela.width - s.width) / 2,
      _doFim ? _tela.height - s.height : 0,
    );
    return _limitar(_pos ?? inicial, s);
  }

  _Folha? get _folha => _paginas == null ? null : _demo ?? _vista(_visivel);

  /// O livro fechado fica no meio; ao abrir, desliza até a lombada centrar.
  Offset _desvio(_Folha f, Rect onde) {
    if (f.so == 0) return Offset.zero;
    final l = f.lombada!;
    final esquerda = f.so > 0 ? onde.left + onde.width * l : onde.left;
    final largura = onde.width * (f.so > 0 ? 1 - l : l);
    final sobra = _tela.width - largura;
    final destino = sobra >= 0 ? sobra / 2 : esquerda.clamp(sobra, 0.0);
    return Offset(destino - esquerda, 0);
  }

  // Animação.

  void _animar() {
    if (_relogio.isActive) return;
    _ultimo = Duration.zero;
    _relogio.start();
  }

  void _parar() {
    _relogio.stop();
    _zoomAlvo = _zoom;
    _yAlvo = null;
    _naBorda = false;
  }

  /// Aproxima zoom e rolagem dos destinos. Um novo giro da roda só muda o
  /// destino, então o movimento não recomeça nem dá tranco.
  void _passo(Duration agora) {
    final dt = math.max((agora - _ultimo).inMicroseconds / 1e6, 1 / 120);
    _ultimo = agora;
    final semMovimento = MediaQuery.disableAnimationsOf(context);
    final k = semMovimento ? 1.0 : 1 - math.exp(-dt / _suavidade);
    final f = _folha;
    var chegou = true;
    setState(() {
      if (f == null) {
        _zoom = _zoomAlvo;
        _yAlvo = null;
        return;
      }
      if (_zoom != _zoomAlvo) {
        final antes = _medida(f);
        final canto = _posicao(antes);
        final falta = _zoomAlvo - _zoom;
        _zoom = falta.abs() * (1 - k) < .002 ? _zoomAlvo : _zoom + falta * k;
        final depois = _medida(f);
        final rel = Offset(
          (_ancora.dx - canto.dx) / antes.width,
          (_ancora.dy - canto.dy) / antes.height,
        );
        _pos = _limitar(
          _ancora - Offset(rel.dx * depois.width, rel.dy * depois.height),
          depois,
        );
        chegou = _zoom == _zoomAlvo;
      }
      final destino = _yAlvo;
      if (destino != null) {
        final s = _medida(f);
        final de = _posicao(s);
        var y = de.dy + (destino - de.dy) * k;
        if ((destino - y).abs() < .5) {
          y = destino;
          _yAlvo = null;
        } else {
          chegou = false;
        }
        _pos = _limitar(Offset(de.dx, y), s);
      }
    });
    if (chegou) {
      _relogio.stop();
      _afinar();
    }
  }

  // Ações.

  /// Vira uma vez para frente (1) ou para trás (-1).
  void _passar(int sentido, {bool doFim = false, bool apressado = false}) {
    _esconderBarras();
    final paginas = _paginas;
    if (paginas == null) return;
    if (_vertical) return _rolagem.passar(sentido);
    _cancelarDemo();
    // Com a folha no ar, termina depressa e vira de novo em seguida.
    if (_virada != null) {
      // No máximo dois na fila: a roda girando não pode andar sozinha depois.
      _pendentes = (_pendentes + sentido).clamp(-2, 2);
      // Acelera uma vez só; recomeçar a cada toque segurava a folha no ar.
      if (!_apressada) {
        _apressada = true;
        _virando.animateTo(1, duration: const Duration(milliseconds: 160));
      }
      return;
    }
    final destino = sentido > 0 ? _seguinte(_atual) : _anteriorDe(_atual);
    if (destino >= paginas.total && !apressado) unawaited(_fimDeEdicao());
    if (destino < 0 || destino >= paginas.total) return;

    final saindo = _folha;
    final anima =
        _transicao != Transicao.instantaneo &&
        !MediaQuery.disableAnimationsOf(context) &&
        _visivel == _atual &&
        saindo != null &&
        _vista(destino) != null;
    final virada = anima
        ? _Virada(
            _Folha(
              saindo.imagem.clone(),
              saindo.tamanho,
              saindo.lombada,
              saindo.so,
            ),
            _posicao(_medida(saindo)) & _medida(saindo),
            voltando: sentido < 0,
          )
        : null;
    _mostrar(destino, doFim: doFim, virada: virada, apressado: apressado);
  }

  /// Salta para uma página, sem animar. [doFim] mostra a base dela.
  void _ir(int index, {bool salto = true}) {
    final paginas = _paginas;
    if (paginas == null) return;
    final destino = _encaixar(index.clamp(0, paginas.total - 1));
    if (salto) _lembrarVolta(destino);
    if (_vertical) return _rolagem.irPara(destino);
    if (destino != _atual) _mostrar(destino);
  }

  void _mostrar(
    int destino, {
    bool doFim = false,
    _Virada? virada,
    bool apressado = false,
  }) {
    _parar();
    _pendentes = 0;
    if (!_lupaPresa) _lupa = null;
    setState(() {
      _virando.stop();
      _encerrarVirada();
      _virada = virada;
      _apressada = false;
      // Na fila, a folha não arranca do zero a cada passo.
      _curvaDaFolha.curve = apressado
          ? Curves.easeOut
          : const Cubic(.3, .1, .25, 1);
      if (virada != null) {
        _virando.duration = Duration(
          milliseconds: apressado
              ? _ritmo.milissegundos ~/ 2
              : _ritmo.milissegundos,
        );
        _virando.forward(from: 0);
      }
      _atual = destino;
      _pos = null;
      _doFim = doFim;
      if (_vista(destino) != null || _falhas.contains(destino)) {
        _visivel = destino;
      }
    });
    _carregar();
    _lembrar();
  }

  /// Rola a página. Devolve falso se não há mais para onde rolar.
  bool _rolar(double delta) {
    final f = _folha;
    if (f == null || _visivel != _atual) return false;
    final s = _medida(f);
    if (s.height <= _tela.height + 1) return false;
    final de = _yAlvo ?? _posicao(s).dy;
    final para = (de - delta).clamp(_tela.height - s.height, 0.0);
    if ((para - de).abs() < 1) return false;
    _yAlvo = para;
    _animar();
    return true;
  }

  void _avancar([double passo = .85]) {
    _esconderBarras();
    if (!_rolar(_tela.height * passo)) _passar(1);
  }

  void _voltar([double passo = .85]) {
    _esconderBarras();
    if (!_rolar(-_tela.height * passo)) _passar(-1, doFim: true);
  }

  void _roda(PointerSignalEvent sinal) {
    if (sinal is! PointerScrollEvent) return;
    final delta = sinal.scrollDelta.dy;
    if (delta == 0) return;
    if (HardwareKeyboard.instance.isControlPressed) {
      // Um giro (100) amplia uns 15%; em porcentagem, o passo parece igual
      // em qualquer tamanho.
      _ampliar(math.exp(-delta * .0014), sinal.localPosition);
      return;
    }
    if (_rolar(delta)) {
      _naBorda = false;
      return;
    }
    // Página que rolava pede um toque a mais no fim antes de virar.
    final f = _folha;
    final rolavel = f != null && _medida(f).height > _tela.height + 1;
    if (rolavel && !_naBorda) {
      _naBorda = true;
      return;
    }
    _passar(delta.sign.toInt(), doFim: delta < 0);
  }

  /// Multiplica o zoom mantendo parado o ponto [ancora] da tela.
  void _ampliar(double fator, [Offset? ancora]) {
    final f = _folha;
    if (f == null) return;
    if (_largura) {
      _zoom = _zoomDe(f);
      _zoomAlvo = _zoom;
      _largura = false;
    }
    _tamanho = Tamanho.livre;
    _ancora = ancora ?? _mouse ?? _tela.center(Offset.zero);
    _yAlvo = null;
    _naBorda = false;
    _zoomAlvo = (_zoomAlvo * fator).clamp(_zoomMin, _zoomMax);
    _animar();
  }

  void _zoomFixo({required bool largura}) {
    _parar();
    setState(() {
      _zoom = _zoomAlvo = 1;
      _largura = largura;
      _tamanho = largura ? Tamanho.largura : Tamanho.inteira;
      _pos = null;
      _doFim = false;
    });
    _afinar();
  }

  /// Ajusta a uma escala em pontos de tela por pixel da página.
  void _zoomNaEscala(double Function(_Folha) escala) {
    final f = _folha;
    if (f == null) return;
    _zoomFixo(largura: false);
    setState(() {
      _zoom = _zoomAlvo = (escala(f) / _cabe(f)).clamp(_zoomMin, _zoomMax);
    });
    _afinar();
  }

  void _ajustarAltura() {
    _zoomNaEscala((f) => _tela.height / f.tamanho.height);
    setState(() => _tamanho = Tamanho.altura);
  }

  void _tamanhoReal() {
    _zoomNaEscala((_) => 1 / MediaQuery.devicePixelRatioOf(context));
    setState(() => _tamanho = Tamanho.real);
  }

  void _arrastar(Offset delta) {
    final f = _folha;
    if (f == null) return;
    final s = _medida(f);
    _yAlvo = null;
    final de = _posicao(s), para = _limitar(de + delta, s);
    // Página que cabe na tela não sai do lugar.
    if (para == de) return;
    setState(() => _pos = para);
  }

  // Toque e trackpad.

  void _inicioDoGesto(ScaleStartDetails d) {
    _parar();
    final f = _folha;
    _zoomDaPinca = f == null ? _zoom : _zoomDe(f);
  }

  void _gesto(ScaleUpdateDetails d) {
    final f = _folha;
    if (f == null) return;
    if (d.scale != 1) {
      if (_largura) _largura = false;
      _tamanho = Tamanho.livre;
      _ancora = d.localFocalPoint;
      _zoom = _zoomAlvo;
      _zoomAlvo = (_zoomDaPinca * d.scale).clamp(_zoomMin, _zoomMax);
      _animar();
    }
    _arrastar(d.focalPointDelta);
  }

  void _fimDoGesto(ScaleEndDetails d) {
    final v = d.velocity.pixelsPerSecond;
    // Deslizar para o lado vira a página quando ela cabe na largura.
    final f = _folha;
    if (f == null || _medida(f).width > _tela.width + 1) return;
    if (v.dx.abs() > 300 && v.dx.abs() > v.dy.abs()) {
      // Puxa-se a página para o lado de onde vem a seguinte.
      _passar(v.dx * _s < 0 ? 1 : -1);
    }
  }

  void _toque(TapUpDetails toque) {
    // O primeiro toque só dispensa as zonas, não vira.
    if (_zonas && !_zonasSaindo) {
      _dispensarZonas();
      return;
    }
    final x = toque.localPosition.dx / _tela.width;
    if (x < .3) {
      _rtl ? _avancar() : _voltar();
    } else if (x > .7) {
      _rtl ? _voltar() : _avancar();
    } else {
      _trocarBarras();
    }
  }

  // Mouse.

  void _mouseDesceu(PointerDownEvent e) {
    if (e.kind != PointerDeviceKind.mouse) return;
    // Os botões do polegar são voltar e avançar também no mangá, salvo
    // escolha da pessoa.
    final sentido = _rtl && _opcao('inverterMouse') ? -1 : 1;
    if (e.buttons & kBackMouseButton != 0) {
      _passar(-sentido);
    } else if (e.buttons & kForwardMouseButton != 0) {
      _passar(sentido);
    } else if (e.buttons & kSecondaryMouseButton != 0) {
      _menu(e.position);
    } else if (e.buttons & kMiddleMouseButton != 0) {
      _abrirLupa(e.localPosition, dedo: false);
    } else if (e.buttons & kPrimaryMouseButton != 0) {
      setState(() => _arrastando = true);
    }
  }

  /// Opções do botão direito, com o atalho de cada uma.
  Future<void> _menu(Offset onde) async {
    final total = _paginas!.total;
    final dentro = _dentro.currentContext!;
    final cores = Theme.of(dentro).colorScheme;
    final area = Overlay.of(dentro).context.findRenderObject()! as RenderBox;
    final ponto = area.globalToLocal(onde);

    PopupMenuItem<VoidCallback> item(
      String nome,
      String atalho,
      VoidCallback acao, {
      bool ativo = true,
    }) {
      return PopupMenuItem(
        value: acao,
        enabled: ativo,
        height: 40,
        child: Row(
          children: [
            Expanded(child: Text(nome)),
            const SizedBox(width: 32),
            Text(
              atalho,
              style: letra(12, 500).copyWith(color: cores.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    final acao = await showMenu<VoidCallback>(
      context: dentro,
      position: RelativeRect.fromRect(
        ponto & Size.zero,
        Offset.zero & area.size,
      ),
      items: [
        item(tr('Abrir quadrinho'), 'Ctrl+O', _escolher),
        item(tr('Abrir pasta de imagens'), '', _escolherPasta),
        const PopupMenuDivider(),
        item(
          tr('Próxima página'),
          _rtl ? '←' : '→',
          () => _passar(1),
          ativo: _seguinte(_atual) < total,
        ),
        item(tr('Primeira página'), 'Home', () => _ir(0), ativo: _atual > 0),
        item(tr('Ir para a página…'), 'G', _irPara),
        item(
          _marcada ? tr('Remover marcador') : tr('Marcar página'),
          'M',
          _marcarPeloTeclado,
        ),
        if (!_vertical) ...[
          item(tr('Ler quadro a quadro'), 'Q', _lerPorQuadros),
          item(tr('Lupa'), 'L', _alternarLupa),
        ],
        item(
          _conforto.sozinho
              ? tr('Parar de passar sozinho')
              : tr('Passar sozinho'),
          'P',
          _alternarSozinho,
        ),
        const PopupMenuDivider(),
        item(
          _vertical ? tr('Ajustes de leitura…') : tr('Virar página…'),
          _vertical ? 'A' : _transicao.nome,
          _ajustar,
        ),
        item(
          _abertas ? tr('Esconder controles') : tr('Mostrar controles'),
          'Esc',
          _trocarBarras,
        ),
      ],
    );
    if (mounted) acao?.call();
  }

  void _mouseMoveu(PointerMoveEvent e) {
    _mouse = e.localPosition;
    if (_lupa != null) return _moverLupa(e.localPosition);
    if (_arrastando) _arrastar(e.delta);
  }

  void _mouseSoltou(PointerEvent e) {
    if (e.kind == PointerDeviceKind.mouse && !_lupaPresa) _fecharLupa();
    if (_arrastando) setState(() => _arrastando = false);
  }

  bool _lupaPresa = false; // aberta pela tecla, segue o mouse

  void _alternarLupa() {
    if (_lupa != null) {
      _lupaPresa = false;
      return _fecharLupa();
    }
    _abrirLupa(_mouse ?? _tela.center(Offset.zero), dedo: false);
    _lupaPresa = _lupa != null;
  }

  void _mouseAndou(PointerHoverEvent e) {
    _mouse = e.localPosition;
    if (_lupa != null) return _moverLupa(e.localPosition);
    final x = e.localPosition.dx, y = e.localPosition.dy;
    final largo = _tela.width, alto = _tela.height;
    final naBorda =
        y < _borda ||
        y > alto - _borda ||
        (_temLaterais && (x < _borda * 1.5 || x > largo - _borda * 1.5));
    _cursor?.cancel();
    _cursor = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _semCursor = true);
    });
    final porBorda = naBorda || _porBorda;
    if (porBorda) _contarSumico();
    if (porBorda != _porBorda || _semCursor) {
      setState(() {
        _porBorda = porBorda;
        _semCursor = false;
      });
    }
  }

  MouseCursor get _formaDoCursor {
    if (_arrastando) return cursorDaMao(fechada: true);
    if (_semCursor && !_fixos && !_porBorda) return SystemMouseCursors.none;
    return cursorDaMao(fechada: false);
  }

  @override
  Widget build(BuildContext context) {
    void proxima() => _passar(1);
    void anterior() => _passar(-1);
    void mais() => _ampliar(1.15);
    void menos() => _ampliar(1 / 1.15);
    // O destaque do app, já acertado para os fundos da leitura.
    final estilo = Estilo.de(context);
    _corDoApp = estilo.leitor.primary;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): _rtl
            ? anterior
            : proxima,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): _rtl
            ? proxima
            : anterior,
        const SingleActivator(LogicalKeyboardKey.space): _avancar,
        const SingleActivator(LogicalKeyboardKey.space, shift: true): _voltar,
        const SingleActivator(LogicalKeyboardKey.pageDown): _avancar,
        const SingleActivator(LogicalKeyboardKey.pageUp): _voltar,
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            _avancar(.15),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _voltar(.15),
        const SingleActivator(LogicalKeyboardKey.equal): mais,
        const SingleActivator(LogicalKeyboardKey.add): mais,
        const SingleActivator(LogicalKeyboardKey.numpadAdd): mais,
        const SingleActivator(LogicalKeyboardKey.minus): menos,
        const SingleActivator(LogicalKeyboardKey.numpadSubtract): menos,
        const SingleActivator(LogicalKeyboardKey.digit0): () {
          _zoomFixo(largura: false);
          _avisar(tr('Página inteira'));
        },
        const SingleActivator(LogicalKeyboardKey.keyW): () {
          _zoomFixo(largura: !_largura);
          _avisar(_largura ? tr('Ajustado à largura') : tr('Página inteira'));
        },
        const SingleActivator(LogicalKeyboardKey.keyH): () {
          _ajustarAltura();
          _avisar(tr('Ajustado à altura'));
        },
        const SingleActivator(LogicalKeyboardKey.digit1): () {
          _tamanhoReal();
          _avisar(tr('Tamanho real'));
        },
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            _lupa != null ? _alternarLupa() : _trocarBarras(),
        const SingleActivator(LogicalKeyboardKey.keyD): () {
          _alternarDupla(!_dupla);
          _avisar(_dupla ? tr('Duas páginas') : tr('Uma página'));
        },
        const SingleActivator(LogicalKeyboardKey.home): () => _ir(0),
        const SingleActivator(LogicalKeyboardKey.end): () =>
            _ir(_paginas?.total ?? 0),
        const SingleActivator(LogicalKeyboardKey.keyO, control: true):
            _escolher,
        const SingleActivator(LogicalKeyboardKey.keyG): _irPara,
        const SingleActivator(LogicalKeyboardKey.keyM): _marcarPeloTeclado,
        const SingleActivator(LogicalKeyboardKey.keyA): _ajustar,
        const SingleActivator(LogicalKeyboardKey.keyQ): _lerPorQuadros,
        const SingleActivator(LogicalKeyboardKey.keyL): _alternarLupa,
        const SingleActivator(LogicalKeyboardKey.keyP): _alternarSozinho,
        const SingleActivator(LogicalKeyboardKey.backspace): _voltarAoLugar,
      },
      child: Focus(
        autofocus: true,
        // A leitura é sempre escura; o destaque é o do app, salvo escolha.
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: _cor),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 240),
          builder: (context, cor, _) => Theme(
            data: _temaDoLeitor(cor ?? _corDoApp),
            child: Builder(
              key: _dentro,
              builder: (context) => Scaffold(
                backgroundColor: estilo.fundoDoLeitor,
                body: _paginas == null ? _inicio(context) : _leitura(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Refazer o tema a cada movimento redesenhava tudo o que depende dele.
  (Color, Estilo)? _temaDe;
  ThemeData? _temaFeito;

  ThemeData _temaDoLeitor(Color destaque) {
    final estilo = Estilo.de(context);
    if (_temaDe == (destaque, estilo)) return _temaFeito!;
    _temaDe = (destaque, estilo);
    return _temaFeito = _montarTema(estilo, destaque);
  }

  static ThemeData _montarTema(Estilo estilo, Color destaque) {
    final cores = estilo.leitor.copyWith(
      primary: destaque,
      secondary: destaque,
    );
    return tema(cores, estilo: estilo);
  }

  Widget _inicio(BuildContext context) {
    final temVolta = Navigator.of(context).canPop();
    final voltar = temVolta
        ? BotaoDeIcone(
            Desenho.voltar,
            dica: tr('Voltar à biblioteca'),
            aoTocar: () => Navigator.of(context).pop(),
          )
        : null;
    final path = _abrindoPath;
    if (_abrindo && path != null) {
      return TelaDeAbertura(
        texto: tr('Abrindo {0}', [_nomeDe(path).titulo]),
        carregando: true,
        voltar: voltar,
      );
    }
    return TelaDeAbertura(
      texto: _erro ?? tr('Nenhum quadrinho aberto.'),
      acoes: [
        if (temVolta)
          Material(
            type: MaterialType.transparency,
            child: BotaoDeTexto(
              tr('Voltar à biblioteca'),
              aoTocar: () => Navigator.of(context).pop(),
            ),
          ),
        BotaoDeTexto(tr('Abrir quadrinho'), cheio: true, aoTocar: _escolher),
      ],
    );
  }

  Widget _leitura(BuildContext context) {
    final total = _paginas!.total;
    final abertas = _abertas;
    final par = _seguinte(_atual) - _atual > 1 && _atual + 1 < total;
    return LayoutBuilder(
      builder: (context, limites) {
        _tela = limites.biggest;
        if (_vertical) return _leituraContinua(abertas, total);
        return Stack(
          children: [
            // Sempre no mesmo lugar: se entrasse e saísse da pilha, a página
            // seria remontada e o toque em curso se perderia.
            Positioned.fill(
              child: _ensaiando && _folha != null
                  ? _ensaio(_folha!)
                  : const SizedBox.shrink(),
            ),
            Positioned.fill(
              child: MouseRegion(
                cursor: _formaDoCursor,
                onHover: _mouseAndou,
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _mouseDesceu,
                  onPointerMove: (e) {
                    if (e.kind == PointerDeviceKind.mouse) _mouseMoveu(e);
                  },
                  onPointerUp: _mouseSoltou,
                  onPointerCancel: _mouseSoltou,
                  onPointerSignal: _roda,
                  child: GestureDetector(
                    // O mouse é tratado acima, sem a folga de um gesto.
                    supportedDevices: const {
                      PointerDeviceKind.touch,
                      PointerDeviceKind.stylus,
                      PointerDeviceKind.trackpad,
                    },
                    onTapUp: _toque,
                    onScaleStart: _inicioDoGesto,
                    onScaleUpdate: _gesto,
                    onScaleEnd: _fimDoGesto,
                    onLongPressStart: (d) =>
                        _abrirLupa(d.localPosition, dedo: true),
                    onLongPressMoveUpdate: (d) => _moverLupa(d.localPosition),
                    onLongPressEnd: (_) => _fecharLupa(),
                    onLongPressCancel: () {
                      if (_lupa?.dedo ?? false) _fecharLupa();
                    },
                    child: ClipRect(
                      child: ComTom(tom: _tom, child: _comLupa(context)),
                    ),
                  ),
                ),
              ),
            ),
            // Sem foco nos controles, para as setas continuarem virando.
            ..._controles(abertas, total, par),
            ..._recados(context, abertas, total),
            if (_zonas)
              Positioned.fill(
                key: const Key('zonas'),
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _zonasSaindo ? 0 : 1,
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    onEnd: () => setState(() => _zonas = false),
                    child: ZonasDeToque(rtl: _rtl),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _comLupa(BuildContext context) {
    final pagina = _pagina(context);
    final l = _lupa, f = _folha;
    if (l == null || f == null || _virada != null) return pagina;
    final medida = _medida(f);
    final onde = _posicao(medida) & medida;
    return Stack(
      children: [
        Positioned.fill(child: pagina),
        Lupa(
          imagem: f.imagem,
          onde: onde.shift(_desvio(f, onde)),
          ponto: l.ponto,
          tela: _tela,
          dedo: l.dedo,
        ),
      ],
    );
  }

  /// O que aparece por cima da leitura e some sozinho: o aviso do alto (ou o
  /// tempo que falta, com as barras abertas), a volta ao lugar de antes e o
  /// fio de quem lê sem as mãos.
  List<Widget> _recados(BuildContext context, bool abertas, int total) {
    final falta = _conforto.falta(total - _seguinte(_atual));
    final tempo = abertas && !_temLaterais && falta != null;
    final volta = _volta;
    final baixo = abertas && !_temLaterais ? 104.0 : 24.0;
    return [
      Positioned(
        left: 16,
        right: 16,
        // Com as barras abertas, o aviso desce para não cobrir o topo.
        top: abertas && !_temLaterais ? (telefone(context) ? 68 : 72) : 16,
        child: IgnorePointer(
          child: Surgir(
            aberto: _avisando || tempo,
            de: const Offset(0, -8),
            child: SafeArea(
              bottom: false,
              child: Center(
                child: Aviso(
                  tempo && !_avisando ? textoDoTempo(falta) : _aviso,
                ),
              ),
            ),
          ),
        ),
      ),
      if (volta != null)
        Positioned(
          key: const Key('volta'),
          left: 16,
          right: 16,
          bottom: baixo,
          child: SafeArea(
            top: false,
            child: Center(
              heightFactor: 1,
              child: ExcludeFocus(
                child: Superficie(
                  child: BotaoDeTexto(
                    tr('Voltar à página {0}', [volta + 1]),
                    aoTocar: _voltarAoLugar,
                  ),
                ),
              ),
            ),
          ),
        ),
      if (_conforto.sozinho)
        Positioned(
          key: const Key('fio'),
          left: 0,
          right: 0,
          bottom: 0,
          height: 3,
          child: FioDoTempo(_sozinho),
        ),
    ];
  }

  void _alternarLargura() => _vertical
      ? _rolagem.alternarTelaCheia(_tela.width)
      : _zoomFixo(largura: !_largura);

  Widget _leituraContinua(bool abertas, int total) => Stack(
    children: [
      Positioned.fill(
        child: ComTom(tom: _tom, child: _continua()),
      ),
      ..._controles(abertas, total, false),
      ..._recados(context, abertas, total),
    ],
  );

  Widget _continua() => MouseRegion(
    cursor: _formaDoCursor,
    onHover: _mouseAndou,
    child: Listener(
      onPointerDown: _mouseDesceu,
      onPointerUp: _mouseSoltou,
      onPointerCancel: _mouseSoltou,
      child: LeitorContinuo(
        key: ObjectKey(_paginas),
        paginas: _paginas!,
        controle: _rolagem,
        inicial: _atual,
        aoMudar: _rolouAte,
        aoTerminar: _fimDaContinua,
        aoRolar: () {
          if (!_sobreBarras) _esconderBarras();
        },
        aoTocarNoMeio: _trocarBarras,
      ),
    ),
  );

  List<Widget> _controles(bool abertas, int total, bool par) {
    final navegador = Navigator.of(context);
    final contador = par
        ? tr('{0}-{1} de {2}', [_atual + 1, _atual + 2, total])
        : tr('{0} de {1}', [_atual + 1, total]);
    Widget tira({required bool vertical}) => Rodape(
      key: ValueKey((_paginas!.path, vertical)),
      vertical: vertical,
      rtl: _rtl,
      total: total,
      atual: _atual,
      par: par,
      marcadas: _marcadas,
      miniaturas: _miniaturas!,
      encaixar: _encaixar,
      aoIr: _ir,
      aoRodar: (s) => _ir(s > 0 ? _seguinte(_atual) : _anteriorDe(_atual)),
      aoIrPara: _irPara,
      aoProximoMarcador: _proximoMarcador,
    );
    Widget surgir(Offset de, Widget filho) => ExcludeFocus(
      child: Surgir(aberto: abertas, de: de, child: _segurar(filho)),
    );

    if (_temLaterais) {
      // Título, grade e miniaturas de um lado; botões no canto do outro.
      // No mangá a ordem espelha.
      return [
        Positioned(
          key: const Key('lateral-paginas'),
          top: 0,
          bottom: 0,
          left: _rtl ? null : 0,
          right: _rtl ? 0 : null,
          width: _larguraDasAcoes,
          child: surgir(
            Offset(_rtl ? 12 : -12, 0),
            Column(
              children: [
                Lateral(
                  nome: _nomeDe(_paginas!.path),
                  contador: contador,
                  tempo: _conforto.falta(total - _seguinte(_atual)),
                  temVolta: navegador.canPop(),
                  aoVoltar: navegador.pop,
                  aoAbrir: _escolher,
                  aoIrPara: _irPara,
                ),
                Expanded(
                  child: Center(
                    child: SizedBox(
                      width: _larguraDaTira,
                      child: tira(vertical: true),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          key: const Key('lateral-acoes'),
          top: 0,
          left: _rtl ? 0 : null,
          right: _rtl ? null : 0,
          width: math.min(_margem, 300),
          child: surgir(
            Offset(_rtl ? -12 : 12, 0),
            AcoesNoCanto(
              rtl: _rtl,
              dupla: _dupla,
              largura: _vertical ? _rolagem.telaCheia(_tela.width) : _largura,
              semDupla: _vertical,
              marcada: _marcada,
              temMarcas: _marcadas.isNotEmpty,
              aoAlternarDupla: () => _alternarDupla(!_dupla),
              aoAjustarLargura: _alternarLargura,
              aoMarcar: _alternarMarcador,
              aoProximoMarcador: _proximoMarcador,
              aoAjustar: _ajustar,
              aoQuadros: _vertical ? null : _lerPorQuadros,
            ),
          ),
        ),
      ];
    }
    return [
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        child: surgir(
          const Offset(0, -12),
          Topo(
            nome: _nomeDe(_paginas!.path),
            contador: contador,
            temVolta: navegador.canPop(),
            dupla: _dupla,
            largura: _vertical ? _rolagem.telaCheia(_tela.width) : _largura,
            semDupla: _vertical,
            marcada: _marcada,
            aoVoltar: navegador.pop,
            aoAbrir: _escolher,
            aoIrPara: _irPara,
            aoAlternarDupla: () => _alternarDupla(!_dupla),
            aoAjustarLargura: _alternarLargura,
            aoMarcar: _alternarMarcador,
            aoAjustar: _ajustar,
            aoQuadros: _vertical ? null : _lerPorQuadros,
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: surgir(const Offset(0, 12), tira(vertical: false)),
      ),
    ];
  }

  Widget _imagem(_Folha folha, Rect onde, {String? rotulo}) {
    return Positioned.fromRect(
      rect: onde,
      child: RawImage(
        image: folha.imagem,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
        debugImageLabel: rotulo,
      ),
    );
  }

  /// Uma das duas metades do quadrinho aberto, no lugar dela.
  Widget _metade(_Folha folha, Rect onde, {required bool direita}) {
    final l = folha.lombada!;
    final x = onde.left + onde.width * l;
    return Positioned.fromRect(
      rect: direita
          ? Rect.fromLTRB(x, onde.top, onde.right, onde.bottom)
          : Rect.fromLTRB(onde.left, onde.top, x, onde.bottom),
      child: CustomPaint(
        painter: Recorte(folha.imagem, direita ? l : 0, direita ? 1 : l),
      ),
    );
  }

  Widget _encadernado(Rect onde, double? lombada, {int so = 0}) {
    // Fechado, não há folhas aparecendo dos lados nem meio de livro.
    if (so != 0) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: Encadernacao(
            onde,
            lombada: lombada,
            grosso: _transicao == Transicao.livro,
            espiral: _transicao == Transicao.bloco,
          ),
        ),
      ),
    );
  }

  Widget _pagina(BuildContext context) {
    final folha = _folha;
    final virada = _virada;
    final conteudo = _paginaNoLugar(context);
    if (folha == null) return conteudo;
    final ate = _desvio(folha, _posicao(_medida(folha)) & _medida(folha));
    if (virada == null) {
      return Transform.translate(offset: ate, child: conteudo);
    }
    final de = _desvio(virada.folha, virada.onde);
    return AnimatedBuilder(
      animation: _virando,
      child: conteudo,
      builder: (context, child) => Transform.translate(
        offset: Offset.lerp(
          de,
          ate,
          // O livro desliza junto com a folha de papel, na mesma curva.
          _transicao.dobraPapel
              ? _curvaDaFolha.value
              : Curves.easeInOutCubic.transform(_virando.value),
        )!,
        child: child,
      ),
    );
  }

  Widget _paginaNoLugar(BuildContext context) {
    if (_falhas.contains(_visivel)) return _falha(context);
    final folha = _folha;
    if (folha == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(child: FolhaCarregando(proporcao: _proporcao)),
      );
    }
    final medida = _medida(folha);
    final onde = _posicao(medida) & medida;
    final virada = _virada;
    if (virada == null) {
      return Stack(
        children: [
          _imagem(folha, onde, rotulo: tr('Página {0}', [_visivel + 1])),
          _encadernado(onde, folha.lombada, so: folha.so),
        ],
      );
    }
    final nova = Lado(folha.imagem, onde, folha.lombada);
    final aberto = mesmoLivro(virada.lado, nova);
    return switch (_transicao) {
      _ when _transicao.dobraPapel && _shader != null => _folheando(
        virada,
        folha,
        nova,
        aberto,
      ),
      Transicao.dura when aberto => _duraAberta(virada, folha, onde),
      Transicao.dura => _emCamadas(virada, folha, onde, _dura),
      Transicao.bloco => _emCamadas(virada, folha, onde, _bloco),
      Transicao.cartas => _emCamadas(virada, folha, onde, _cartas),
      Transicao.coverflow => _emCamadas(virada, folha, onde, _coverflow),
      Transicao.aproximar => _emCamadas(virada, folha, onde, _aproximar),
      Transicao.dissolver => _emCamadas(virada, folha, onde, _dissolver),
      _ => _emCamadas(virada, folha, onde, _deslizar),
    };
  }

  /// Avançando, a folha antiga enrola e revela a nova. Voltando, é o mesmo
  /// movimento ao contrário, com a anterior desenrolando.
  Widget _folheando(_Virada virada, _Folha folha, Lado nova, bool aberto) {
    final voltando = virada.voltando;
    final curva = _curvaDaFolha;
    final antes = voltando ? nova : virada.lado;
    final depois = voltando ? virada.lado : nova;
    final folhaAntes = voltando ? folha : virada.folha;
    final folhaDepois = voltando ? virada.folha : folha;
    return Stack(
      children: [
        if (aberto) ...[
          _metade(folhaAntes, antes.onde, direita: _rtl),
          _metade(folhaDepois, depois.onde, direita: !_rtl),
        ] else
          _imagem(folhaDepois, depois.onde),
        _encadernado(
          depois.onde,
          aberto ? depois.lombada : null,
          so: folhaDepois.so != 0 ? folhaDepois.so : folhaAntes.so,
        ),
        Positioned.fill(
          child: CustomPaint(
            key: const Key('virada'),
            painter: FolhaVirando(
              shader: _shader!,
              antiga: antes,
              nova: depois,
              fundo: Estilo.de(context).fundoDoLeitor,
              t: voltando ? ReverseAnimation(curva) : curva,
              espelhada: _rtl,
            ),
          ),
        ),
      ],
    );
  }

  /// Folha rígida do quadrinho aberto: gira na lombada e mostra no verso a
  /// página do outro lado.
  Widget _duraAberta(_Virada virada, _Folha folha, Rect onde) {
    final voltando = virada.voltando;
    final antes = voltando ? folha : virada.folha;
    final depois = voltando ? virada.folha : folha;
    final x = onde.left + onde.width * antes.lombada!;
    final eixo = Offset(x, onde.center.dy);
    return AnimatedBuilder(
      key: const Key('virada'),
      animation: _virando,
      builder: (context, _) {
        final v = Curves.easeInOutCubic.transform(_virando.value);
        final giro = (voltando ? 1 - v : v) * math.pi;
        final verso = giro > math.pi / 2;
        return Stack(
          children: [
            _metade(antes, onde, direita: _rtl),
            _metade(depois, onde, direita: !_rtl),
            _encadernado(
              onde,
              depois.lombada,
              so: depois.so != 0 ? depois.so : antes.so,
            ),
            Positioned.fill(
              child: Transform(
                origin: eixo,
                transform: _perspectiva()
                  ..rotateY(_s * (verso ? giro - math.pi : giro)),
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    Colors.black.withValues(alpha: math.sin(giro) * .4),
                    BlendMode.srcATop,
                  ),
                  child: Stack(
                    children: [
                      _metade(
                        verso ? depois : antes,
                        onde,
                        direita: verso == _rtl,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Efeitos feitos com as duas vistas inteiras, sem shader.
  Widget _emCamadas(
    _Virada virada,
    _Folha nova,
    Rect onde,
    List<Widget> Function(_Virada, Widget antiga, Widget nova, double v) efeito,
  ) {
    Widget vista(_Folha f, Rect r, {String? rotulo}) => Stack(
      children: [
        _imagem(f, r, rotulo: rotulo),
        if (f.lombada != null) _encadernado(r, f.lombada, so: f.so),
      ],
    );
    return AnimatedBuilder(
      key: const Key('virada'),
      animation: _virando,
      builder: (context, _) {
        final v = Curves.easeInOutCubic.transform(_virando.value);
        return Stack(
          children: efeito(
            virada,
            vista(virada.folha, virada.onde),
            vista(nova, onde, rotulo: tr('Página {0}', [_visivel + 1])),
            v,
          ),
        );
      },
    );
  }

  /// Verdadeiro quando uma vista cobre exatamente a outra.
  bool _cobre(_Virada virada) {
    final nova = _folha!;
    final onde = _posicao(_medida(nova)) & _medida(nova);
    return virada.folha.so == nova.so &&
        (virada.onde.width - onde.width).abs() < 2 &&
        (virada.onde.height - onde.height).abs() < 2;
  }

  Matrix4 _perspectiva() => Matrix4.identity()..setEntry(3, 2, .0007);

  List<Widget> _deslizar(_Virada virada, Widget antiga, Widget nova, double v) {
    final s = virada.voltando ? -_s : _s;
    // Desfaz o deslize do livro fechado, que é aplicado às duas juntas.
    final f = _folha!;
    final d =
        _desvio(f, _posicao(_medida(f)) & _medida(f)).dx -
        _desvio(virada.folha, virada.onde).dx;
    return [
      Positioned.fill(
        child: Transform.translate(
          offset: Offset(-s * _tela.width * v - d * v, 0),
          child: antiga,
        ),
      ),
      Positioned.fill(
        child: Transform.translate(
          offset: Offset(s * _tela.width * (1 - v) + d * (1 - v), 0),
          child: nova,
        ),
      ),
    ];
  }

  /// A antiga passa pela câmera e a nova chega do fundo.
  List<Widget> _aproximar(
    _Virada virada,
    Widget antiga,
    Widget nova,
    double v,
  ) {
    final indo = !virada.voltando;
    return [
      Positioned.fill(
        child: Opacity(
          opacity: v,
          child: Transform.scale(
            scale: indo ? .82 + .18 * v : 1.18 - .18 * v,
            child: nova,
          ),
        ),
      ),
      Positioned.fill(
        child: Opacity(
          opacity: 1 - v,
          child: Transform.scale(
            scale: indo ? 1 + .18 * v : 1 - .18 * v,
            child: antiga,
          ),
        ),
      ),
    ];
  }

  /// Folha rígida girando na lombada, como capa de álbum.
  List<Widget> _dura(_Virada virada, Widget antiga, Widget nova, double v) =>
      _rigida(virada, antiga, nova, v, deitada: false);

  /// Folha de bloco de notas, presa em cima.
  List<Widget> _bloco(_Virada virada, Widget antiga, Widget nova, double v) =>
      _rigida(virada, antiga, nova, v, deitada: true);

  List<Widget> _rigida(
    _Virada virada,
    Widget antiga,
    Widget nova,
    double v, {
    required bool deitada,
  }) {
    final voltando = virada.voltando;
    final avanco = voltando ? 1 - v : v;
    // O bloco vira para fora da tela depois dos 90 graus: para ali.
    final giro = avanco * math.pi * (deitada ? .5 : .96);
    final verso = giro > math.pi / 2;
    final lugar = virada.onde;
    final eixo = deitada
        ? Offset(lugar.center.dx, math.max(0, lugar.top))
        : Offset(_rtl ? lugar.right : lugar.left, lugar.center.dy);
    final sombra = math.sin(giro) * .45;
    final frente = voltando ? nova : antiga;
    return [
      Positioned.fill(
        child: Opacity(
          opacity: _cobre(virada) ? 1 : avanco,
          child: voltando ? antiga : nova,
        ),
      ),
      Positioned.fill(
        child: Opacity(
          opacity: deitada
              ? 1 - ((avanco - .8) / .2).clamp(0.0, 1.0)
              : 1 - ((giro / math.pi - .5) / .3).clamp(0.0, 1.0),
          child: Transform(
            origin: eixo,
            transform: deitada
                ? (_perspectiva()..rotateX(-giro))
                : (_perspectiva()..rotateY(_s * giro)),
            child: verso
                ? Stack(
                    children: [
                      Positioned.fromRect(
                        rect: lugar,
                        child: const ColoredBox(color: Color(0xFFE9E6DE)),
                      ),
                    ],
                  )
                : ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      Colors.black.withValues(alpha: sombra),
                      BlendMode.srcATop,
                    ),
                    child: frente,
                  ),
          ),
        ),
      ),
    ];
  }

  /// A de cima sai do baralho; a de baixo cresce até o lugar.
  List<Widget> _cartas(_Virada virada, Widget antiga, Widget nova, double v) {
    final fora = virada.voltando ? 1 - v : v;
    final baixo = virada.voltando ? antiga : nova;
    final cima = virada.voltando ? nova : antiga;
    return [
      Positioned.fill(
        child: Opacity(
          opacity: _cobre(virada) ? 1 : fora,
          child: Transform.scale(scale: .92 + .08 * fora, child: baixo),
        ),
      ),
      Positioned.fill(
        child: Opacity(
          opacity: 1 - ((fora - .7) / .3).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(
              -_s * _tela.width * .8 * fora,
              _tela.height * .06 * fora,
            ),
            child: Transform.rotate(angle: -.22 * _s * fora, child: cima),
          ),
        ),
      ),
    ];
  }

  List<Widget> _coverflow(
    _Virada virada,
    Widget antiga,
    Widget nova,
    double v,
  ) {
    final sentido = virada.voltando ? -_s : _s;
    Widget lado(Widget pagina, double pos) {
      return Positioned.fill(
        child: Opacity(
          opacity:
              (1 - pos.abs() * .7) * ((1 - pos.abs()) / .2).clamp(0.0, 1.0),
          child: Transform(
            alignment: Alignment.center,
            transform: _perspectiva()
              ..translateByDouble(pos * virada.onde.width * .85, 0, 0, 1)
              ..rotateY(pos * .9)
              ..scaleByDouble(1 - pos.abs() * .22, 1 - pos.abs() * .22, 1, 1),
            child: pagina,
          ),
        ),
      );
    }

    final saindo = lado(antiga, -sentido * v);
    final entrando = lado(nova, sentido * (1 - v));
    // A mais perto do centro fica por cima.
    return v < .5 ? [entrando, saindo] : [saindo, entrando];
  }

  List<Widget> _dissolver(
    _Virada virada,
    Widget antiga,
    Widget nova,
    double v,
  ) {
    return [
      Positioned.fill(
        child: Opacity(opacity: _cobre(virada) ? 1 : 1 - v, child: antiga),
      ),
      Positioned.fill(
        child: Opacity(opacity: v, child: nova),
      ),
    ];
  }

  Widget _falha(BuildContext context) {
    final i = _visivel;
    final ultima = i >= _paginas!.total - 1;
    return PaginaDanificada(
      numero: i + 1,
      proporcao: _proporcao,
      ultima: ultima,
      aoPular: () => _ir(ultima ? _anteriorDe(_atual) : _seguinte(_atual)),
      aoTentar: () {
        _paginas!.esquecer(i);
        setState(() {
          _falhas.remove(i);
          _preparando.remove(i);
        });
        _carregar();
      },
    );
  }
}
