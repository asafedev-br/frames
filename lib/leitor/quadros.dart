/// Quadro a quadro: o app acha os quadros da página e leva a pessoa de um ao
/// outro, na ordem da leitura. Feito para telas pequenas.
library;

import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../biblioteca/icones.dart';
import '../estilos/textos.dart';
import '../tema.dart';
import 'moldura.dart';
import 'paginas.dart';
import 'tom.dart';

/// Os quadros de uma página, em frações dela, na ordem da leitura. Sem quadros
/// claros (página de arte solta, splash), devolve a página inteira.
List<Rect> acharQuadros(
  Uint8List rgba,
  int largura,
  int altura, {
  bool rtl = false,
}) {
  const inteira = [Rect.fromLTWH(0, 0, 1, 1)];
  if (largura < 8 || altura < 8) return inteira;
  final luz = Uint8List(largura * altura);
  for (var i = 0; i < luz.length; i++) {
    luz[i] =
        (rgba[i * 4] * 54 + rgba[i * 4 + 1] * 183 + rgba[i * 4 + 2] * 19) >> 8;
  }
  // Sarjeta branca é a regra; preta aparece em páginas de noite.
  List<Rect>? melhor;
  var nota = 0.0;
  for (final clara in [true, false]) {
    var caixas = _caixas(luz, largura, altura, clara: clara);
    if (caixas.isEmpty) caixas = [const Rect.fromLTWH(0, 0, 1, 1)];
    caixas = [
      for (final r in caixas) ..._partir(luz, largura, altura, r, clara: clara),
    ];
    if (caixas.length < 2 || caixas.length > 16) continue;
    final cobre = caixas.fold(0.0, (s, r) => s + r.width * r.height);
    if (cobre < .42) continue;
    if (cobre > nota) {
      nota = cobre;
      melhor = caixas;
    }
  }
  if (melhor == null) return inteira;
  return _ordenar(melhor, rtl);
}

List<Rect> _caixas(Uint8List luz, int w, int h, {required bool clara}) {
  // Inunda a sarjeta a partir das bordas da página.
  final fora = Uint8List(w * h);
  final fila = Int32List(w * h);
  var fim = 0;
  void entrar(int i) {
    if (fora[i] != 0) return;
    if (clara ? luz[i] < 226 : luz[i] > 22) return;
    fora[i] = 1;
    fila[fim++] = i;
  }

  for (var x = 0; x < w; x++) {
    entrar(x);
    entrar((h - 1) * w + x);
  }
  for (var y = 0; y < h; y++) {
    entrar(y * w);
    entrar(y * w + w - 1);
  }
  for (var k = 0; k < fim; k++) {
    final i = fila[k], x = i % w;
    if (x > 0) entrar(i - 1);
    if (x < w - 1) entrar(i + 1);
    if (i >= w) entrar(i - w);
    if (i < (h - 1) * w) entrar(i + w);
  }
  // O que sobrou são os quadros: cada mancha ligada vira uma caixa.
  final caixas = <Rect>[];
  for (var s = 0; s < w * h; s++) {
    if (fora[s] != 0) continue;
    var esq = w, dir = 0, topo = h, base = 0, area = 0;
    fim = 0;
    fora[s] = 2;
    fila[fim++] = s;
    for (var k = 0; k < fim; k++) {
      final i = fila[k], x = i % w, y = i ~/ w;
      area++;
      if (x < esq) esq = x;
      if (x > dir) dir = x;
      if (y < topo) topo = y;
      if (y > base) base = y;
      void ver(int j) {
        if (fora[j] == 0) {
          fora[j] = 2;
          fila[fim++] = j;
        }
      }

      if (x > 0) ver(i - 1);
      if (x < w - 1) ver(i + 1);
      if (y > 0) ver(i - w);
      if (y < h - 1) ver(i + w);
    }
    final r = Rect.fromLTRB(esq / w, topo / h, (dir + 1) / w, (base + 1) / h);
    // Número de página, letra solta e sujeira ficam de fora.
    if (r.width * r.height < .012 || area < w * h * .005) continue;
    caixas.add(r);
  }
  return _juntar(caixas);
}

