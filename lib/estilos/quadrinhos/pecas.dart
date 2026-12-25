part of 'quadrinhos.dart';

// Peças: quadro, botão, balão, legenda, etiqueta, chave de opções e título.

double _densidade(BuildContext context) =>
    MediaQuery.devicePixelRatioOf(context);

/// Menos movimento: pedido do sistema ou do tema, vale o mais contido.
bool _parado(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) || _prefs.reduzido;

Color _traco(BuildContext context) => Theme.of(context).colorScheme.outline;

/// Um quadro da página. Pintado uma vez e guardado (RepaintBoundary).
class _Quadro extends StatelessWidget {
  const _Quadro({
    required this.child,
    this.cor,
    this.cantos = const _Cantos(),
    this.padding = const EdgeInsets.all(14),
    this.foco,
    this.recorta = true,
  });

  final Widget child;
  final Color? cor;
  final _Cantos cantos;
  final EdgeInsetsGeometry padding;
  final Alignment? foco;
  final bool recorta;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final fundo = cor ?? cores.surfaceContainer;
    final miolo = Padding(padding: padding, child: child);
    return RepaintBoundary(
      child: CustomPaint(
        isComplex: true,
        painter: _PintaQuadro(
          cor: fundo,
          tinta: cores.outline,
          cantos: cantos,
          sombra: 5,
          densidade: _densidade(context),
          foco: foco,
          pontos: _prefs.reticula ? _pontosDe(fundo) : null,
        ),
        child: recorta
            ? ClipPath(clipper: _RecorteDeQuadro(cantos, 3), child: miolo)
            : miolo,
      ),
    );
  }

  static Color _pontosDe(Color fundo) => fundo.computeLuminance() > .5
      ? const Color(0x1219141C)
      : const Color(0x2A000000);
}

/// Alvo de toque com o jeito do tema: afunda ao apertar, cresce ao passar o
/// mouse e mostra o foco do teclado.
class _Toque extends StatefulWidget {
  const _Toque({
    required this.child,
    required this.aoTocar,
    this.rotulo,
    this.aoSegurar,
    this.marcado,
    this.cresce = 1.03,
    this.aro = true,
    this.builder,
  });

  final Widget child;
  final VoidCallback aoTocar;

  /// Toque longo ou botão direito.
  final VoidCallback? aoSegurar;
  final String? rotulo;
  final bool? marcado;
  final double cresce;
  final bool aro;
  final Widget Function(BuildContext, bool foco, Widget child)? builder;

  @override
  State<_Toque> createState() => _ToqueState();
}

class _ToqueState extends State<_Toque> {
  bool _sobre = false, _baixo = false, _foco = false;

  @override
  Widget build(BuildContext context) {
    final parado = _parado(context);
    final escala = parado
        ? 1.0
        : _baixo
        ? .95
        : _sobre
        ? widget.cresce
        : 1.0;
    var filho = widget.builder?.call(context, _foco, widget.child);
    filho ??= widget.aro
        ? DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: _foco
                  ? Border.all(
                      color: Theme.of(context).colorScheme.primary,
                      width: 3,
                    )
                  : null,
            ),
            child: widget.child,
          )
        : widget.child;
    return Semantics(
      button: true,
      selected: widget.marcado,
      label: widget.rotulo,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) => setState(() => _sobre = v),
        onShowFocusHighlight: (v) => setState(() => _foco = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.aoTocar();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.aoTocar,
          onLongPress: widget.aoSegurar,
          onSecondaryTap: widget.aoSegurar,
          onTapDown: (_) => setState(() => _baixo = true),
          onTapUp: (_) => setState(() => _baixo = false),
          onTapCancel: () => setState(() => _baixo = false),
          child: AnimatedScale(
            scale: escala,
            duration: Duration(milliseconds: _baixo ? 90 : 260),
            curve: _baixo ? Curves.easeOut : _treme,
            child: filho,
          ),
        ),
      ),
    );
  }
}

/// Botão em forma de balão de fala.
class _Balao extends StatelessWidget {
  const _Balao(
    this.texto,
    this.aoTocar, {
    this.cor,
    this.rabicho = _Rabicho.baixoEsquerda,
    this.tamanho = 17,
    this.glifo,
  });

