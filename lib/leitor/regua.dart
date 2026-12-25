import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../biblioteca/icones.dart';
import '../tema.dart';
import 'miniaturas.dart';
import 'moldura.dart';
import '../estilos/textos.dart';

/// Rodapé: a régua é uma tira de miniaturas numeradas, que corre sob o centro.
/// A página do centro é a maior; não há prévia solta sobre a leitura.
class Rodape extends StatefulWidget {
  const Rodape({
    super.key,
    required this.total,
    required this.atual,
    required this.par,
    required this.marcadas,
    required this.miniaturas,
    required this.encaixar,
    required this.aoIr,
    required this.aoRodar,
    required this.aoIrPara,
    required this.aoProximoMarcador,
    this.rtl = false,
    this.vertical = false,
  });

  /// Coluna estreita na faixa preta, do alto para baixo.
  final bool vertical;

  /// No mangá a página 1 fica à direita. Só a posição espelha, para os
  /// números não saírem ao contrário.
  final bool rtl;
  final int total;
  final int atual;

  /// Duas páginas na tela: as duas ficam em destaque.
  final bool par;
  final Set<int> marcadas;
  final Miniaturas miniaturas;
  final int Function(int) encaixar;
  final void Function(int) aoIr;
  final void Function(int sentido) aoRodar;
  final VoidCallback aoIrPara;
  final VoidCallback aoProximoMarcador;

  /// Altura ocupada no pé da janela, para o mouse não perder as barras.
  static double faixa(BuildContext context) {
    final m = _Medidas.de(context);
    return m.altura + m.margem;
  }

  @override
  State<Rodape> createState() => _RodapeState();
}

/// Tamanhos da tira: maiores só quando há largura e altura sobrando.
class _Medidas {
  const _Medidas(this.largura, this.margem, this.linha);

  factory _Medidas.de(BuildContext context, {bool vertical = false}) {
    final tela = MediaQuery.sizeOf(context);
    final grande = tela.width >= 600 && tela.height >= 600;
    return _Medidas(
      vertical ? (grande ? 44 : 36) : (grande ? 34 : 28),
      telefone(context) ? 8 : 12,
      math.min(MediaQuery.textScalerOf(context).scale(13), 17) + 5,
    );
  }

  final double largura; // miniatura comum
  final double margem;
  final double linha; // altura da linha dos números

  static const ampliacao = 1.2;
  static const vao = 8.0;

  double get passo => largura + vao;

  /// Quanto as vizinhas se afastam para a do centro crescer.
  double get folga => largura * (ampliacao - 1) / 2;
  double get altura => largura * 1.5 * ampliacao + linha + 18;

  /// Em coluna: distância entre páginas e o quanto a do centro pede a mais.
  double get passoEmPe => largura * 1.5 + linha + 10;
  double get folgaEmPe => largura * 1.5 * (ampliacao - 1) / 2;
}

class _RodapeState extends State<Rodape> with SingleTickerProviderStateMixin {
  /// Posição da fita, em páginas.
  late final _fita = AnimationController.unbounded(
    vsync: this,
    value: widget.atual.toDouble(),
  )..addListener(_andou);
  bool _emUso = false; // dedo na fita ou ainda desacelerando
  int _sob = 0; // página no centro
  double _passo = 44;

  @override
  void initState() {
    super.initState();
    _sob = widget.atual;
  }

  @override
  void didUpdateWidget(Rodape antigo) {
    super.didUpdateWidget(antigo);
    if (!_emUso && antigo.atual != widget.atual) {
      _levar(widget.atual, const Duration(milliseconds: 180));
    }
  }

  @override
  void dispose() {
    _fita.dispose();
    super.dispose();
  }

  /// Sinal do eixo horizontal.
  double get _s => widget.rtl && !widget.vertical ? -1 : 1;

  double _eixo(Offset o) => widget.vertical ? o.dy : o.dx;

  bool get _parado => MediaQuery.disableAnimationsOf(context);

  int get _ultima => widget.total - 1;

  TickerFuture _levar(int pagina, Duration duracao) => _fita.animateTo(
    pagina.toDouble(),
    duration: _parado ? Duration.zero : duracao,
    curve: Curves.easeOutCubic,
  );

  void _andou() {
    final sob = _fita.value.round().clamp(0, _ultima);
    if (sob == _sob) return;
    setState(() => _sob = sob);
    if (_emUso &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      unawaited(HapticFeedback.selectionClick());
    }
  }

  void _pegar(DragStartDetails _) {
    _fita.stop();
    setState(() => _emUso = true);
  }

  void _arrastar(DragUpdateDetails d) {
    _fita.value = (_fita.value - _s * _eixo(d.delta) / _passo).clamp(
      0.0,
      _ultima.toDouble(),
    );
  }