/// Figura por cima da sarjeta gruda quadros vizinhos. Uma linha reta quase toda
/// da cor da sarjeta, de lado a lado da caixa, ainda diz onde cortar.
List<Rect> _partir(
  Uint8List luz,
  int w,
  int h,
  Rect r, {
  required bool clara,
  int fundo = 0,
}) {
  final e = (r.left * w).round(), d = (r.right * w).round();
  final t = (r.top * h).round(), b = (r.bottom * h).round();
  if (fundo > 4 || d - e < 24 || b - t < 24) return [r];
  bool vazio(int x, int y) {
    final v = luz[y * w + x];
    return clara ? v >= 226 : v <= 22;
  }

  // Quanto de cada linha é sarjeta.
  double cheia(bool deitada, int i) {
    var n = 0;
    if (deitada) {
      for (var x = e; x < d; x++) {
        if (vazio(x, i)) n++;
      }
      return n / (d - e);
    }
    for (var y = t; y < b; y++) {
      if (vazio(i, y)) n++;
    }
    return n / (b - t);
  }

  for (final deitada in [true, false]) {
    final de = deitada ? t : e, ate = deitada ? b : d;
    // Cada lado do corte precisa ter tamanho de quadro.
    final margem = math.max(
      ((ate - de) * .14).round(),
      ((deitada ? h : w) * .1).round(),
    );
    var onde = -1;
    var nota = .9;
    for (var i = de + margem; i < ate - margem; i++) {
      final v = math.min(cheia(deitada, i), cheia(deitada, i + 1));
      if (v > nota) {
        nota = v;
        onde = i;
      }
    }
    if (onde < 0) continue;
    final (x, y) = deitada
        ? (
            Rect.fromLTRB(r.left, r.top, r.right, onde / h),
            Rect.fromLTRB(r.left, (onde + 1) / h, r.right, r.bottom),
          )
        : (
            Rect.fromLTRB(r.left, r.top, onde / w, r.bottom),
            Rect.fromLTRB((onde + 1) / w, r.top, r.right, r.bottom),
          );
    return [
      for (final p in [x, y])
        ..._partir(luz, w, h, p, clara: clara, fundo: fundo + 1),
    ];
  }
  return [r];
}

/// Balão que sai do quadro, ou figura por cima de dois: caixas que se cobrem
/// viram uma só.
List<Rect> _juntar(List<Rect> caixas) {
  final saida = [...caixas];
  var mudou = true;
  while (mudou) {
    mudou = false;
    procura:
    for (var i = 0; i < saida.length; i++) {
      for (var j = i + 1; j < saida.length; j++) {
        final c = saida[i].intersect(saida[j]);
        if (c.width <= 0 || c.height <= 0) continue;
        final menor = math.min(
          saida[i].width * saida[i].height,
          saida[j].width * saida[j].height,
        );
        if (c.width * c.height < menor * .22) continue;
        final junta = saida[i].expandToInclude(saida[j]);
        saida
          ..removeAt(j)
          ..removeAt(i)
          ..add(junta);
        mudou = true;
        break procura;
      }
    }
  }
  return saida;
}

/// Corta a página em faixas de cima para baixo; dentro da faixa, em colunas.
List<Rect> _ordenar(List<Rect> caixas, bool rtl) {
  if (caixas.length < 2) return caixas;
  List<List<Rect>> faixas(double Function(Rect) de, double Function(Rect) ate) {
    final fila = [...caixas]..sort((a, b) => de(a).compareTo(de(b)));
    final grupos = <List<Rect>>[
      [fila.first],
    ];
    var limite = ate(fila.first);
    for (final r in fila.skip(1)) {
      // Uma folga: os quadros raramente são cortados retos.
      if (de(r) >= limite - .018) {
        grupos.add([r]);
      } else {
        grupos.last.add(r);
      }
      limite = math.max(limite, ate(r));
    }
    return grupos;
  }

  final linhas = faixas((r) => r.top, (r) => r.bottom);
  if (linhas.length > 1) {
    return [for (final l in linhas) ..._ordenar(l, rtl)];
  }
  final colunas = faixas((r) => r.left, (r) => r.right);
  if (colunas.length > 1) {
    return [
      for (final c in rtl ? colunas.reversed : colunas) ..._ordenar(c, rtl),
    ];
  }
  // Encaixe sem corte limpo: por altura e depois pelo lado.
  return [...caixas]..sort((a, b) {
    if ((a.top - b.top).abs() > .06) return a.top.compareTo(b.top);
    return rtl ? b.left.compareTo(a.left) : a.left.compareTo(b.left);
  });
}

