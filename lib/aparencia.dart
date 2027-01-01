import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:system_theme/system_theme.dart';

import 'estilos/cores_novas.dart';
import 'estilos/ios/cores_ios.dart';
import 'estilos/pixel/cores_pixel.dart';
import 'estilos/quadrinhos/cores_quadrinhos.dart';
import 'tema.dart';
import 'estilos/textos.dart';

/// Claro ou escuro, separado do tema.
enum Brilho {
  sistema('Sistema'),
  claro('Claro'),
  escuro('Escuro'),
  preto('Preto');

  const Brilho(this._nome);
  final String _nome;
  String get nome => tr(_nome);
}

/// O tema: um estilo completo, com layout e navegação próprios.
enum Jeito {
  frames('Frames'),
  ios('iOS'),
  pixel('Pixel Style'),
  quadrinhos('Quadrinhos'),
  nanquim('Nanquim'),
  banca('Banca'),
  cinema('Cinema'),
  prancheta('Prancheta');

  const Jeito(this._nome);
  final String _nome;
  String get nome => tr(_nome);
}

/// Nomes gravados por versões anteriores.
const _jeitosAntigos = {
  'iphone': 'ios',
  'android': 'pixel',
  'gibi': 'quadrinhos',
};

/// Os "temas" antigos que só trocavam cor: viram claro ou escuro, e a cor
/// deles vira a cor de destaque (se não havia outra escolhida).
const _temasAntigos = {
  'gibi': (Brilho.claro, null),
  'jornal': (Brilho.claro, '#8F3B12'),
  'nanquim': (Brilho.claro, '#000000'),
  'chiclete': (Brilho.claro, '#B0185E'),
  'noite': (Brilho.escuro, '#6FB1FF'),
  'mata': (Brilho.escuro, '#7FD6A2'),
  'uva': (Brilho.escuro, '#D7A1FF'),
};

/// Escolhas de fábrica do que não é claro/escuro nem cor.
const visualDeFabrica = <String, Object>{
  'jeito': 'frames',
  'idioma': 'sistema',
  'fundo': 'cores',
  'forca': 60.0,
  'desfoque': 0.0,
  'escurecer': 0.0,
  'mexe': false,
  'papel': 'brilho',
  'capa': 150.0,
  'vao': 30.0,
  'raio': 4.0,
  'nomes': true,
  'inicio': 'destaque',
  'serie': 'prateleira',
  'prat': 'madeira',
  'titulo': 'Figtree',
  'apelido': 'Leitor',
  'banner': '',
  'perfil': '',
  'foto': '',
  'inverterMouse': false,
  'sentidoPorArquivo': false,
  'lapis': true,
};

/// Cores prontas, além da do sistema e da do Frames.
const destaquesProntos = <(String, Color)>[
  ('Azul', Color(0xFF2F6FE0)),
  ('Turquesa', Color(0xFF12999B)),
  ('Verde', Color(0xFF3C9A52)),
  ('Amarelo', Color(0xFFF2C14E)),
  ('Vermelho', Color(0xFFD8433B)),
  ('Rosa', Color(0xFFD63C7C)),
  ('Roxo', Color(0xFF7F57D1)),
];

/// As mesmas, com o nome no idioma em uso.
List<(String, Color)> coresProntas() => [
  for (final (nome, cor) in destaquesProntos) (tr(nome), cor),
];

/// As escolhas de tema, claro/escuro e cor, guardadas entre sessões. Valem
/// para o app inteiro.
class Aparencia extends ChangeNotifier {
  static const _chaveDoBrilho = 'tema';
  static const _chaveDaCor = 'cor_destaque';
  static const _doFrames = 'frames';
  static const _doSistema = 'sistema';
  static const _chaveDoVisual = 'visual';

  final _visual = Map<String, Object>.of(visualDeFabrica);
  final _historia = <(Brilho, String?, Map<String, Object>)>[];

  String texto(String chave) {
    final v = _visual[chave]! as String;
    // O nome de fábrica do perfil acompanha o idioma.
    return chave == 'apelido' && v == visualDeFabrica[chave] ? tr(v) : v;
  }

  double valor(String chave) => (_visual[chave]! as num).toDouble();
  bool ligado(String chave) => _visual[chave]! as bool;
  Jeito get jeito => Jeito.values.asNameMap()[texto('jeito')] ?? Jeito.frames;
  bool get podeDesfazer => _historia.isNotEmpty;

  String? _ultimaChave;
  DateTime _ultimaVez = DateTime(0);

  /// Muda uma escolha do visual, guardando a anterior para o Desfazer.
  void mudar(String chave, Object novo) {
    if (_visual[chave] == novo) return;
    // Arrastar um controle manda muitas mudanças: desfaz o gesto inteiro.
    final continua =
        novo is double &&
        _ultimaChave == chave &&
        DateTime.now().difference(_ultimaVez).inMilliseconds < 600;
    if (!continua) _lembrar();
    _ultimaChave = chave;
    _ultimaVez = DateTime.now();
    _visual[chave] = novo;
    _gravarVisual();
  }