  void _soltar(DragEndDetails d) {
    final velocidade = -_s * _eixo(d.velocity.pixelsPerSecond) / _passo;
    final fim = _parado
        ? _fita.value
        : FrictionSimulation(.05, _fita.value, velocidade).finalX;
    _chegar(
      fim.round().clamp(0, _ultima),
      Duration(milliseconds: velocidade.abs() < 4 ? 180 : 520),
    );
  }

  void _largar() {
    if (_emUso) _chegar(_sob, const Duration(milliseconds: 180));
  }

  /// Leva a fita até a página e só então troca: nada é decodificado no caminho.
  Future<void> _chegar(int pagina, Duration duracao) async {
    final destino = widget.encaixar(pagina);
    setState(() => _emUso = true);
    try {
      await _levar(destino, duracao).orCancel;
    } on TickerCanceled {
      return; // Outro gesto assumiu.
    }
    if (!mounted) return;
    setState(() => _emUso = false);
    widget.aoIr(destino);
  }

  void _tocar(TapUpDetails d, double largura, _Medidas m) {
    final dx = _s * (_eixo(d.localPosition) - largura / 2);
    // A do centro é maior: o primeiro passo mede mais que os outros.
    final passo = widget.vertical ? m.passoEmPe : m.passo;
    final primeiro = passo + (widget.vertical ? m.folgaEmPe : m.folga);
    final paginas = dx.abs() <= primeiro
        ? dx / primeiro
        : dx.sign * (1 + (dx.abs() - primeiro) / passo);
    _chegar(
      (_fita.value + paginas).round().clamp(0, _ultima),
      const Duration(milliseconds: 240),
    );
  }