/// Onde a pessoa saiu: a página, e se passou da última.
typedef SaidaDosQuadros = ({int pagina, bool fim});

Future<SaidaDosQuadros?> lerQuadroAQuadro(
  BuildContext context, {
  required Paginas paginas,
  required int pagina,
  required bool rtl,
  required TomDaLeitura tom,
}) {
  final tema = Theme.of(context);
  final parado = MediaQuery.disableAnimationsOf(context);
  return Navigator.of(context).push(
    PageRouteBuilder(
      transitionDuration: parado
          ? Duration.zero
          : const Duration(milliseconds: 220),
      reverseTransitionDuration: parado
          ? Duration.zero
          : const Duration(milliseconds: 180),
      pageBuilder: (_, _, _) => Theme(
        data: tema,
        child: QuadroAQuadro(
          paginas: paginas,
          inicial: pagina,
          rtl: rtl,
          tom: tom,
        ),
      ),
      transitionsBuilder: (_, a, _, child) =>
          FadeTransition(opacity: a, child: child),
    ),
  );
}

class _Pronta {
  _Pronta(this.imagem, this.quadros);

  final ui.Image imagem;
  final List<Rect> quadros;
}

class QuadroAQuadro extends StatefulWidget {
  const QuadroAQuadro({
    super.key,
    required this.paginas,
    required this.inicial,
    required this.rtl,
    required this.tom,
  });

  final Paginas paginas;
  final int inicial;
  final bool rtl;
  final TomDaLeitura tom;

  @override
  State<QuadroAQuadro> createState() => _QuadroAQuadroState();
}

