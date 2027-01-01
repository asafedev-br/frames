/// O que deixa a leitura mais cômoda: margens aparadas, tela acesa, botões de
/// volume, páginas que passam sozinhas e o tempo que falta.
library;

import 'dart:async';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../arquivos/android.dart';
import '../estilos/textos.dart';
import '../tema.dart';
import 'moldura.dart';

class Conforto extends ChangeNotifier {
  static const _prefixo = 'conforto_';

  /// Corta a margem lisa em volta da arte.
  bool semMargens = false;

  /// Os botões de volume viram a página (Android).
  bool volume = false;

  /// A tela não apaga enquanto há leitura.
  bool telaAcesa = true;

  /// De quantos em quantos segundos a página passa sozinha.
  int intervalo = 20;

  /// Ligado só nesta leitura: abrir um quadrinho já andando seria um susto.
  bool sozinho = false;

  static const intervalos = [8, 15, 20, 30, 60];

  bool _fechado = false;

  Future<void> carregar() async {
    final g = await SharedPreferences.getInstance();
    if (_fechado) return;
    semMargens = g.getBool('${_prefixo}margens') ?? semMargens;
    volume = g.getBool('${_prefixo}volume') ?? volume;
    telaAcesa = g.getBool('${_prefixo}acesa') ?? telaAcesa;
    final i = g.getInt('${_prefixo}intervalo');
    if (intervalos.contains(i)) intervalo = i!;
    final ms = g.getInt('${_prefixo}por_pagina');
    if (ms != null && ms > 0) _porPagina = ms.toDouble();
    notifyListeners();
  }

  void _guardar(String chave, Object valor) => unawaited(
    SharedPreferences.getInstance().then(
      (g) => valor is bool
          ? g.setBool('$_prefixo$chave', valor)
          : g.setInt('$_prefixo$chave', valor as int),
    ),
  );

  void aparar(bool v) {
    semMargens = v;
    _guardar('margens', v);
    notifyListeners();
  }

  void usarVolume(bool v) {
    volume = v;
    _guardar('volume', v);
    notifyListeners();
  }

  void manterAcesa(bool v) {
    telaAcesa = v;
    _guardar('acesa', v);
    notifyListeners();
  }

  /// Nulo para de passar sozinho.
  void passarSozinho(int? segundos) {
    sozinho = segundos != null;
    if (segundos != null && segundos != intervalo) {
      intervalo = segundos;
      _guardar('intervalo', segundos);
    }
    notifyListeners();
  }

  // O tempo que falta, pelo ritmo de quem lê.

  double? _porPagina;
  int _amostras = 0;
  int? _pagina;
  final _relogio = Stopwatch();

  /// Outro quadrinho: a página de antes não conta mais.
  void recomecar() {
    _pagina = null;
    _relogio
      ..stop()
      ..reset();
  }

  void chegou(int pagina) {
    final antes = _pagina;
    if (antes == pagina) return;
    _pagina = pagina;
    anotarTempo(
      antes == null ? 0 : pagina - antes,
      _relogio.elapsedMilliseconds,
    );
    _relogio
      ..reset()
      ..start();
  }

  /// Folhear depressa, saltar e largar o quadrinho aberto não são ritmo.
  void anotarTempo(int paginas, int ms) {
    if (paginas < 1 || paginas > 2) return;
    final cada = ms / paginas;
    if (cada < 1500 || cada > 180000) return;
    final velho = _porPagina;
    _porPagina = velho == null ? cada : velho * .85 + cada * .15;
    if (++_amostras % 5 == 0) _guardar('por_pagina', _porPagina!.round());
  }

  /// Nulo enquanto o ritmo não é conhecido.
  Duration? falta(int paginas) => _porPagina == null || paginas <= 0
      ? null
      : Duration(milliseconds: (_porPagina! * paginas).round());

  @override
  void dispose() {
    _fechado = true;
    super.dispose();
  }
}

String textoDoTempo(Duration d) {
  final min = (d.inSeconds / 60).round();
  if (min < 1) return tr('Falta menos de 1 min');
  if (min < 60) return tr('Faltam uns {0} min', [min]);
  return tr('Faltam uns {0} h {1} min', [min ~/ 60, min % 60]);
}

/// Deixa a tela acesa por dez minutos a cada página. Quem dorme no meio da
/// leitura não acorda sem bateria.
class TelaAcesa {
  static const _folga = Duration(minutes: 10);

  Timer? _apagar;
  bool _acesa = false;

  void renovar() {
    _apagar?.cancel();
    _apagar = Timer(_folga, soltar);
    if (_acesa) return;
    _acesa = true;
    _pedir(true);
  }

  void soltar() {
    _apagar?.cancel();
    if (!_acesa) return;
    _acesa = false;
    _pedir(false);
  }