  final String texto;
  final VoidCallback aoTocar;
  final Color? cor;
  final _Rabicho rabicho;
  final double tamanho;
  final Glifo? glifo;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final fundo = cor ?? cores.tertiary;
    final letraCor = textoSobre(fundo);
    return _Toque(
      aoTocar: aoTocar,
      cresce: 1.05,
      builder: (context, foco, _) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 2, 6, 12),
        child: CustomPaint(
          painter: _PintaBalao(
            cor: fundo,
            tinta: cores.outline,
            rabicho: rabicho,
            foco: foco,
            aro: cores.onSurface,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 46),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tamanho + 7,
                vertical: 10,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (glifo != null) ...[
                    IconeNovo(glifo!, cor: letraCor, tamanho: tamanho + 2),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      texto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _fala(tamanho, cor: letraCor),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      child: const SizedBox(),
    );
  }
}

/// Caixa de legenda do narrador: retângulo levemente torto com sombra seca.
class _Legenda extends StatelessWidget {
  const _Legenda(
    this.texto, {
    this.cor,
    this.tamanho = 14,
    this.giro = -.018,
    this.linhas = 2,
    this.glifo,
  });

  final String texto;
  final Color? cor;
  final double tamanho, giro;
  final int linhas;
  final Glifo? glifo;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final fundo = cor ?? cores.tertiary;
    final letraCor = textoSobre(fundo);
    return Transform.rotate(
      angle: giro,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        decoration: BoxDecoration(
          color: fundo,
          border: Border.all(color: cores.outline, width: 2.5),
          boxShadow: [
            BoxShadow(color: cores.outline, offset: const Offset(3, 4)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (glifo != null) ...[
              IconeNovo(glifo!, cor: letraCor, tamanho: tamanho + 4),
              const SizedBox(width: 7),
            ],
            Flexible(
              child: Text(
                texto,
                maxLines: linhas,
                overflow: TextOverflow.ellipsis,
                style: _fala(tamanho, cor: letraCor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Legenda que se toca: bibliotecas, filtros e escolhas.
class _Etiqueta extends StatelessWidget {
  const _Etiqueta(
    this.texto,
    this.aoTocar, {
    this.ativa = false,
    this.glifo,
    this.aoSegurar,
    this.indice = 0,
  });

  final String texto;
  final VoidCallback aoTocar;
  final VoidCallback? aoSegurar;
  final bool ativa;
  final Glifo? glifo;
  final int indice;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return _Toque(
      aoTocar: aoTocar,
      aoSegurar: aoSegurar,
      marcado: ativa,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Center(
          widthFactor: 1,
          child: _Legenda(
            texto,
            glifo: glifo,
            linhas: 1,
            tamanho: 15,
            cor: ativa ? cores.tertiary : cores.surfaceContainer,
            giro: ativa ? -.035 : (indice.isEven ? .012 : -.012),
          ),
        ),
      ),
    );
  }
}

/// Botão quadrado de nanquim, para voltar, opções e pastas.
class _Selo extends StatelessWidget {
  const _Selo(this.glifo, this.dica, this.aoTocar, {this.lado = 44});

  final Glifo? glifo;
  final String dica;
  final VoidCallback aoTocar;
  final double lado;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Tooltip(
      message: dica,
      child: _Toque(
        rotulo: dica,
        aoTocar: aoTocar,
        child: Container(
          width: lado,
          height: lado,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cores.surfaceContainer,
            border: Border.all(color: cores.outline, width: 2.5),
            boxShadow: [
              BoxShadow(color: cores.outline, offset: const Offset(3, 4)),
            ],
          ),
          child: glifo == null
              ? CustomPaint(
                  size: const Size(22, 18),
                  painter: _PintaSeta(cores.onSurface),
                )
              : IconeNovo(glifo!, cor: cores.onSurface, tamanho: lado * .5),
        ),
      ),
    );
  }
}

class _PintaSeta extends CustomPainter {
  const _PintaSeta(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size s) => canvas.drawPath(
    Path()
      ..moveTo(0, s.height / 2)
      ..lineTo(s.width * .48, 0)
      ..lineTo(s.width * .46, s.height * .3)
      ..lineTo(s.width, s.height * .22)
      ..lineTo(s.width, s.height * .78)
      ..lineTo(s.width * .46, s.height * .7)
      ..lineTo(s.width * .48, s.height)
      ..close(),
    Paint()..color = cor,
  );

  @override
  bool shouldRepaint(_PintaSeta a) => a.cor != cor;
}

/// Título de página, com relevo na segunda cor.
class _Cabecalho extends StatelessWidget {
  const _Cabecalho(this.titulo, {this.legenda, this.tamanho = 46});

  final String titulo;
  final String? legenda;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 18,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          header: true,
          child: Text(
            titulo,
            style: _titulo(
              tamanho,
              cor: cores.onSurface,
            ).copyWith(shadows: _relevo(cores.tertiary, tamanho * .08)),
          ),
        ),
        if (legenda != null) _Legenda(legenda!),
      ],
    );
  }
}