class _QuadroAQuadroState extends State<QuadroAQuadro>
    with SingleTickerProviderStateMixin {
  static const _inteira = Rect.fromLTWH(0, 0, 1, 1);

  late final _anima = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final _curva = CurvedAnimation(
    parent: _anima,
    curve: Curves.easeInOutCubicEmphasized,
  );

  final _prontas = <int, Future<_Pronta?>>{};
  late int _pagina = widget.inicial;
  int _quadro = 0;
  bool _tudo = false; // a página inteira, para se situar
  bool _ajuda = true;
  bool _falhou = false;
  int _pedido = 0;
  _Pronta? _atual;
  Rect _de = _inteira;
  Rect _para = _inteira;
  double _deslize = 0;
  Duration _ultimaRoda = Duration.zero;

  @override
  void initState() {
    super.initState();
    unawaited(_abrir(widget.inicial));
  }

  @override
  void dispose() {
    _pedido = -1;
    _curva.dispose();
    _anima.dispose();
    for (final f in _prontas.values) {
      unawaited(f.then((p) => p?.imagem.dispose()));
    }
    super.dispose();
  }

  Future<_Pronta?> _preparar(int i) async {
    try {
      final dados = await widget.paginas.medir(i);
      final codec = await ui.instantiateImageCodecWithSize(
        await ui.ImmutableBuffer.fromUint8List(dados),
        getTargetSize: (w, h) {
          final maior = math.max(w, h);
          if (maior <= 3072) return const ui.TargetImageSize();
          return w >= h
              ? const ui.TargetImageSize(width: 3072)
              : const ui.TargetImageSize(height: 3072);
        },
      );
      final ui.Image imagem;
      try {
        imagem = (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
      final pequeno = await ui.instantiateImageCodec(
        dados,
        targetWidth: math.min(480, imagem.width),
      );
      final quadro = (await pequeno.getNextFrame()).image;
      pequeno.dispose();
      final bytes = (await quadro.toByteData())!.buffer.asUint8List();
      final w = quadro.width, h = quadro.height, rtl = widget.rtl;
      quadro.dispose();
      return _Pronta(imagem, await _procurar(bytes, w, h, rtl));
    } catch (_) {
      return null;
    }
  }

  // Estático para o isolate não levar o objeto junto.
  static Future<List<Rect>> _procurar(Uint8List b, int w, int h, bool rtl) =>
      Isolate.run(() => acharQuadros(b, w, h, rtl: rtl));

  Future<void> _abrir(int i, {bool doFim = false}) async {
    final pedido = ++_pedido;
    final pronta = await (_prontas[i] ??= _preparar(i));
    if (!mounted || pedido != _pedido) return;
    setState(() {
      _pagina = i;
      _atual = pronta;
      _falhou = pronta == null;
      _tudo = false;
      _quadro = doFim && pronta != null ? pronta.quadros.length - 1 : 0;
      _de = _inteira;
      _para = pronta?.quadros[_quadro] ?? _inteira;
    });
    _mover();
    if (i + 1 < widget.paginas.total) _prontas[i + 1] ??= _preparar(i + 1);
    // Só a vizinhança fica na memória.
    _prontas.removeWhere((k, f) {
      final longe = (k - i).abs() > 1;
      if (longe) unawaited(f.then((p) => p?.imagem.dispose()));
      return longe;
    });
  }

  void _mover() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _anima.value = 1;
    } else {
      unawaited(_anima.forward(from: 0));
    }
  }

  Rect get _agora => Rect.lerp(_de, _para, _curva.value)!;

  void _irPara(Rect destino) {
    _de = _agora;
    _para = destino;
    _mover();
  }

  void _andar(int passo) {
    final p = _atual;
    if (_ajuda) setState(() => _ajuda = false);
    if (_tudo && p != null) return _mostrarTudo();
    final n = _quadro + passo;
    if (p != null && n >= 0 && n < p.quadros.length) {
      setState(() => _quadro = n);
      return _irPara(p.quadros[n]);
    }
    final outra = _pagina + passo;
    if (outra < 0) return;
    if (outra >= widget.paginas.total) return _sair(fim: true);
    unawaited(_abrir(outra, doFim: passo < 0));
  }

  void _mostrarTudo() {
    final p = _atual;
    if (p == null) return;
    setState(() {
      _ajuda = false;
      _tudo = !_tudo;
    });
    _irPara(_tudo ? _inteira : p.quadros[_quadro]);
  }

  void _sair({bool fim = false}) =>
      Navigator.of(context).pop((pagina: _pagina, fim: fim));

  void _toque(TapUpDetails d) {
    final x = d.localPosition.dx / context.size!.width;
    if (x > .3 && x < .7) return _mostrarTudo();
    _andar((x >= .7) != widget.rtl ? 1 : -1);
  }

  void _roda(PointerSignalEvent e) {
    if (e is! PointerScrollEvent || e.scrollDelta.dy == 0) return;
    // Um giro, um quadro: o trackpad manda dezenas de eventos.
    if (e.timeStamp - _ultimaRoda < const Duration(milliseconds: 260)) return;
    _ultimaRoda = e.timeStamp;
    _andar(e.scrollDelta.dy > 0 ? 1 : -1);
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final p = _atual;
    void frente() => _andar(1);
    void tras() => _andar(-1);
    final quantos = p?.quadros.length ?? 1;
    final onde = tr('Página {0} de {1}', [_pagina + 1, widget.paginas.total]);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) _sair();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowRight): widget.rtl
              ? tras
              : frente,
          const SingleActivator(LogicalKeyboardKey.arrowLeft): widget.rtl
              ? frente
              : tras,
          const SingleActivator(LogicalKeyboardKey.arrowDown): frente,
          const SingleActivator(LogicalKeyboardKey.arrowUp): tras,
          const SingleActivator(LogicalKeyboardKey.space): frente,
          const SingleActivator(LogicalKeyboardKey.space, shift: true): tras,
          const SingleActivator(LogicalKeyboardKey.enter): _mostrarTudo,
          const SingleActivator(LogicalKeyboardKey.keyQ): _sair,
          const SingleActivator(LogicalKeyboardKey.escape): _sair,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: Estilo.de(context).fundoDoLeitor,
            body: Stack(
              children: [
                Positioned.fill(
                  child: Listener(
                    onPointerSignal: _roda,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: _toque,
                      onHorizontalDragStart: (_) => _deslize = 0,
                      onHorizontalDragUpdate: (d) => _deslize += d.delta.dx,
                      onHorizontalDragEnd: (_) {
                        if (_deslize.abs() < 40) return;
                        _andar((_deslize < 0) != widget.rtl ? 1 : -1);
                      },
                      child: p == null
                          ? Center(
                              child: _falhou
                                  ? Text(
                                      tr('A página {0} está danificada.', [
                                        _pagina + 1,
                                      ]),
                                      style: letra(
                                        16,
                                        600,
                                      ).copyWith(color: cores.onSurface),
                                    )
                                  : const CircularProgressIndicator(),
                            )
                          : Semantics(
                              image: true,
                              label: tr('Quadro {0} de {1}', [
                                _quadro + 1,
                                quantos,
                              ]),
                              liveRegion: true,
                              child: ComTom(
                                tom: widget.tom,
                                child: CustomPaint(
                                  size: Size.infinite,
                                  painter: _Foco(
                                    p.imagem,
                                    () => _agora,
                                    _curva,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Material(
                            color: cores.surface.withValues(alpha: .82),
                            shape: const CircleBorder(),
                            child: BotaoDeIcone(
                              Desenho.fechar,
                              dica: tr('Voltar à página'),
                              aoTocar: _sair,
                            ),
                          ),
                          Flexible(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: cores.surface.withValues(alpha: .82),
                                borderRadius: BorderRadius.circular(
                                  Raio.pilula,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                child: Text(
                                  quantos > 1
                                      ? '$onde, ${tr('quadro {0} de {1}', [_quadro + 1, quantos])}'
                                      : onde,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: letra(
                                    13,
                                    600,
                                  ).copyWith(color: cores.onSurface),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_ajuda)
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 28,
                    child: IgnorePointer(
                      child: SafeArea(
                        child: Center(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: cores.surface.withValues(alpha: .9),
                              borderRadius: BorderRadius.circular(Raio.folha),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              child: Text(
                                tr(
                                  'Toque nos lados para mudar de quadro e no meio para ver a página.',
                                ),
                                textAlign: TextAlign.center,
                                style: letra(
                                  14,
                                  550,
                                ).copyWith(color: cores.onSurface),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A página ampliada no quadro, com o resto escurecido.
class _Foco extends CustomPainter {
  _Foco(this.imagem, this.foco, Animation<double> anima)
    : super(repaint: anima);

  final ui.Image imagem;
  final Rect Function() foco;

  @override
  void paint(Canvas canvas, Size tela) {
    final f = foco();
    final w = imagem.width.toDouble(), h = imagem.height.toDouble();
    final quadro = Rect.fromLTRB(
      f.left * w,
      f.top * h,
      f.right * w,
      f.bottom * h,
    );
    // Quanto mais perto da página inteira, menos margem.
    final folga = 1 - .05 * (1 - f.width * f.height);
    final escala =
        math.min(tela.width / quadro.width, tela.height / quadro.height) *
        folga;
    final pagina = Rect.fromLTWH(
      tela.width / 2 - quadro.center.dx * escala,
      tela.height / 2 - quadro.center.dy * escala,
      w * escala,
      h * escala,
    );
    canvas
      ..save()
      ..clipRect(Offset.zero & tela)
      ..drawImageRect(
        imagem,
        Rect.fromLTWH(0, 0, w, h),
        pagina,
        Paint()..filterQuality = FilterQuality.medium,
      );
    final sombra = .78 * (1 - f.width * f.height).clamp(0.0, 1.0);
    if (sombra > .01) {
      final na = Rect.fromCenter(
        center: tela.center(Offset.zero),
        width: quadro.width * escala,
        height: quadro.height * escala,
      );
      canvas.drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & tela)
          ..addRect(na),
        Paint()..color = const Color(0xFF000000).withValues(alpha: sombra),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Foco antes) => antes.imagem != imagem;
}
