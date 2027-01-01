part of 'prancheta.dart';

double _margem(BuildContext context) =>
    telaLarga(MediaQuery.sizeOf(context)) ? 48 : 18;

double _capa(BuildContext context, Controle c) =>
    c.aparencia.valor('capa') *
    (telaLarga(MediaQuery.sizeOf(context)) ? 1.05 : .72);

/// O azul do lápis que some na gráfica.
Color _lapis(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light
    ? const Color(0xFF3A9ACB)
    : const Color(0xFF64BCE6);

/// A capa no lápis azul, com a cor descendo até onde a leitura foi. Passar o
/// mouse pinta inteira.
class _Arte extends StatelessWidget {
  const _Arte(this.c, this.obra, {required this.pintada, this.acesa = false});

  final Controle c;
  final Obra obra;

  /// De 0 (só lápis) a 1 (toda em cores).
  final double pintada;
  final bool acesa;

  @override
  Widget build(BuildContext context) {
    final cor = CapaCheia(key: ValueKey(obra.path), c.acervo, obra);
    if (!c.aparencia.ligado('lapis') || pintada >= 1) return cor;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: acesa ? 1 : pintada),
      duration: breve(context, 360),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => v >= 1
          ? cor
          : Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                ),
                CapaCheia(c.acervo, obra, lapis: _lapis(context)),
                if (v > 0) ClipRect(clipper: _AteAqui(v), child: cor),
              ],
            ),
    );
  }
}

class _AteAqui extends CustomClipper<Rect> {
  _AteAqui(this.quanto);

  final double quanto;

  @override
  Rect getClip(Size s) => Rect.fromLTWH(0, 0, s.width, s.height * quanto);

  @override
  bool shouldReclip(_AteAqui a) => a.quanto != quanto;
}

/// Uma folha presa com fita crepe.
class _Presa extends StatelessWidget {
  const _Presa({required this.child, this.fita = 46, this.giro = 0});

  final Widget child;
  final double fita;
  final double giro;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    alignment: Alignment.topCenter,
    children: [
      Positioned.fill(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Color(0x3D0B2A3C),
                offset: Offset(1, 4),
                blurRadius: 9,
                spreadRadius: -1,
              ),
            ],
          ),
          child: child,
        ),
      ),
      Positioned(
        top: -fita * .2,
        width: fita,
        height: fita * .42,
        child: Transform.rotate(
          angle: giro,
          child: const CustomPaint(painter: _FitaCrepe()),
        ),
      ),
    ],
  );
}

class _FitaCrepe extends CustomPainter {
  const _FitaCrepe();

  @override
  void paint(Canvas canvas, Size s) {
    // As pontas rasgadas, sempre iguais.
    const dentes = [0.0, .6, .15, .8, .3, 1.0, .1];
    final forma = Path()..moveTo(0, 0);
    final passo = s.height / (dentes.length - 1);
    for (var i = 0; i < dentes.length; i++) {
      forma.lineTo(dentes[i] * 2.5, i * passo);
    }
    for (var i = dentes.length - 1; i >= 0; i--) {
      forma.lineTo(s.width - dentes[dentes.length - 1 - i] * 2.5, i * passo);
    }
    forma.close();
    canvas
      ..drawPath(forma, Paint()..color = const Color(0xD9E9DDA6))
      ..drawRect(
        Rect.fromLTWH(3, s.height * .48, s.width - 6, 1),
        Paint()..color = const Color(0x1F6B5A1E),
      );
  }

  @override
  bool shouldRepaint(_FitaCrepe a) => false;
}

/// Marcas de corte nos quatro cantos, por fora da arte.
class _Corte extends CustomPainter {
  _Corte(this.cor, {this.folga = 5, this.braco = 9});

  final Color cor;
  final double folga;
  final double braco;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = cor
      ..strokeWidth = 1.2;
    for (final (x, y, dx, dy) in [
      (0.0, 0.0, -1.0, -1.0),
      (s.width, 0.0, 1.0, -1.0),
      (0.0, s.height, -1.0, 1.0),
      (s.width, s.height, 1.0, 1.0),
    ]) {
      canvas
        ..drawLine(
          Offset(x + dx * folga, y),
          Offset(x + dx * (folga + braco), y),
          p,
        )
        ..drawLine(
          Offset(x, y + dy * folga),
          Offset(x, y + dy * (folga + braco)),
          p,
        );
    }
  }

  @override
  bool shouldRepaint(_Corte a) => a.cor != cor;
}

/// O risco a lápis embaixo de um título, de quem marca à mão.
class _Risco extends CustomPainter {
  _Risco(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size s) => canvas.drawPath(
    Path()
      ..moveTo(1, s.height * .55)
      ..cubicTo(
        s.width * .3,
        s.height * .05,
        s.width * .55,
        s.height * .95,
        s.width - 2,
        s.height * .3,
      ),
    Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5,
  );

