/// Leitura contínua na vertical, para webtoon: as páginas em fila, sem emendas.
///
/// Só existem as páginas perto da tela, cada uma decodificada no tamanho em que
/// aparece e solta ao sair de vista.
///
/// A rolagem parte de uma página central: as anteriores crescem para cima e as
/// seguintes para baixo. Assim dá para retomar no meio do livro sem medir o que
/// veio antes, e a largura muda sem perder o lugar.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../acervo/biblioteca.dart';
import '../tema.dart';
import 'estados.dart';
import 'conforto.dart';
import 'moldura.dart';
import 'paginas.dart';
import 'tom.dart';
import '../estilos/textos.dart';

/// O que o leitor pede à rolagem, e as escolhas que valem para todo webtoon.
class ControleContinuo extends ChangeNotifier {
  static const chaveDoZoom = 'continuo_zoom';
  static const chaveDoProximo = 'continuo_proximo';
  static const zoomMin = .4;
  static const zoomMax = 4.0;

  /// Largura da coluna, sem zoom, numa tela larga.
  static const larguraBase = 800.0;

  double _zoom = 1;
  bool _proximo = false;
  bool _descartado = false;
  Offset? _ancora; // ponto da tela que fica parado na mudança de largura
  _LeitorContinuoState? _visao;

  double get zoom => _zoom;

  /// Abrir o capítulo seguinte sozinho ao chegar no fim.
  bool get proximo => _proximo;

  double largura(double tela) => (math.min(tela, larguraBase) * _zoom).clamp(
    math.min(tela, 240.0),
    tela * 3,
  );

  /// Sobra de cada lado; negativa quando a coluna passa da tela.
  double margem(double tela) => (tela - largura(tela)) / 2;

  bool telaCheia(double tela) => (largura(tela) - tela).abs() < 1;

  Future<void> carregar() async {
    final guardado = await SharedPreferences.getInstance();
    if (_descartado) return;
    _zoom = (guardado.getDouble(chaveDoZoom) ?? 1).clamp(zoomMin, zoomMax);
    _proximo = guardado.getBool(chaveDoProximo) ?? false;
    notifyListeners();
  }

  void mudarZoom(double novo, {Offset? ancora}) {
    final z = novo.clamp(zoomMin, zoomMax);
    if (z == _zoom) return;
    _zoom = z;
    _ancora = ancora;
    notifyListeners();
    unawaited(
      SharedPreferences.getInstance().then(
        (g) => g.setDouble(chaveDoZoom, _zoom),
      ),
    );
  }

  void alternarTelaCheia(double tela) =>
      mudarZoom(telaCheia(tela) ? 1 : tela / math.min(tela, larguraBase));

  void definirProximo(bool valor) {
    _proximo = valor;
    notifyListeners();
    unawaited(
      SharedPreferences.getInstance().then(
        (g) => g.setBool(chaveDoProximo, valor),
      ),
    );
  }

  /// Vai para o começo de uma página.
  void irPara(int pagina) => _visao?._irPara(pagina);

  /// Anda quase uma tela para a frente ou para trás.
  void passar(int sentido) => _visao?._andar(sentido * .85);

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}

/// Onde, dentro da página, cada quadrinho parou.
class _Pontos {
  static const _chave = 'continuo_pontos';
  static const _limite = 200;