  static void _pedir(bool acesa) {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    try {
      if (Platform.isAndroid) {
        unawaited(manterTelaAcesa(acesa).catchError((Object _) {}));
      } else if (Platform.isWindows) {
        // ES_CONTINUOUS, com ES_DISPLAY_REQUIRED e ES_SYSTEM_REQUIRED.
        _estado(acesa ? 0x80000003 : 0x80000000);
      }
    } catch (e) {
      debugPrint('A tela segue a regra do sistema: $e');
    }
  }

  static final _estado = ffi.DynamicLibrary.open('kernel32.dll')
      .lookupFunction<ffi.Uint32 Function(ffi.Uint32), int Function(int)>(
        'SetThreadExecutionState',
      );
}

/// A parte da página que tem arte, em frações. Nulo quando não há margem lisa
/// que valha o corte.
///
/// [rgba] é a página reduzida a [w] por [h]. Cada lado corta no máximo 15%, e
/// só enquanto a linha inteira tem a cor do canto: quadro que sangra até a
/// borda fica como está.
ui.Rect? areaComArte(Uint8List rgba, int w, int h) {
  if (w < 16 || h < 16) return null;
  int canto(int x, int y) => (y * w + x) * 4;
  bool perto(int a, int b) =>
      (rgba[a] - rgba[b]).abs() < 22 &&
      (rgba[a + 1] - rgba[b + 1]).abs() < 22 &&
      (rgba[a + 2] - rgba[b + 2]).abs() < 22;

  /// Linhas lisas a partir de uma borda. Pó de digitalização é perdoado.
  int lisas(int maximo, int tamanho, int Function(int linha, int i) ponto) {
    final base = ponto(1, tamanho ~/ 2);
    final tolera = tamanho ~/ 100;
    for (var l = 0; l < maximo; l++) {
      var fora = 0;
      for (var i = 0; i < tamanho; i++) {
        if (!perto(ponto(l, i), base) && ++fora > tolera) return l;
      }
    }
    return maximo;
  }

  final mx = (w * .15).floor(), my = (h * .15).floor();
  // Um ponto de folga, para o traço não encostar no corte.
  int folga(int n) => math.max(0, n - 1);
  final topo = folga(lisas(my, w, (l, i) => canto(i, l)));
  final base = folga(lisas(my, w, (l, i) => canto(i, h - 1 - l)));
  final esq = folga(lisas(mx, h, (l, i) => canto(l, i)));
  final dir = folga(lisas(mx, h, (l, i) => canto(w - 1 - l, i)));
  if ((esq + dir) / w < .02 && (topo + base) / h < .02) return null;
  return ui.Rect.fromLTRB(esq / w, topo / h, 1 - dir / w, 1 - base / h);
}

/// A página sem as margens lisas, com o tamanho que passa a ter. Sem margem,
/// devolve a mesma imagem. A [imagem] passa a ser de quem chama de novo.
Future<(ui.Image, Size)> apararMargens(ui.Image imagem, Size tamanho) async {
  const w = 180;
  final h = (w * imagem.height / imagem.width).round().clamp(16, 720);
  ui.Image desenhar(Rect de, int w, int h, FilterQuality q) {
    final gravador = ui.PictureRecorder();
    Canvas(gravador).drawImageRect(
      imagem,
      de,
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..filterQuality = q,
    );
    final quadro = gravador.endRecording();
    final saida = quadro.toImageSync(w, h);
    quadro.dispose();
    return saida;
  }

  final tudo = Rect.fromLTWH(
    0,
    0,
    imagem.width.toDouble(),
    imagem.height.toDouble(),
  );
  final mini = desenhar(tudo, w, h, FilterQuality.medium);
  final ByteData? dados;
  try {
    dados = await mini.toByteData();
  } finally {
    mini.dispose();
  }
  final area = dados == null
      ? null
      : areaComArte(dados.buffer.asUint8List(), w, h);
  if (area == null) return (imagem, tamanho);
  final de = Rect.fromLTRB(
    (area.left * tudo.width).roundToDouble(),
    (area.top * tudo.height).roundToDouble(),
    (area.right * tudo.width).roundToDouble(),
    (area.bottom * tudo.height).roundToDouble(),
  );
  final cortada = desenhar(
    de,
    de.width.toInt(),
    de.height.toInt(),
    FilterQuality.none,
  );
  imagem.dispose();
  return (
    cortada,
    Size(
      tamanho.width * de.width / tudo.width,
      tamanho.height * de.height / tudo.height,
    ),
  );
}

/// A lente sobre a página: mostra, aumentado, o que está em [ponto].
class Lupa extends StatelessWidget {
  const Lupa({
    super.key,
    required this.imagem,
    required this.onde,
    required this.ponto,
    required this.tela,
    required this.dedo,
  });

  final ui.Image imagem;

  /// Lugar da página na tela.
  final Rect onde;
  final Offset ponto;
  final Size tela;