  @override
  bool shouldRepaint(_Risco a) => a.cor != cor;
}

Widget _titulo(BuildContext context, String nome, {double tamanho = 24}) {
  final cores = Theme.of(context).colorScheme;
  return Semantics(
    header: true,
    child: IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            nome,
            style: letra(
              tamanho,
              800,
              altura: 1.15,
            ).copyWith(color: cores.onSurface),
          ),
          SizedBox(
            height: 7,
            child: CustomPaint(painter: _Risco(cores.primary)),
          ),
        ],
      ),
    ),
  );
}

/// Opção escrita no papel; a escolhida fica com um círculo a lápis vermelho.
class _Opcao extends StatelessWidget {
  const _Opcao(
    this.nome, {
    required this.escolhida,
    required this.aoTocar,
    this.glifo,
  });

  final String nome;
  final bool escolhida;
  final VoidCallback aoTocar;
  final Glifo? glifo;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Tocavel(
      selecionado: escolhida,
      aoTocar: aoTocar,
      builder: (context, aceso) {
        final cor = escolhida || aceso
            ? cores.onSurface
            : cores.onSurfaceVariant;
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: escolhida ? 1 : 0),
            duration: breve(context, 320),
            curve: Curves.easeOutCubic,
            builder: (context, v, child) => CustomPaint(
              painter: v == 0 ? null : _Circulo(_vermelho(context), v),
              child: child,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (glifo != null) ...[
                    IconeNovo(glifo!, cor: cor, tamanho: 19),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      nome,
                      style: letra(
                        15,
                        escolhida ? 750 : 600,
                      ).copyWith(color: cor),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// O círculo de quem escolheu com o lápis: a volta passa do começo.
class _Circulo extends CustomPainter {
  _Circulo(this.cor, this.quanto);

  final Color cor;
  final double quanto;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTRB(3, 5, s.width - 3, s.height - 5);
    final forma = Path();
    const n = 60;
    for (var i = 0; i <= n * quanto; i++) {
      final t = i / n;
      final a = -2.5 + t * (2 * math.pi + .5);
      // A mão abre um pouco no fim da volta.
      final k = 1 + .07 * t;
      final ponto = Offset(
        r.center.dx + math.cos(a) * r.width / 2 * (.97 + .03 * t),
        r.center.dy + math.sin(a) * r.height / 2 * k,
      );
      i == 0
          ? forma.moveTo(ponto.dx, ponto.dy)
          : forma.lineTo(ponto.dx, ponto.dy);
    }
    canvas.drawPath(
      forma,
      Paint()
        ..color = cor
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_Circulo a) => a.cor != cor || a.quanto != quanto;
}

class _BotaoPrancheta extends StatelessWidget {
  const _BotaoPrancheta(
    this.nome, {
    required this.aoTocar,
    this.forte = false,
    this.glifo,
  });

  final String nome;
  final VoidCallback aoTocar;
  final bool forte;
  final Glifo? glifo;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final tinta = forte ? cores.onPrimary : cores.primary;
    return Tocavel(
      aoTocar: aoTocar,
      builder: (context, aceso) => Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
        decoration: BoxDecoration(
          color: forte
              ? Color.alphaBlend(
                  cores.onSurface.withValues(alpha: aceso ? .14 : 0),
                  cores.primary,
                )
              : aceso
              ? cores.surfaceContainer
              : cores.surface,
          border: Border.all(color: cores.primary, width: 1.5),
          // Canto de borracha gasta: cada um de um jeito.
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(9),
            topRight: Radius.circular(5),
            bottomRight: Radius.circular(11),
            bottomLeft: Radius.circular(6),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (glifo != null) ...[
              IconeNovo(glifo!, cor: tinta, tamanho: 20, ativo: forte),
              const SizedBox(width: 9),
            ],
            Flexible(
              child: Text(nome, style: letra(15, 750).copyWith(color: tinta)),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuscaPrancheta extends StatelessWidget {
  const _BuscaPrancheta(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440, minHeight: 48),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cores.surface,
          border: Border.all(color: cores.outline, width: 1.5),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: cores.outline),
              const SizedBox(width: 8),
              Expanded(child: CampoDeBusca(c)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Papel vegetal pautado, preso com fita: as ações.
Future<void> _vegetal(
  BuildContext context,
  String titulo,
  List<Acao> acoes, {
  Widget? topo,
}) => mostrarAcoes(
  context,
  largura: 440,
  corpo: (folha, escolher) {
    final cores = Theme.of(folha).colorScheme;
    final largo = telaLarga(MediaQuery.sizeOf(folha));
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          ColoredBox(
            color: cores.surface,
            child: SafeArea(
              top: false,
              bottom: !largo,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(0, 34, 0, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
                      child:
                          topo ??
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _titulo(folha, titulo, tamanho: 23),
                          ),
                    ),
                    for (final a in acoes)
                      Tocavel(
                        selecionado: a.marcada ? true : null,
                        aoTocar: () => escolher(a),
                        builder: (context, aceso) => Container(
                          constraints: const BoxConstraints(minHeight: 52),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: aceso ? cores.surfaceContainer : null,
                            border: Border(
                              top: BorderSide(color: cores.outlineVariant),
                            ),
                          ),
                          child: Row(
                            children: [
                              IconeNovo(
                                a.glifo,
                                ativo: a.marcada,
                                cor: a.perigo
                                    ? cores.error
                                    : a.marcada
                                    ? _vermelho(context)
                                    : cores.primary,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      a.nome,
                                      style: letra(15.5, a.marcada ? 800 : 600)
                                          .copyWith(
                                            color: a.perigo
                                                ? cores.error
                                                : cores.onSurface,
                                          ),
                                    ),
                                    if (a.detalhe != null)
                                      Text(
                                        a.detalhe!,
                                        style: letra(13, 450).copyWith(
                                          color: cores.onSurfaceVariant,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Container(height: 1, color: cores.outlineVariant),
                  ],
                ),
              ),
            ),
          ),
          for (final (x, giro) in const [(-.8, -.06), (.8, .05)])
            Positioned.fill(
              top: -12,
              child: Align(
                alignment: Alignment(x, -1),
                child: Transform.rotate(
                  angle: giro,
                  child: const SizedBox(
                    width: 74,
                    height: 26,
                    child: CustomPaint(painter: _FitaCrepe()),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  },
);

Future<void> _vegetalDaObra(BuildContext context, Controle c, Obra o) {
  final cores = Theme.of(context).colorScheme;
  return _vegetal(
    context,
    o.nome.titulo,
    c.acoesDaEdicao(o),
    topo: Row(
      children: [
        SizedBox(
          width: 82,
          height: 123,
          child: _Arte(c, o, pintada: fracaoLida(c, o)),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                o.nome.titulo,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: letra(
                  21,
                  800,
                  altura: 1.15,
                ).copyWith(color: cores.onSurface),
              ),
              const SizedBox(height: 6),
              Text(
                situacaoDaObra(c, o) ?? tr('Ainda não começou'),
                style: letra(14, 500).copyWith(color: cores.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PecasPrancheta extends Pecas {
  const _PecasPrancheta();

  @override
  double get raio => 2;

  @override
  List<(String, String)> get extras => [('lapis', tr('Capas a lápis até ler'))];

  @override
  Widget titulo(BuildContext context, String nome) => Align(
    alignment: Alignment.centerLeft,
    child: _titulo(context, nome, tamanho: 22),
  );

  @override
  Widget escolha(
    BuildContext context,
    String nome,
    bool escolhida,
    VoidCallback aoTocar,
  ) => _Opcao(nome, escolhida: escolhida, aoTocar: aoTocar);

  @override
  Widget botao(
    BuildContext context,
    String nome,
    VoidCallback aoTocar, {
    bool forte = false,
    Glifo? glifo,
  }) => _BotaoPrancheta(nome, aoTocar: aoTocar, forte: forte, glifo: glifo);

  @override
  Widget linha(
    BuildContext context, {
    required String titulo,
    String? detalhe,
    Widget? antes,
    Widget? fim,
    Widget? embaixo,
    bool marcada = false,
    VoidCallback? aoTocar,
  }) {
    final cores = Theme.of(context).colorScheme;
    Widget corpo(bool aceso) => Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: aceso ? cores.surfaceContainer : null,
        border: Border(bottom: BorderSide(color: cores.outlineVariant)),
      ),
      child: Row(
        children: [
          if (antes != null) ...[antes, const SizedBox(width: 14)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: letra(
                    15.5,
                    marcada ? 800 : 600,
                  ).copyWith(color: cores.onSurface),
                ),
                if (detalhe != null)
                  Text(
                    detalhe,
                    style: letra(
                      13,
                      450,
                    ).copyWith(color: cores.onSurfaceVariant),
                  ),
                ?embaixo,
              ],
            ),
          ),
          if (marcada)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.check_rounded, color: _vermelho(context)),
            ),
          ?fim,
        ],
      ),
    );
    return aoTocar == null
        ? corpo(false)
        : Tocavel(
            aoTocar: aoTocar,
            selecionado: marcada ? true : null,
            builder: (context, aceso) => corpo(aceso),
          );
  }
}