/// Uma marca por edição: cheia lida, vermelha onde parou.
class _Trilha extends StatelessWidget {
  const _Trilha(this.c, this.edicoes);

  final Controle c;
  final List<Obra> edicoes;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final lidas = edicoes.where(c.lida).length;
    return Semantics(
      label: tr('{0} de {1} lidas', [lidas, edicoes.length]),
      child: CustomPaint(
        size: Size(math.min(edicoes.length, 16) * 15.0, 9),
        painter: _PintaTrilha([
          for (final o in edicoes.take(16))
            c.acervo.emAndamento(o)
                ? Gibi.vermelho
                : c.lida(o)
                ? Gibi.tinta
                : Gibi.creme,
        ], cores.outline),
      ),
    );
  }
}

class _PintaTrilha extends CustomPainter {
  const _PintaTrilha(this.tons, this.tinta);

  final List<Color> tons;
  final Color tinta;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < tons.length; i++) {
      final x = i * 15.0;
      final p = Path()
        ..moveTo(x + 3, 0)
        ..lineTo(x + 14, 0)
        ..lineTo(x + 11, size.height)
        ..lineTo(x, size.height)
        ..close();
      canvas
        ..drawPath(p, Paint()..color = tons[i])
        ..drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = tons[i] == Gibi.tinta ? Gibi.creme : tinta,
        );
    }
  }

  @override
  bool shouldRepaint(_PintaTrilha a) =>
      !listEquals(a.tons, tons) || a.tinta != tinta;
}

/// Rolagem horizontal que o mouse arrasta e a roda gira, montando só o que
/// está à vista. No mangá corre da direita para a esquerda.
class _Tira extends StatefulWidget {
  const _Tira({
    required this.quantas,
    required this.item,
    required this.largura,
    this.inversa = false,
    this.inicial = 0,
  });

  final int quantas;
  final IndexedWidgetBuilder item;
  final double largura;
  final bool inversa;

  /// A primeira a aparecer (onde a série parou).
  final int inicial;

  @override
  State<_Tira> createState() => _TiraState();
}

class _TiraState extends State<_Tira> {
  late final _rolagem = ScrollController(
    initialScrollOffset:
        math.max(0, widget.inicial - 1) * (widget.largura + 16),
  );
  double? _alvo;

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  void _roda(PointerSignalEvent e) {
    if (e is! PointerScrollEvent || !_rolagem.hasClients) return;
    var d = e.scrollDelta.dy != 0 ? e.scrollDelta.dy : e.scrollDelta.dx;
    final pos = _rolagem.position;
    final alvo = ((_alvo ?? pos.pixels) + d).clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );
    if (alvo == pos.pixels) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (_) {
      _alvo = alvo;
      if (_parado(context)) {
        _rolagem.jumpTo(alvo);
        _alvo = null;
        return;
      }
      _rolagem
          .animateTo(
            alvo,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
            if (_alvo == alvo) _alvo = null;
          });
    });
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(
      dragDevices: PointerDeviceKind.values.toSet(),
      scrollbars: false,
    ),
    child: ListView.builder(
      controller: _rolagem,
      scrollDirection: Axis.horizontal,
      reverse: widget.inversa,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      itemExtent: widget.largura + 16,
      itemCount: widget.quantas,
      itemBuilder: (context, i) => Listener(
        onPointerSignal: _roda,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: RepaintBoundary(child: widget.item(context, i)),
        ),
      ),
    ),
  );
}