  /// Com o dedo, a lente fica acima dele, senão ele a esconde.
  final bool dedo;

  static const aumento = 2.4;

  @override
  Widget build(BuildContext context) {
    final lado = math.min(dedo ? 220.0 : 300.0, tela.shortestSide * .62);
    final acima = dedo ? lado * .5 + 56 : 0.0;
    var centro = ponto - Offset(0, acima);
    // Perto do alto não cabe em cima: a lente vai para o lado livre.
    if (centro.dy < lado / 2 && dedo) {
      final x = ponto.dx < tela.width / 2 ? 1 : -1;
      centro = Offset(ponto.dx + x * (lado * .5 + 48), lado / 2);
    }
    final r = lado / 2;
    centro = Offset(
      centro.dx.clamp(r, math.max(r, tela.width - r)),
      centro.dy.clamp(r, math.max(r, tela.height - r)),
    );
    return Positioned(
      left: centro.dx - r,
      top: centro.dy - r,
      width: lado,
      height: lado,
      child: IgnorePointer(
        child: CustomPaint(
          key: const Key('lupa'),
          painter: _Lente(
            imagem,
            onde,
            ponto,
            Estilo.de(context).fundoDoLeitor,
            Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _Lente extends CustomPainter {
  _Lente(this.imagem, this.onde, this.ponto, this.fundo, this.aro);

  final ui.Image imagem;
  final Rect onde;
  final Offset ponto;
  final Color fundo;
  final Color aro;

  @override
  void paint(Canvas canvas, Size s) {
    final centro = s.center(Offset.zero);
    final r = s.width / 2;
    final circulo = Path()..addOval(Rect.fromCircle(center: centro, radius: r));
    canvas
      ..drawShadow(circulo, const Color(0xFF000000), 10, false)
      ..save()
      ..clipPath(circulo)
      ..drawPaint(Paint()..color = fundo);
    final canto = centro - (ponto - onde.topLeft) * Lupa.aumento;
    canvas
      ..drawImageRect(
        imagem,
        Rect.fromLTWH(0, 0, imagem.width.toDouble(), imagem.height.toDouble()),
        canto & onde.size * Lupa.aumento,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore()
      ..drawCircle(
        centro,
        r - 1.5,
        Paint()
          ..color = aro
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
  }

  @override
  bool shouldRepaint(_Lente a) =>
      a.ponto != ponto || a.imagem != imagem || a.onde != onde;
}

/// Quanto falta para a página passar sozinha: um fio no pé da tela.
class FioDoTempo extends StatelessWidget {
  const FioDoTempo(this.tempo, {super.key});

  final Animation<double> tempo;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        size: const Size(double.infinity, 3),
        painter: _Fio(tempo, Theme.of(context).colorScheme.primary),
      ),
    ),
  );
}

class _Fio extends CustomPainter {
  _Fio(this.tempo, this.cor) : super(repaint: tempo);

  final Animation<double> tempo;
  final Color cor;

  @override
  void paint(Canvas canvas, Size s) => canvas.drawRect(
    Rect.fromLTWH(0, 0, s.width * tempo.value, s.height),
    Paint()..color = cor,
  );

  @override
  bool shouldRepaint(_Fio a) => a.cor != cor || a.tempo != tempo;
}

/// O grupo "Conforto" dos ajustes de leitura.
class GrupoDoConforto extends StatelessWidget {
  const GrupoDoConforto(this.conforto, {super.key, this.margens = true});

  final Conforto conforto;

  /// O webtoon já não tem margem.
  final bool margens;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: conforto,
    builder: (context, _) {
      final cores = Theme.of(context).colorScheme;
      Widget liga(String nome, bool valor, void Function(bool) mudar) =>
          MergeSemantics(
            child: InkWell(
              onTap: () => mudar(!valor),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        nome,
                        style: letra(14, 500).copyWith(color: cores.onSurface),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch(value: valor, onChanged: mudar),
                  ],
                ),
              ),
            ),
          );
      return Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (margens)
              liga(
                tr('Cortar margens em branco'),
                conforto.semMargens,
                conforto.aparar,
              ),
            liga(
              tr('Tela sempre acesa na leitura'),
              conforto.telaAcesa,
              conforto.manterAcesa,
            ),
            if (Theme.of(context).platform == TargetPlatform.android)
              liga(
                tr('Virar com os botões de volume'),
                conforto.volume,
                conforto.usarVolume,
              ),
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 6),
              child: Text(
                tr('Passar sozinho'),
                style: letra(14, 500).copyWith(color: cores.onSurface),
              ),
            ),
            Segmentado<int?>(
              opcoes: const [null, ...Conforto.intervalos],
              atual: conforto.sozinho ? conforto.intervalo : null,
              nome: (s) => s == null ? tr('Não') : '$s s',
              escolher: conforto.passarSozinho,
            ),
          ],
        ),
      );
    },
  );
}