  static Future<Map<String, dynamic>> _ler(SharedPreferences g) async {
    try {
      return jsonDecode(g.getString(_chave) ?? '{}') as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  static Future<double> fracao(String path, int pagina) async {
    final ponto = (await _ler(await SharedPreferences.getInstance()))[path];
    if (ponto is! List || ponto.length != 2 || ponto[0] != pagina) return 0;
    return (ponto[1] as num).toDouble().clamp(0, 1);
  }

  static Future<void> guardar(String path, int pagina, double fracao) async {
    final g = await SharedPreferences.getInstance();
    final todos = await _ler(g);
    todos.remove(path); // o mais recente vai para o fim
    todos[path] = [pagina, fracao];
    while (todos.length > _limite) {
      todos.remove(todos.keys.first);
    }
    await g.setString(_chave, jsonEncode(todos));
  }
}

class LeitorContinuo extends StatefulWidget {
  const LeitorContinuo({
    super.key,
    required this.paginas,
    required this.controle,
    required this.inicial,
    required this.aoMudar,
    required this.aoTerminar,
    required this.aoRolar,
    required this.aoTocarNoMeio,
  });

  final Paginas paginas;
  final ControleContinuo controle;
  final int inicial;

  /// Página no topo da tela; no fim do livro, a última.
  final void Function(int pagina, bool noFim) aoMudar;

  /// [sozinho] quando é para abrir o próximo sem perguntar.
  final void Function({required bool sozinho}) aoTerminar;

  final VoidCallback aoRolar;
  final VoidCallback aoTocarNoMeio;

  @override
  State<LeitorContinuo> createState() => _LeitorContinuoState();
}

class _LeitorContinuoState extends State<LeitorContinuo> {
  /// Largura por altura de uma página ainda não medida.
  static const _razaoPadrao = .6;

  final _razoes = <int, double>{};
  final _foco = FocusNode();

  _Rolagem? _rolagem;
  int _centro = 0;
  int _geracao = 0;
  Size _tela = Size.zero;
  double _largura = 0;
  double _dpr = 1;
  double _dx = 0; // deslocamento lateral quando a coluna passa da tela

  int _pagina = -1;
  bool _noFim = false;
  bool _podeAlem = false; // já chegou ao fim há um instante
  bool _rolou = false; // a pessoa rolou: só então o fim abre o próximo
  bool _terminou = false;
  Timer? _alem;
  Timer? _sozinho;
  Timer? _gravar;
  (int, double)? _ponto;
  double? _alvo; // destino da roda, enquanto anima

  final _dedos = <int, Offset>{};
  double _distancia = 0;
  double _zoomDaPinca = 1;
  bool _pinca = false;

  int get _total => widget.paginas.total;

  @override
  void initState() {
    super.initState();
    widget.controle._visao = this;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _foco.requestFocus();
    });
    unawaited(_retomar());
  }

  Future<void> _retomar() async {
    final pagina = widget.inicial.clamp(0, _total - 1);
    var fracao = 0.0;
    try {
      fracao = await _Pontos.fracao(widget.paginas.path, pagina);
    } catch (_) {}
    if (mounted) await _irPara(pagina, fracao: fracao);
  }

  @override
  void dispose() {
    if (widget.controle._visao == this) widget.controle._visao = null;
    _alem?.cancel();
    _sozinho?.cancel();
    if (_gravar?.isActive ?? false) _guardarPonto();
    _gravar?.cancel();
    _rolagem?.dispose();
    _foco.dispose();
    super.dispose();
  }