  void _lembrar() {
    _historia.add((_brilho, _escolha, Map.of(_visual)));
    if (_historia.length > 40) _historia.removeAt(0);
  }

  void desfazer() {
    if (_historia.isEmpty) return;
    final (modo, escolha, visual) = _historia.removeLast();
    _ultimaChave = null;
    _brilho = modo;
    _escolha = escolha;
    _visual
      ..clear()
      ..addAll(visual);
    _gravarTudo();
  }

  /// Volta tudo ao original.
  void restaurar() {
    _lembrar();
    _brilho = Brilho.sistema;
    _escolha = null;
    _visual
      ..clear()
      ..addAll(visualDeFabrica);
    _gravarTudo();
  }

  /// Copia a imagem para a pasta do app: o original pode mudar de lugar.
  Future<void> guardarFoto(String chave, String origem) async {
    final pasta = await getApplicationSupportDirectory();
    final destino = p.join(
      pasta.path,
      '${chave}_${DateTime.now().millisecondsSinceEpoch}${p.extension(origem)}',
    );
    await File(origem).copy(destino);
    mudar(chave, destino);
  }

  void _gravarTudo() {
    _mudou = true;
    _avisar();
    unawaited(
      SharedPreferences.getInstance().then((g) async {
        await g.setString(_chaveDoBrilho, _brilho.name);
        final e = _escolha;
        e == null
            ? await g.remove(_chaveDaCor)
            : await g.setString(_chaveDaCor, e);
        await g.setString(_chaveDoVisual, jsonEncode(_visual));
      }),
    );
  }

  void _gravarVisual() {
    _mudou = true;
    _avisar();
    unawaited(
      SharedPreferences.getInstance().then(
        (g) => g.setString(_chaveDoVisual, jsonEncode(_visual)),
      ),
    );
  }

  Brilho _brilho = Brilho.sistema;

  /// Nulo (de fábrica) ou 'sistema': a do sistema, e sem ela a do tema.
  /// 'frames': a do tema. '#RRGGBB': escolhida.
  String? _escolha;

  /// Nulo quando o sistema não informa; aí vale a do Frames.
  Color? corDoSistema;

  StreamSubscription<Object?>? _ouvinte;
  bool _descartada = false;
  bool _mudou = false;

  Brilho get brilho => _brilho;
  bool get corVemDoSistema => _escolha == null || _escolha == _doSistema;
  bool get corDoFrames => _escolha == _doFrames;

  /// A cor escolhida à mão (pronta ou outra).
  Color? get corEscolhida {
    final e = _escolha;
    if (e == null || !e.startsWith('#')) return null;
    final valor = int.tryParse(e.substring(1), radix: 16);
    return valor == null ? null : Color(0xFF000000 | valor);
  }

  /// A cor que alimenta os temas; nula é a do Frames.
  Color? get semente => corVemDoSistema ? corDoSistema : corEscolhida;

  Future<void> carregar() async {
    final guardado = await SharedPreferences.getInstance();
    // Uma escolha feita enquanto o disco respondia não é desfeita.
    if (_descartada || _mudou) return;
    final gravado = guardado.getString(_chaveDoBrilho);
    final antigo = _temasAntigos[gravado];
    _brilho =
        antigo?.$1 ?? Brilho.values.asNameMap()[gravado] ?? Brilho.sistema;
    _escolha = guardado.getString(_chaveDaCor) ?? antigo?.$2;
    try {
      final lido =
          jsonDecode(guardado.getString(_chaveDoVisual) ?? '{}') as Map;
      for (final e in lido.entries) {
        final fabrica = visualDeFabrica[e.key];
        final v = e.value;
        if (fabrica is double && v is num) {
          _visual[e.key as String] = v.toDouble();
        } else if (fabrica != null && v.runtimeType == fabrica.runtimeType) {
          _visual[e.key as String] = v as Object;
        }
      }
      final jeito = _visual['jeito']! as String;
      _visual['jeito'] = _jeitosAntigos[jeito] ?? jeito;
      // "Banca" era o papel do Gibi: agora é o tema Quadrinhos.
      if (gravado == 'gibi') _visual['jeito'] = 'quadrinhos';
    } on Object catch (erro) {
      debugPrint('Visual guardado ilegível: $erro');
    }
    _avisar();
  }

  /// Lê o destaque do sistema e acompanha a troca. Só o app de verdade chama:
  /// depende de código nativo.
  Future<void> ouvirSistema() async {
    try {
      SystemTheme.fallbackColor = Cores.claro.primary;
      await SystemTheme.accentColor.load();
      corDoSistema = SystemTheme.accentColor.accent;
      _ouvinte = SystemTheme.onChange.listen((cor) {
        corDoSistema = cor.accent;
        _avisar();
      }, onError: (Object _) {});
      _avisar();
    } catch (erro) {
      // Sem a cor do sistema o app abre igual, com a do Frames.
      debugPrint('Cor do sistema indisponível: $erro');
    }
  }

