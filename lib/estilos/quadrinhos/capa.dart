part of 'quadrinhos.dart';

/// A capa inteira, na proporção do arquivo, com nanquim e sombra seca. É
/// decodificada no tamanho em que aparece. Com o mouse ela se levanta e
/// inclina; ao ser marcada como lida, leva o carimbo.
class _CapaGibi extends StatefulWidget {
  const _CapaGibi(
    this.c,
    this.obra, {
    this.aoTocar,
    this.aoSegurar,
    this.giro = 0,
    this.lida = false,
    this.alinha = Alignment.bottomCenter,
  });

  final Controle c;
  final Obra obra;

  /// Sem isto a capa abre a edição, pela lombada.
  final VoidCallback? aoTocar;
  final VoidCallback? aoSegurar;
  final double giro;
  final bool lida;
  final Alignment alinha;

  @override
  State<_CapaGibi> createState() => _CapaGibiState();
}

class _CapaGibiState extends State<_CapaGibi>
    with SingleTickerProviderStateMixin {
  final _chave = GlobalKey();
  Offset? _mouse;
  bool _foco = false;

  late final _carimbo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didUpdateWidget(_CapaGibi antes) {
    super.didUpdateWidget(antes);
    if (antes.obra.path == widget.obra.path &&
        widget.lida &&
        !antes.lida &&
        !_parado(context)) {
      _carimbo.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _carimbo.dispose();
    super.dispose();
  }

  void _abrir() {
    if (widget.aoTocar case final f?) return f();
    final caixa = _chave.currentContext?.findRenderObject() as RenderBox?;
    final de = caixa == null || !caixa.hasSize
        ? null
        : caixa.localToGlobal(Offset.zero) & caixa.size;
    unawaited(_abrirEdicao(context, widget.c, widget.obra, de));
  }

  void _ficha() {
    if (widget.aoSegurar case final f?) return f();
    unawaited(_abrirFichaGibi(context, widget.c, widget.obra));
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final parado = _parado(context);
    final densidade = _densidade(context);
    return Semantics(
      button: true,
      image: true,
      label:
          '${widget.obra.nome.titulo}'
          '${widget.lida ? tr(', lida') : ''}',
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (v) => setState(() => _foco = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _abrir();
              return null;
            },
          ),
        },
        child: GestureDetector(
          onTap: _abrir,
          onLongPress: _ficha,
          onSecondaryTap: _ficha,
          child: LayoutBuilder(
            builder: (context, limites) {
              final largura = limites.maxWidth.isFinite
                  ? limites.maxWidth
                  : limites.maxHeight * 2 / 3;
              // Só o necessário: a decodificação segue a tela.
              final pixels = (largura * densidade).ceil().clamp(64, 1200);
              final grande = pixels > 520;
              return Align(
                alignment: widget.alinha,
                child: MouseRegion(
                  onHover: parado
                      ? null
                      : (e) => setState(() => _mouse = e.localPosition),
                  onExit: (_) => setState(() => _mouse = null),
                  child: _inclina(
                    largura,
                    RepaintBoundary(
                      child: Stack(
                        key: _chave,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              boxShadow: [
                                BoxShadow(
                                  color: cores.outline,
                                  offset: _mouse == null
                                      ? const Offset(4, 5)
                                      : const Offset(10, 14),
                                ),
                              ],
                            ),
                            child: DecoratedBox(
                              position: DecorationPosition.foreground,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: _foco ? cores.tertiary : Gibi.tinta,
                                  width: _foco ? 5 : 2.5,
                                ),
                              ),
                              child: _arte(context, pixels, grande),
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(child: _marca()),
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
      ),
    );
  }

  Widget _inclina(double largura, Widget capa) {
    final m = _mouse;
    final dx = m == null ? 0.0 : (m.dx / largura - .5).clamp(-.5, .5);
    final dy = m == null ? 0.0 : (m.dy / (largura * 1.5) - .5).clamp(-.5, .5);
    return TweenAnimationBuilder<Offset>(
      tween: Tween(end: Offset(dx.toDouble(), dy.toDouble())),
      duration: const Duration(milliseconds: 160),
      child: capa,
      builder: (context, v, child) {
        final alto = m == null ? 0.0 : 1.0;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 1 / 900)
            ..translateByDouble(0, -8 * alto, 0, 1)
            ..rotateY(v.dx * .26)
            ..rotateX(-v.dy * .18)
            ..rotateZ(widget.giro * (1 - alto)),
          child: child,
        );
      },
    );
  }

  Widget _arte(BuildContext context, int pixels, bool grande) => FutureBuilder(
    key: ValueKey((widget.obra.path, grande)),
    future: widget.c.acervo.capa(widget.obra, grande: grande),
    initialData: widget.c.acervo.capaJa(widget.obra, grande: grande),
    builder: (context, feito) {
      final arquivo =
          feito.data?.arquivo ?? widget.c.acervo.capaJa(widget.obra)?.arquivo;
      if (arquivo == null) return _semArte(context, feito.data != null);
      return Image.file(
        arquivo,
        cacheWidth: pixels,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        frameBuilder: (context, child, quadro, sincrono) =>
            quadro == null && !sincrono ? _semArte(context, false) : child,
      );
    },
  );

  /// Página em branco com o número, enquanto (ou se) não há capa.
  Widget _semArte(BuildContext context, bool falhou) {
    final obra = widget.obra;
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: ColoredBox(
        color: Gibi.creme,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: FittedBox(
              child: Column(
                children: [
                  Text(
                    obra.nome.numero != null
                        ? '${obra.nome.numero}'
                        : obra.nome.serie.characters.take(1).toString(),
                    style: _titulo(30, cor: Gibi.tinta),
                  ),
                  if (falhou)
                    Text(
                      tr('Não abre'),
                      style: _fala(9, cor: Gibi.vermelhoFundo),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// O carimbo cai, bate e some; a capa volta a ficar limpa.
  Widget _marca() => AnimatedBuilder(
    animation: _carimbo,
    builder: (context, _) {
      final t = _carimbo.value;
      if (t == 0 || t == 1) return const SizedBox();
      final queda = Curves.easeIn.transform((t / .14).clamp(0.0, 1.0));
      final some = ((t - .75) / .25).clamp(0.0, 1.0);
      return Center(
        child: Opacity(
          opacity: 1 - some,
          child: Transform.scale(
            scale: 3 - 2 * queda,
            child: FittedBox(child: _Carimbo(tr('LIDA'))),
          ),
        ),
      );
    },
  );
}

/// O carimbo de borracha.
class _Carimbo extends StatelessWidget {
  const _Carimbo(this.texto, {this.tamanho = 34});

  final String texto;
  final double tamanho;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Transform.rotate(
      angle: -.22,
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Gibi.creme,
          border: Border.all(color: Gibi.vermelhoFundo, width: 4),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 2, 14, 4),
          decoration: BoxDecoration(
            border: Border.all(color: Gibi.vermelhoFundo, width: 1.5),
          ),
          child: Text(texto, style: _titulo(tamanho, cor: Gibi.vermelhoFundo)),
        ),
      ),
    ),
  );
}

/// Número, situação e o botão da ficha, sempre abaixo da capa.
class _Rotulo extends StatelessWidget {
  const _Rotulo(this.c, this.obra, {this.cor});

  final Controle c;
  final Obra obra;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    final texto = cor ?? Theme.of(context).colorScheme.onSurface;
    final andando = c.acervo.emAndamento(obra);
    final lida = c.lida(obra);
    Widget selo(String s, Color fundo, Color tinta) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: fundo,
        border: Border.all(color: Gibi.tinta, width: 1.5),
      ),
      child: Text(s, style: _fala(11, cor: tinta)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: SizedBox(
        height: 24,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                obra.nome.numero != null ? '${obra.nome.numero}' : tr('Única'),
                style: _titulo(15, cor: texto),
              ),
              if (andando || lida) ...[
                const SizedBox(width: 5),
                andando
                    ? selo(tr('parou aqui'), Gibi.vermelhoFundo, Gibi.creme)
                    : selo(tr('lida'), Gibi.creme, Gibi.tinta),
              ],
              Tooltip(
                message: tr('Ficha'),
                child: _Toque(
                  rotulo: tr('Ficha de {0}', [obra.nome.titulo]),
                  aoTocar: () => unawaited(_abrirFichaGibi(context, c, obra)),
                  child: SizedBox(
                    width: 30,
                    height: 24,
                    child: Center(
                      child: IconeNovo(Glifo.mais, cor: texto, tamanho: 18),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