  /// Mede a página antes, para o lugar dentro dela sair certo de primeira.
  Future<void> _irPara(
    int pagina, {
    double fracao = 0,
    bool fim = false,
  }) async {
    final i = pagina.clamp(0, _total - 1);
    final geracao = ++_geracao;
    if (!_razoes.containsKey(i)) {
      try {
        final dados = await widget.paginas.ler(i);
        final buffer = await ui.ImmutableBuffer.fromUint8List(dados);
        try {
          final d = await ui.ImageDescriptor.encoded(buffer);
          _razoes[i] = d.width / d.height;
          d.dispose();
        } finally {
          buffer.dispose();
        }
      } catch (_) {
        // Página ilegível: o item mostra o aviso.
      }
    }
    if (!mounted || geracao != _geracao) return;
    if (_tela == Size.zero) {
      // Sem tamanho ainda não há como calcular o ponto de partida.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && geracao == _geracao) {
          _irPara(i, fracao: fracao, fim: fim);
        }
      });
      setState(() {});
      return;
    }
    final altura = _alturaDe(i);
    var inicio = fim ? altura - _tela.height : altura * fracao;
    if (i == 0) inicio = math.max(0, inicio);
    final velha = _rolagem;
    setState(() {
      _centro = i;
      _alvo = null;
      _rolagem = _Rolagem(inicio, _fimReal)..addListener(_avaliar);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      velha?.dispose();
      if (mounted) _avaliar();
    });
  }

  // Geometria. Zero é o topo da página central.

  double _alturaDe(int i) {
    final h = _largura / (_razoes[i] ?? _razaoPadrao);
    // Altura em pixels inteiros: sem fresta entre uma página e outra.
    return math.max(1, (h * _dpr).roundToDouble()) / _dpr;
  }

  /// Maior deslocamento quando o que vem depois não enche a tela.
  double? _fimReal() {
    var soma = 0.0;
    for (var i = _centro; i < _total; i++) {
      soma += _alturaDe(i);
      if (soma >= _tela.height) return null;
    }
    return soma - _tela.height;
  }

  (int, double) _onde(double y) {
    var i = _centro;
    var topo = 0.0;
    final ponto = y + .5;
    if (ponto >= 0) {
      while (i < _total - 1 && ponto >= topo + _alturaDe(i)) {
        topo += _alturaDe(i);
        i++;
      }
    } else {
      while (i > 0 && ponto < topo) {
        i--;
        topo -= _alturaDe(i);
      }
    }
    return (i, ((y - topo) / _alturaDe(i)).clamp(0.0, 1.0));
  }

  bool _chegouAoFim(double y) {
    // Sem a última medida, o fim é só um palpite.
    if (!_razoes.containsKey(_total - 1)) return false;
    final base = y + _tela.height + 1;
    var soma = 0.0;
    for (var i = _centro; i < _total; i++) {
      soma += _alturaDe(i);
      if (soma > base) return false;
    }
    return true;
  }

  void _avaliar() {
    final r = _rolagem;
    if (r == null || !r.hasClients || _largura == 0) return;
    final y = r.position.pixels;
    final (i, fracao) = _onde(y);
    final noFim = _chegouAoFim(y);
    if (_ponto != (i, fracao)) {
      _ponto = (i, fracao);
      _gravar?.cancel();
      _gravar = Timer(const Duration(milliseconds: 800), _guardarPonto);
    }
    final pagina = noFim ? _total - 1 : i;
    if (pagina == _pagina && noFim == _noFim) return;
    if (noFim != _noFim) _mudouOFim(noFim);
    _pagina = pagina;
    _noFim = noFim;
    widget.paginas.descartarLongeDe(i);
    widget.aoMudar(pagina, noFim);
  }

  void _guardarPonto() {
    final ponto = _ponto;
    if (ponto == null) return;
    unawaited(_Pontos.guardar(widget.paginas.path, ponto.$1, ponto.$2));
  }

  void _mudouOFim(bool noFim) {
    _alem?.cancel();
    _sozinho?.cancel();
    _podeAlem = false;
    if (!noFim) {
      _terminou = false;
      return;
    }
    // A mesma girada de roda que chegou ao fim não passa dele.
    _alem = Timer(const Duration(milliseconds: 400), () => _podeAlem = true);
    if (widget.controle.proximo && _rolou) {
      _sozinho = Timer(const Duration(milliseconds: 900), () {
        if (mounted && _noFim) _terminar();
      });
    }
  }

  void _terminar() {
    if (_terminou) return;
    _terminou = widget.controle.proximo;
    widget.aoTerminar(sozinho: widget.controle.proximo);
  }

  // Movimento.

  /// Rola [delta] pontos; [suave] anima, como a roda do mouse.
  void _rolar(double delta, {bool suave = true}) {
    final r = _rolagem;
    if (r == null || !r.hasClients) return;
    _rolou = true;
    widget.aoRolar();
    if (delta > 0 && _noFim) {
      if (_podeAlem) _terminar();
      return;
    }
    final p = r.position;
    final alvo = ((_alvo ?? p.pixels) + delta).clamp(
      p.minScrollExtent,
      p.maxScrollExtent,
    );
    if (!suave || MediaQuery.disableAnimationsOf(context)) {
      _alvo = null;
      r.jumpTo(alvo);
      return;
    }
    _alvo = alvo;
    unawaited(
      r
          .animateTo(
            alvo,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
            if (_alvo == alvo) _alvo = null;
          }),
    );
  }

  /// [telas] em frações da altura visível.
  void _andar(double telas) => _rolar(telas * _tela.height);

  void _pular(int sentido) {
    final r = _rolagem;
    if (r == null || !r.hasClients) return;
    final (i, fracao) = _onde(r.position.pixels);
    // Voltando do meio de uma página, para primeiro no começo dela.
    final destino = sentido < 0 && fracao > .02 ? i : i + sentido;
    _rolou = true;
    widget.aoRolar();
    if (destino >= _total) {
      _terminar();
    } else {
      unawaited(_irPara(destino));
    }
  }

  void _moverDeLado(double dx) {
    final sobra = math.max(0.0, (_largura - _tela.width) / 2);
    final novo = (_dx + dx).clamp(-sobra, sobra);
    if (novo != _dx) setState(() => _dx = novo);
  }

  void _ampliar(double fator, [Offset? ancora]) =>
      widget.controle.mudarZoom(widget.controle.zoom * fator, ancora: ancora);

  void _roda(PointerEvent e) {
    if (e is! PointerScrollEvent) return;
    final dy = e.scrollDelta.dy;
    if (HardwareKeyboard.instance.isControlPressed) {
      final caixa = context.findRenderObject()! as RenderBox;
      _ampliar(math.exp(-dy / 600), caixa.globalToLocal(e.position));
      return;
    }
    if (HardwareKeyboard.instance.isShiftPressed) {
      _moverDeLado(-dy);
      return;
    }
    if (e.scrollDelta.dx != 0) _moverDeLado(-e.scrollDelta.dx);
    if (dy != 0) _rolar(dy);
  }

  // Dedos: a lista cuida da vertical; aqui ficam a pinça e o lado.

  void _desceu(PointerDownEvent e) {
    if (e.kind != PointerDeviceKind.touch) return;
    _dedos[e.pointer] = e.localPosition;
    if (_dedos.length == 2) {
      final [a, b] = _dedos.values.toList();
      _distancia = (a - b).distance;
      _zoomDaPinca = widget.controle.zoom;
      setState(() => _pinca = true);
    }
  }

  void _moveu(PointerMoveEvent e) {
    if (e.kind == PointerDeviceKind.mouse) {
      // Arrastar com o mouse move a página, como no leitor de páginas.
      if (e.buttons & kPrimaryMouseButton == 0) return;
      _moverDeLado(e.delta.dx);
      if (e.delta.dy != 0) _rolar(-e.delta.dy, suave: false);
      return;
    }
    if (e.kind != PointerDeviceKind.touch) return;
    _dedos[e.pointer] = e.localPosition;
    if (_dedos.length == 2 && _distancia > 0) {
      final [a, b] = _dedos.values.toList();
      widget.controle.mudarZoom(
        _zoomDaPinca * (a - b).distance / _distancia,
        ancora: (a + b) / 2,
      );
    } else if (_dedos.length == 1) {
      _moverDeLado(e.delta.dx);
    }
  }

  void _soltou(PointerEvent e) {
    _dedos.remove(e.pointer);
    if (_pinca && _dedos.length < 2) setState(() => _pinca = false);
  }

  void _toque(TapUpDetails toque) {
    final y = toque.localPosition.dy / _tela.height;
    if (y < .25) {
      _andar(-.85);
    } else if (y > .75) {
      _andar(.85);
    } else {
      widget.aoTocarNoMeio();
    }
  }

  bool _aviso(ScrollNotification n) {
    if (n is ScrollUpdateNotification && n.dragDetails != null) {
      _rolou = true;
      widget.aoRolar();
    }
    // Puxar além do fim com o dedo pergunta o que vem depois.
    if (n is OverscrollNotification &&
        n.dragDetails != null &&
        n.overscroll > 0 &&
        _noFim &&
        _podeAlem) {
      _podeAlem = false;
      _terminar();
    }
    return false;
  }

  /// Acerta a largura da coluna sem sair do lugar.
  void _medirColuna(Size tela, double dpr) {
    final nova = widget.controle.largura(tela.width);
    final ancora = widget.controle._ancora;
    widget.controle._ancora = null;
    final antes = _largura;
    _tela = tela;
    _dpr = dpr;
    _largura = nova;
    if (antes != 0 && antes != nova) {
      final razao = nova / antes;
      final r = _rolagem;
      if (r != null && r.hasClients) {
        final ay = ancora?.dy ?? 0;
        r.position.correctPixels((r.position.pixels + ay) * razao - ay);
        _alvo = null;
      }
      final ax = (ancora?.dx ?? tela.width / 2) - tela.width / 2;
      _dx = ax - (ax - _dx) * razao;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _avaliar();
      });
    }
    final sobra = math.max(0.0, (nova - tela.width) / 2);
    _dx = _dx.clamp(-sobra, sobra);
  }

  void _medida(int i, double razao) {
    if (_razoes[i] == razao) return;
    final antiga = _alturaDe(i);
    final r = _rolagem;
    // Uma página acima da tela que muda de altura não pode empurrar a vista.
    var correcao = 0.0;
    if (r != null && r.hasClients) {
      final y = r.position.pixels;
      var topo = 0.0;
      if (i >= _centro) {
        for (var k = _centro; k < i; k++) {
          topo += _alturaDe(k);
        }
      } else {
        for (var k = _centro - 1; k >= i; k--) {
          topo -= _alturaDe(k);
        }
      }
      _razoes[i] = razao;
      final delta = _alturaDe(i) - antiga;
      if (i >= _centro && topo + antiga <= y) correcao = delta;
      if (i < _centro && y < topo) correcao = -delta;
      if (correcao != 0) r.position.correctBy(correcao);
    } else {
      _razoes[i] = razao;
    }
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _avaliar();
    });
  }

  Widget _item(BuildContext context, int i) {
    final altura = _alturaDe(i);
    return Listener(
      key: ValueKey(i),
      behavior: HitTestBehavior.opaque,
      // Registrado aqui dentro, passa na frente da rolagem padrão.
      onPointerSignal: (e) =>
          GestureBinding.instance.pointerSignalResolver.register(e, _roda),
      child: SizedBox(
        height: altura,
        child: Stack(
          children: [
            Positioned(
              left: (_tela.width - _largura) / 2 + _dx,
              width: _largura,
              top: 0,
              height: altura,
              child: _Pagina(
                paginas: widget.paginas,
                indice: i,
                pixels: (_largura * _dpr).round(),
                aoMedir: (razao) => _medida(i, razao),
                aoPular: () => _pular(1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<ShortcutActivator, VoidCallback> get _teclas {
    void mais() => _ampliar(1.15);
    void menos() => _ampliar(1 / 1.15);
    void nada() {}
    return {
      const SingleActivator(LogicalKeyboardKey.arrowDown): () => _andar(.15),
      const SingleActivator(LogicalKeyboardKey.arrowUp): () => _andar(-.15),
      const SingleActivator(LogicalKeyboardKey.space): () => _andar(.85),
      const SingleActivator(LogicalKeyboardKey.space, shift: true): () =>
          _andar(-.85),
      const SingleActivator(LogicalKeyboardKey.pageDown): () => _andar(.85),
      const SingleActivator(LogicalKeyboardKey.pageUp): () => _andar(-.85),
      const SingleActivator(LogicalKeyboardKey.arrowRight): () => _pular(1),
      const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _pular(-1),
      const SingleActivator(LogicalKeyboardKey.home): () => _irPara(0),
      const SingleActivator(LogicalKeyboardKey.end): () {
        _rolou = true;
        _irPara(_total - 1, fim: true);
      },
      const SingleActivator(LogicalKeyboardKey.equal): mais,
      const SingleActivator(LogicalKeyboardKey.add): mais,
      const SingleActivator(LogicalKeyboardKey.numpadAdd): mais,
      const SingleActivator(LogicalKeyboardKey.minus): menos,
      const SingleActivator(LogicalKeyboardKey.numpadSubtract): menos,
      const SingleActivator(LogicalKeyboardKey.digit0): () =>
          widget.controle.mudarZoom(1),
      const SingleActivator(LogicalKeyboardKey.keyW): () =>
          widget.controle.alternarTelaCheia(_tela.width),
      // Teclas do leitor de páginas que aqui não querem dizer nada.
      const SingleActivator(LogicalKeyboardKey.keyD): nada,
      const SingleActivator(LogicalKeyboardKey.keyH): nada,
      const SingleActivator(LogicalKeyboardKey.digit1): nada,
    };
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return CallbackShortcuts(
      bindings: _teclas,
      child: Focus(
        focusNode: _foco,
        child: LayoutBuilder(
          builder: (context, limites) {
            _medirColuna(limites.biggest, dpr);
            final r = _rolagem;
            if (r == null) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: FolhaCarregando(proporcao: .7)),
              );
            }
            const centro = ValueKey('centro');
            SliverChildBuilderDelegate fila(
              int quantas,
              int Function(int) de,
            ) => SliverChildBuilderDelegate(
              (context, i) => _item(context, de(i)),
              childCount: quantas,
              addAutomaticKeepAlives: false,
            );
            return Listener(
              onPointerDown: _desceu,
              onPointerMove: _moveu,
              onPointerUp: _soltou,
              onPointerCancel: _soltou,
              onPointerPanZoomStart: (_) => _zoomDaPinca = widget.controle.zoom,
              onPointerPanZoomUpdate: (e) {
                if (e.scale != 1) {
                  widget.controle.mudarZoom(
                    _zoomDaPinca * e.scale,
                    ancora: e.localPosition,
                  );
                }
              },
              child: GestureDetector(
                supportedDevices: const {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.stylus,
                },
                onTapUp: _toque,
                child: NotificationListener<ScrollNotification>(
                  onNotification: _aviso,
                  child: ScrollConfiguration(
                    // A barra pularia: o tamanho total é só estimado.
                    behavior: ScrollConfiguration.of(context)
                        .copyWith(scrollbars: false, overscroll: false),
                    child: CustomScrollView(
                      // Um salto recomeça a lista na página pedida.
                      key: ObjectKey(r),
                      controller: r,
                      center: centro,
                      physics: _pinca
                          ? const NeverScrollableScrollPhysics()
                          : const ClampingScrollPhysics(),
                      scrollCacheExtent: ScrollCacheExtent.pixels(
                        limites.maxHeight,
                      ),
                      slivers: [
                        SliverList(
                          delegate: fila(_centro, (i) => _centro - 1 - i),
                        ),
                        SliverList(
                          key: centro,
                          delegate: fila(_total - _centro, (i) => _centro + i),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Rolagem extends ScrollController {
  _Rolagem(double inicio, this.fimReal)
    : super(initialScrollOffset: inicio, keepScrollOffset: false);

  final double? Function() fimReal;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _Posicao(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
    initialPixels: initialScrollOffset,
    fimReal: fimReal,
  );
}

/// Com um centro, a lista não deixa o fim ficar acima da página central. Aqui
/// deixa, para as últimas páginas curtas não sobrarem com um vazio embaixo.
class _Posicao extends ScrollPositionWithSingleContext {
  _Posicao({
    required super.physics,
    required super.context,
    required this.fimReal,
    super.initialPixels,
    super.oldPosition,
  });

  final double? Function() fimReal;

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    var maximo = maxScrollExtent;
    if (maximo == 0 && minScrollExtent < 0) {
      final fim = fimReal();
      if (fim != null && fim < 0) maximo = math.max(minScrollExtent, fim);
    }
    return super.applyContentDimensions(minScrollExtent, maximo);
  }
}

/// Uma página, decodificada na largura em que aparece e solta junto com ela.
class _Pagina extends StatefulWidget {
  const _Pagina({
    required this.paginas,
    required this.indice,
    required this.pixels,
    required this.aoMedir,
    required this.aoPular,
  });

  final Paginas paginas;
  final int indice;
  final int pixels; // largura na tela, em pixels do aparelho
  final void Function(double razao) aoMedir;
  final VoidCallback aoPular;

  @override
  State<_Pagina> createState() => _PaginaState();
}

class _PaginaState extends State<_Pagina> {
  ui.Image? _imagem;
  bool _falhou = false;
  int _pedida = 0; // largura da última decodificação pedida
  int _pedido = 0;
  Timer? _depois;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A primeira leitura sai daqui: antes disso não há de quem herdar.
    if (_pedida == 0 && !(_depois?.isActive ?? false)) unawaited(_carregar());
  }

  @override
  void didUpdateWidget(_Pagina velho) {
    super.didUpdateWidget(velho);
    final w = widget.pixels;
    // Só redecodifica quando a diferença aparece, e depois que o zoom para.
    if (_pedida != 0 && (w > _pedida * 1.2 || w < _pedida * .6)) {
      _depois?.cancel();
      _depois = Timer(const Duration(milliseconds: 250), _carregar);
    }
  }

  @override
  void dispose() {
    _depois?.cancel();
    _imagem?.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    if (!mounted) return;
    // Numa rolagem muito rápida, espera: a página pode passar sem ser vista.
    if (Scrollable.recommendDeferredLoadingForContext(context)) {
      _depois?.cancel();
      _depois = Timer(const Duration(milliseconds: 100), _carregar);
      return;
    }
    final pedido = ++_pedido;
    bool vale() => mounted && pedido == _pedido;
    _pedida = widget.pixels;
    var medida = false;
    try {
      final dados = await widget.paginas.ler(widget.indice);
      if (!vale()) return;
      final buffer = await ui.ImmutableBuffer.fromUint8List(dados);
      ui.Image? imagem;
      try {
        final d = await ui.ImageDescriptor.encoded(buffer);
        try {
          if (!vale()) return;
          widget.aoMedir(d.width / d.height);
          medida = true;
          final (w, h) = tamanhoDeDecodificacao(d.width, d.height, _pedida);
          final codec = await d.instantiateCodec(
            targetWidth: w,
            targetHeight: h,
          );
          imagem = (await codec.getNextFrame()).image;
          codec.dispose();
        } finally {
          d.dispose();
        }
      } finally {
        buffer.dispose();
      }
      if (!vale()) {
        imagem.dispose();
        return;
      }
      setState(() {
        _imagem?.dispose();
        _imagem = imagem;
        _falhou = false;
      });
    } catch (_) {
      if (!vale()) return;
      // Sem medida, uma última página estragada nunca daria o livro por lido.
      if (!medida) widget.aoMedir(_LeitorContinuoState._razaoPadrao);
      setState(() => _falhou = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final imagem = _imagem;
    if (imagem != null) {
      return RawImage(
        image: imagem,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
        debugImageLabel: tr('Página {0}', [widget.indice + 1]),
      );
    }
    if (!_falhou) return const SizedBox.expand();
    return Center(
      child: PaginaDanificada(
        numero: widget.indice + 1,
        proporcao: .7,
        ultima: widget.indice == widget.paginas.total - 1,
        aoPular: widget.aoPular,
        aoTentar: () {
          widget.paginas.esquecer(widget.indice);
          setState(() => _falhou = false);
          unawaited(_carregar());
        },
      ),
    );
  }
}

/// Maior lado e área de uma página decodificada: acima disso a placa de vídeo
/// recusa a textura ou a memória estoura.
const ladoMaximo = 16384;
const areaMaxima = 24 * 1000 * 1000;

/// Do tamanho em que aparece, sem nunca ampliar, dentro dos limites.
(int, int) tamanhoDeDecodificacao(int largura, int altura, int naTela) {
  var escala = math.min(1.0, naTela / largura);
  escala = math.min(escala, ladoMaximo / (altura * 1.0));
  escala = math.min(escala, math.sqrt(areaMaxima / (largura * 1.0 * altura)));
  return (
    math.max(1, (largura * escala).floor()),
    math.max(1, (altura * escala).floor()),
  );
}

/// Ajustes do webtoon: largura, sentido e o que fazer no fim.
Future<void> mostrarAjustesContinuos(
  BuildContext context, {
  required ControleContinuo controle,
  required Direcao? direcao,
  required void Function(Direcao?) escolherDirecao,
  required TomDaLeitura tom,
  required Conforto conforto,
}) {
  Widget painel(BuildContext context) => ListenableBuilder(
    listenable: controle,
    builder: (context, _) {
      final cores = Theme.of(context).colorScheme;
      Widget titulo(String texto) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 6),
        child: Text(
          texto,
          style: letra(13, 700).copyWith(color: cores.onSurface),
        ),
      );
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('Ajustes de leitura'),
              style: letra(20, 800).copyWith(color: cores.onSurface),
            ),
            titulo(tr('Largura da página')),
            Slider(
              value: controle.zoom,
              min: ControleContinuo.zoomMin,
              max: ControleContinuo.zoomMax,
              label: '${(controle.zoom * 100).round()}%',
              divisions: 72,
              onChanged: controle.mudarZoom,
            ),
            titulo(tr('Conforto')),
            GrupoDoConforto(conforto, margens: false),
            titulo(tr('Cor da página')),
            GrupoDoTom(tom),
            titulo(tr('Abrir o próximo capítulo ao terminar')),
            Segmentado<bool>(
              opcoes: const [false, true],
              atual: controle.proximo,
              nome: (o) => o ? tr('Sim') : tr('Não'),
              escolher: controle.definirProximo,
            ),
            titulo(tr('Sentido da leitura')),
            Segmentado<Direcao?>(
              opcoes: const [null, Direcao.ocidental, Direcao.manga],
              atual: direcao,
              nome: (o) => switch (o) {
                null => tr('Automático'),
                Direcao.manga => tr('Mangá'),
                _ => tr('HQ'),
              },
              escolher: (o) {
                Navigator.of(context).pop();
                escolherDirecao(o);
              },
            ),
          ],
        ),
      );
    },
  );
  if (telefone(context)) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      barrierColor: Colors.transparent,
      builder: painel,
    );
  }
  return showDialog<void>(
    context: context,
    barrierColor: Colors.transparent,
    builder: (context) => Dialog(
      alignment: Alignment.centerRight,
      child: SizedBox(width: 340, child: painel(context)),
    ),
  );
}