  void escolherBrilho(Brilho brilho) {
    _lembrar();
    _brilho = brilho;
    _gravar(_chaveDoBrilho, brilho.name);
  }

  void escolherTema(Jeito jeito) => mudar('jeito', jeito.name);

  void usarCorDoSistema() {
    _lembrar();
    _escolha = _doSistema;
    _gravar(_chaveDaCor, _doSistema);
  }

  /// A cor própria do tema em uso.
  void usarCorDoFrames() {
    _lembrar();
    _escolha = _doFrames;
    _gravar(_chaveDaCor, _doFrames);
  }

  void usarCor(Color cor) {
    _lembrar();
    final rgb = cor.toARGB32() & 0xFFFFFF;
    _escolha = '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
    _gravar(_chaveDaCor, _escolha);
  }

  void _gravar(String chave, String? valor) {
    _mudou = true;
    _avisar();
    unawaited(
      SharedPreferences.getInstance().then(
        (g) => valor == null ? g.remove(chave) : g.setString(chave, valor),
      ),
    );
  }

  void _avisar() {
    if (_descartada) return;
    usarIdioma(texto('idioma'));
    letraDosTitulos = switch (jeito) {
      Jeito.quadrinhos => 'Barlow',
      Jeito.ios || Jeito.pixel || Jeito.banca => 'Figtree',
      Jeito.cinema => 'Barlow',
      Jeito.prancheta => 'Comic',
      Jeito.nanquim => 'Barlow',
      Jeito.frames => texto('titulo'),
    };
    notifyListeners();
  }

  @override
  void dispose() {
    _descartada = true;
    letraDosTitulos = 'Figtree';
    idiomaAtual = 'pt';
    unawaited(_ouvinte?.cancel());
    super.dispose();
  }

  // Os temas prontos para o MaterialApp.

  ThemeData get temaClaro => temaDe(_brilho, Brightness.light);
  ThemeData get temaEscuro => temaDe(_brilho, Brightness.dark);

  ThemeMode get themeMode => switch (_brilho) {
    Brilho.sistema => ThemeMode.system,
    Brilho.claro => ThemeMode.light,
    Brilho.escuro || Brilho.preto => ThemeMode.dark,
  };

  /// O tema atual nesse [brilho]. [sistema] só importa em "Sistema".
  ThemeData temaDe(Brilho brilho, Brightness sistema) {
    final preto = brilho == Brilho.preto;
    final escuro = switch (brilho) {
      Brilho.sistema => sistema == Brightness.dark,
      Brilho.claro => false,
      Brilho.escuro || Brilho.preto => true,
    };
    final gibi = jeito == Jeito.quadrinhos;
    // A leitura é escura em qualquer tema e não muda com o estilo.
    final leitor = preto
        ? Cores.preto
        : gibi && !escuro
        ? Cores.gibiNoLeitor
        : Cores.escuro;
    final estilo = Estilo(
      leitor: pintar(leitor, semente),
      fundoDoLeitor: preto ? const Color(0xFF000000) : Cores.fundoDoLeitor,
      jeito: jeito.name,
    );
    return switch (jeito) {
      Jeito.ios => temaIos(
        escuro: escuro,
        preto: preto,
        semente: semente,
        estilo: estilo,
      ),
      // Cor dinâmica: sem escolha, o Pixel Style segue a do aparelho.
      Jeito.pixel => temaPixel(
        escuro: escuro,
        preto: preto,
        semente: semente ?? corDoSistema,
        estilo: estilo,
      ),
      // O amarelo é do tema; só uma cor escolhida à mão o troca.
      Jeito.quadrinhos => temaQuadrinhos(
        escuro: escuro,
        preto: preto,
        semente: corEscolhida,
        estilo: estilo,
      ),
      // Preto, branco e um vermelho de carimbo; a cor do sistema não entra.
      Jeito.nanquim => tema(
        pintar(
          !escuro
              ? Cores.nanquimClaro
              : preto
              ? Cores.nanquimPreto
              : Cores.nanquimEscuro,
          corEscolhida,
        ),
        estilo: estilo,
      ),
      // Cada um tem a própria paleta; só a cor escolhida à mão a troca.
      Jeito.banca || Jeito.cinema || Jeito.prancheta => temaNovo(
        jeito,
        escuro: escuro,
        preto: preto,
        semente: corEscolhida,
        estilo: estilo,
      ),
      Jeito.frames => tema(
        pintar(
          !escuro
              ? Cores.claro
              : preto
              ? Cores.preto
              : Cores.escuro,
          semente,
        ),
        estilo: estilo,
      ),
    };
  }
}

/// Entrega a [Aparencia] às telas e as redesenha quando ela muda.
class ComAparencia extends InheritedNotifier<Aparencia> {
  const ComAparencia({
    super.key,
    required Aparencia aparencia,
    required super.child,
  }) : super(notifier: aparencia);

  static Aparencia of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ComAparencia>()!.notifier!;
}