  void _roda(PointerSignalEvent e) {
    if (e is! PointerScrollEvent || e.scrollDelta.dy == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(
      e,
      (_) => widget.aoRodar(e.scrollDelta.dy > 0 ? 1 : -1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = _Medidas.de(context, vertical: widget.vertical);
    _passo = widget.vertical ? m.passoEmPe : m.passo;
    // Na lateral o fundo já é preto: nada de superfície nem botões.
    if (widget.vertical) return SafeArea(child: _regua(m));
    final fino = telefone(context);
    final marcas = widget.marcadas.isNotEmpty;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(m.margem, 0, m.margem, m.margem),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: larguraDaMoldura),
            child: Row(
              children: [
                Redondo(
                  Desenho.grade,
                  dica: tr('Ir para a página'),
                  aoTocar: widget.aoIrPara,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Superficie(
                    raio: 24,
                    child: SizedBox(height: m.altura - 2, child: _regua(m)),
                  ),
                ),
                if (marcas || !fino) const SizedBox(width: 8),
                if (marcas)
                  Redondo(
                    Desenho.proximoMarcador,
                    dica: tr('Próximo marcador'),
                    aoTocar: widget.aoProximoMarcador,
                  )
                // No computador o lugar fica guardado, para a tira centrar.
                else if (!fino)
                  const SizedBox(width: 50),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _regua(_Medidas m) {
    return LayoutBuilder(
      builder: (context, limites) => Semantics(
        label: tr('Régua de páginas'),
        value: tr('Página {0}', [_sob + 1]),
        increasedValue: tr('Página {0}', [math.min(_sob + 2, widget.total)]),
        decreasedValue: tr('Página {0}', [math.max(_sob, 1)]),
        onIncrease: () => widget.aoRodar(1),
        onDecrease: () => widget.aoRodar(-1),
        excludeSemantics: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Listener(
            onPointerSignal: _roda,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onHorizontalDragStart: widget.vertical ? null : _pegar,
              onHorizontalDragUpdate: widget.vertical ? null : _arrastar,
              onHorizontalDragEnd: widget.vertical ? null : _soltar,
              onHorizontalDragCancel: widget.vertical ? null : _largar,
              onVerticalDragStart: widget.vertical ? _pegar : null,
              onVerticalDragUpdate: widget.vertical ? _arrastar : null,
              onVerticalDragEnd: widget.vertical ? _soltar : null,
              onVerticalDragCancel: widget.vertical ? _largar : null,
              onTapUp: (d) => _tocar(
                d,
                widget.vertical ? limites.maxHeight : limites.maxWidth,
                m,
              ),
              // As pontas somem, para mostrar que a tira continua.
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) {
                  final comprimento = widget.vertical ? r.height : r.width;
                  final f = (36 / comprimento).clamp(0.0, .5);
                  return LinearGradient(
                    begin: widget.vertical
                        ? Alignment.topCenter
                        : Alignment.centerLeft,
                    end: widget.vertical
                        ? Alignment.bottomCenter
                        : Alignment.centerRight,
                    colors: const [
                      Colors.transparent,
                      Colors.black,
                      Colors.black,
                      Colors.transparent,
                    ],
                    stops: [0, f, 1 - f, 1],
                  ).createShader(r);
                },
                child: AnimatedBuilder(
                  animation: _fita,
                  builder: (context, _) => widget.vertical
                      ? _coluna(context, limites.biggest, m)
                      : _tira(context, limites.maxWidth, m),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Só o que cabe é montado.
  Widget _tira(BuildContext context, double largura, _Medidas m) {
    final cores = Theme.of(context).colorScheme;
    final par = widget.par && !_emUso;
    final posicao = _fita.value + (par ? .5 : 0);
    final centro = largura / 2;
    final alcance = (centro / m.passo).ceil() + 1;
    final visiveis = [
      for (
        var i = math.max(0, posicao.floor() - alcance);
        i <= math.min(_ultima, posicao.ceil() + alcance);
        i++
      )
        i,
    ];
    // A do centro por último: é pintada por cima e decodificada primeiro.
    visiveis.sort((a, b) => (b - posicao).abs().compareTo((a - posicao).abs()));
    final base = m.linha + 14;
    return Stack(
      children: [
        for (final i in visiveis)
          ...() {
            final d = i - posicao;
            final daqui = par ? d.abs() < 1 : i == _sob;
            final perto = par ? 0.0 : math.max(0.0, 1 - d.abs());
            final w = m.largura * (1 + (_Medidas.ampliacao - 1) * perto);
            final x =
                centro +
                _s * (d * m.passo + (par ? 0 : m.folga * d.clamp(-1.0, 1.0)));
            return [
              Positioned(
                key: ValueKey(i),
                left: x - w / 2,
                bottom: base,
                width: w,
                height: w * 1.5,
                child: Miniatura(
                  widget.miniaturas,
                  i,
                  contorno: daqui ? cores.primary : null,
                  marcada: widget.marcadas.contains(i),
                ),
              ),
              Positioned(
                key: ValueKey('n$i'),
                left: x - m.passo / 2,
                width: m.passo,
                bottom: 5,
                height: m.linha,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: daqui ? cores.primary : null,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      child: Text(
                        '${i + 1}',
                        maxLines: 1,
                        textScaler: MediaQuery.textScalerOf(context)
                            .clamp(maxScaleFactor: 1.3),
                        style: numeral(13).copyWith(
                          color: daqui
                              ? cores.onPrimary
                              : cores.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ];
          }(),
      ],
    );
  }

  /// A mesma fita, em pé.
  Widget _coluna(BuildContext context, Size area, _Medidas m) {
    final cores = Theme.of(context).colorScheme;
    final par = widget.par && !_emUso;
    final posicao = _fita.value + (par ? .5 : 0);
    final centro = area.height / 2;
    final alcance = (centro / m.passoEmPe).ceil() + 1;
    final visiveis = [
      for (
        var i = math.max(0, posicao.floor() - alcance);
        i <= math.min(_ultima, posicao.ceil() + alcance);
        i++
      )
        i,
    ];
    visiveis.sort((a, b) => (b - posicao).abs().compareTo((a - posicao).abs()));
    return Stack(
      children: [
        for (final i in visiveis)
          ...() {
            final d = i - posicao;
            final daqui = par ? d.abs() < 1 : i == _sob;
            final perto = par ? 0.0 : math.max(0.0, 1 - d.abs());
            final w = m.largura * (1 + (_Medidas.ampliacao - 1) * perto);
            final y =
                centro +
                d * m.passoEmPe +
                (par ? 0 : m.folgaEmPe * d.clamp(-1.0, 1.0));
            final alto = w * 1.5 + m.linha + 4;
            return [
              Positioned(
                key: ValueKey(i),
                left: (area.width - w) / 2,
                top: y - alto / 2,
                width: w,
                height: w * 1.5,
                child: Opacity(
                  opacity: daqui ? 1 : .6,
                  child: Miniatura(
                    widget.miniaturas,
                    i,
                    contorno: daqui ? cores.primary : null,
                    marcada: widget.marcadas.contains(i),
                  ),
                ),
              ),
              Positioned(
                key: ValueKey('n$i'),
                left: 0,
                right: 0,
                top: y - alto / 2 + w * 1.5 + 4,
                height: m.linha,
                child: Center(
                  child: Text(
                    '${i + 1}',
                    maxLines: 1,
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.3),
                    style: numeral(13).copyWith(
                      color: daqui ? cores.onSurface : cores.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ];
          }(),
      ],
    );
  }
}
