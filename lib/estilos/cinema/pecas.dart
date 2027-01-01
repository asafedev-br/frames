part of 'cinema.dart';

/// Uma palavra que se toca. A escolhida clareia e ganha um fio embaixo.
class _Palavra extends StatelessWidget {
  const _Palavra(
    this.nome, {
    required this.escolhida,
    required this.aoTocar,
    this.tamanho = 16,
  });

  final String nome;
  final bool escolhida;
  final VoidCallback aoTocar;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Tocavel(
      selecionado: escolhida,
      aoTocar: aoTocar,
      builder: (context, aceso) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 40),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  width: 2,
                  color: escolhida
                      ? cores.primary
                      : cores.primary.withValues(alpha: 0),
                ),
              ),
            ),
            child: Text(
              nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: letra(tamanho, escolhida ? 700 : 550).copyWith(
                color: escolhida || aceso
                    ? cores.onSurface
                    : cores.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BuscaCinema extends StatelessWidget {
  const _BuscaCinema(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: cores.outline, width: 1.5)),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: cores.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(child: CampoDeBusca(c, tamanho: 16)),
        ],
      ),
    );
  }
}

/// A capa ampliada até virar luz e cor. Vem de uma versão minúscula dela: a
/// própria ampliação desfoca, sem filtro caro a cada quadro.
class _Projecao extends StatelessWidget {
  const _Projecao(this.c, this.obra);

  final Controle c;
  final Obra obra;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final claro = cores.brightness == Brightness.light;
    final f = cores.surface;
    return RepaintBoundary(
      child: FutureBuilder(
        future: c.acervo.capa(obra),
        initialData: c.acervo.capaJa(obra),
        builder: (context, pronta) => Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: breve(context, 420),
              layoutBuilder: (atual, antes) =>
                  Stack(fit: StackFit.expand, children: [...antes, ?atual]),
              child: pronta.data?.arquivo == null
                  ? const SizedBox.expand()
                  : Image.file(
                      pronta.data!.arquivo!,
                      key: ValueKey(pronta.data!.arquivo!.path),
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -.35),
                      cacheWidth: 28,
                      filterQuality: FilterQuality.high,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                    ),
            ),
            // O texto fica à esquerda e embaixo: ali a luz baixa.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    f.withValues(alpha: claro ? .90 : .84),
                    f.withValues(alpha: claro ? .78 : .66),
                    f.withValues(alpha: claro ? .55 : .38),
                  ],
                  stops: const [0, .5, 1],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    f.withValues(alpha: .45),
                    f.withValues(alpha: .1),
                    f.withValues(alpha: .96),
                  ],
                  stops: const [0, .35, 1],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A cor da cena vem da capa, a não ser que a pessoa tenha escolhido uma.
class _CorDaCena extends StatelessWidget {
  const _CorDaCena(this.c, this.obra, {required this.child});

  final Controle c;
  final Obra obra;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (c.aparencia.corEscolhida != null) return child;
    final tema = Theme.of(context);
    return CorDaCapa(
      c,
      obra,
      builder: (context, cor) => cor == Acervo.corSemCapa
          ? child
          : Theme(
              data: tema.copyWith(colorScheme: pintar(tema.colorScheme, cor)),
              child: child,
            ),
    );
  }
}

/// Cantos de visor, em volta do que está em foco.
class _Visor extends CustomPainter {
  _Visor(this.cor, {this.braco = 18, this.folga = 7});

  final Color cor;
  final double braco;
  final double folga;

  @override
  void paint(Canvas canvas, Size s) {
    final r = (Offset.zero & s).inflate(folga);
    final p = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (final (canto, dx, dy) in [
      (r.topLeft, 1, 1),
      (r.topRight, -1, 1),
      (r.bottomLeft, 1, -1),
      (r.bottomRight, -1, -1),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(canto.dx + braco * dx, canto.dy)
          ..lineTo(canto.dx, canto.dy)
          ..lineTo(canto.dx, canto.dy + braco * dy),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Visor a) => a.cor != cor || a.folga != folga;
}

const _filme = Color(0xFF07080C);

/// O âmbar dos números impressos na borda do filme.
const _ambar = Color(0xFFFFBE5C);

/// Um pedaço de película com os furos vazados. Os furos cabem um número
/// inteiro de vezes, e os pedaços emendam sem marca.
class _Pelicula extends CustomPainter {
  const _Pelicula(this.furo);

  /// Na sala escura os furos levam uma luz fraca; de dia são vazados.
  final Color? furo;

  static _Pelicula de(BuildContext context) => _Pelicula(
    Theme.of(context).brightness == Brightness.light
        ? null
        : const Color(0xFF3A4155),
  );

  static const topo = 17.0;

  /// A borda de baixo leva também o número impresso.
  static double pe(BuildContext context) =>
      16 + MediaQuery.textScalerOf(context).scale(20);

  @override
  void paint(Canvas canvas, Size s) {
    if (s.width <= 0) return;
    final n = math.max(1, (s.width / 20).round());
    final w = s.width / n;
    final forma = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.fromLTWH(-.3, 0, s.width + .6, s.height));
    for (var i = 0; i < n; i++) {
      for (final y in [5.0, s.height - 12]) {
        forma.addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(i * w + (w - 10) / 2, y, 10, 7),
            const Radius.circular(2),
          ),
        );
      }
    }
    if (furo != null) {
      canvas.drawRect(
        Rect.fromLTWH(0, 1, s.width, s.height - 2),
        Paint()..color = furo!,
      );
    }
    canvas.drawPath(forma, Paint()..color = _filme);
  }

  @override
  bool shouldRepaint(_Pelicula a) => a.furo != furo;
}

/// Um fotograma na película: a arte, o número impresso e o quanto foi lido.
class _Fotograma extends StatelessWidget {
  const _Fotograma({
    required this.c,
    required this.obra,
    required this.rotulo,
    required this.altura,
    required this.aoTocar,
    this.projetado = false,
    this.alinhar = Alignment.topCenter,
  });

  final Controle c;

  /// Nula: o pedaço que falta do filme.
  final Obra? obra;
  final String rotulo;

  /// Da arte, sem as bordas do filme.
  final double altura;
  final VoidCallback? aoTocar;
  final bool projetado;
  final Alignment alinhar;

  @override
  Widget build(BuildContext context) {
    final o = obra;
    final avanco = o == null ? null : avancoDaObra(c, o);
    final lida = o != null && c.lida(o) && avanco == null;
    Widget corpo(bool aceso) => CustomPaint(
      painter: _Pelicula.de(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(3, _Pelicula.topo, 3, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: altura,
              child: CustomPaint(
                foregroundPainter: aceso || projetado
                    ? _Visor(
                        projetado ? _ambar : const Color(0xFFFFFFFF),
                        folga: -8,
                        braco: 14,
                      )
                    : null,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (o == null)
                        ColoredBox(
                          color: const Color(0xFF1B1F2B),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Text(
                                tr('Falta no acervo'),
                                textAlign: TextAlign.center,
                                style: letra(
                                  12.5,
                                  550,
                                ).copyWith(color: const Color(0xFFB4BCCD)),
                              ),
                            ),
                          ),
                        )
                      else
                        CapaCheia(
                          key: ValueKey(o.path),
                          c.acervo,
                          o,
                          alinhar: alinhar,
                        ),
                      if (avanco != null)
                        Align(
                          alignment: Alignment.bottomLeft,
                          child: Container(
                            height: 5,
                            color: const Color(0x99000000),
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: avanco.clamp(.03, 1),
                              child: const ColoredBox(
                                color: _ambar,
                                child: SizedBox.expand(),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(
              height: _Pelicula.pe(context) - 14,
              child: Row(
                children: [
                  const SizedBox(width: 3),
                  Expanded(
                    child: Text(
                      rotulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: letra(12.5, 650).copyWith(color: _ambar),
                    ),
                  ),
                  if (lida)
                    Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: _ambar,
                      semanticLabel: tr('Lida'),
                    ),
                  if (o != null && c.acervo.favorita(o))
                    Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: _ambar,
                        semanticLabel: tr('Favorita'),
                      ),
                    ),
                  const SizedBox(width: 3),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (aoTocar == null) return corpo(false);
    return Tocavel(
      rotulo: o == null ? rotulo : o.nome.titulo,
      selecionado: projetado ? true : null,
      aoTocar: aoTocar,
      aoMenu: o == null
          ? null
          : (onde) => onde == null
                ? unawaited(_fichaDaObra(context, c, o))
                : abrirMenu(
                    context,
                    c,
                    o.nome.titulo,
                    c.acoesDaEdicao(o),
                    onde,
                  ),
      builder: (context, aceso) => corpo(aceso),
    );
  }
}

/// Uma tira de filme de ponta a ponta.
Widget _tira(
  BuildContext context, {
  required double largura,
  required double altura,
  required int quantas,
  required Widget Function(BuildContext, int) item,
  int comeca = 0,
}) => Fita(
  altura: _Pelicula.topo + altura + _Pelicula.pe(context),
  passo: largura,
  margem: _margem(context),
  quantas: quantas,
  comeca: comeca,
  ponta: (_) => CustomPaint(painter: _Pelicula.de(context)),
  item: item,
);

/// A folha de contato: tiras empilhadas, cada linha de ponta a ponta.
class _Contato extends StatelessWidget {
  const _Contato({
    required this.largura,
    required this.quantas,
    required this.item,
  });

  final double largura;
  final int quantas;
  final Widget Function(BuildContext, int i, double altura) item;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, limites) {
      final m = _margem(context);
      final total = limites.crossAxisExtent - m * 2;
      var n = (total / largura).floor();
      if (n < 3 && total >= 300) n = 3;
      if (n < 2) n = 2;
      final w = total / n;
      final alta = (w - 6) * 1.45;
      final alto = _Pelicula.topo + alta + _Pelicula.pe(context);
      final ponta = CustomPaint(painter: _Pelicula.de(context));
      return SliverFixedExtentList.builder(
        itemExtent: alto + 14,
        itemCount: (quantas / n).ceil(),
        itemBuilder: (context, l) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: m, child: ponta),
              for (var i = l * n; i < (l + 1) * n; i++)
                SizedBox(
                  width: w,
                  child: i < quantas ? item(context, i, alta) : ponta,
                ),
              SizedBox(width: m, child: ponta),
            ],
          ),
        ),
      );
    },
  );
}

class _BotaoCinema extends StatelessWidget {
  const _BotaoCinema(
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
    final tinta = forte ? cores.onPrimary : cores.onSurface;
    return Tocavel(
      aoTocar: aoTocar,
      builder: (context, aceso) => AnimatedContainer(
        duration: breve(context, 120),
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: forte
              ? Color.alphaBlend(
                  cores.onSurface.withValues(alpha: aceso ? .16 : 0),
                  cores.primary,
                )
              : cores.surface.withValues(alpha: aceso ? .9 : .55),
          border: Border.all(
            color: forte ? cores.primary : cores.onSurfaceVariant,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (glifo != null) ...[
              IconeNovo(glifo!, cor: tinta, tamanho: 20, ativo: forte),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(nome, style: letra(16, 700).copyWith(color: tinta)),
            ),
          ],
        ),
      ),
    );
  }
}

/// A ficha: painel de altura inteira à direita; no telefone, sobe de baixo.
Future<void> _ficha(
  BuildContext context,
  String titulo,
  List<Acao> acoes, {
  Widget? cena,
  String? detalhe,
}) {
  final largo = telaLarga(MediaQuery.sizeOf(context));
  return mostrarAcoes(
    context,
    largura: 440,
    altura: true,
    lugar: Alignment.centerRight,
    corpo: (folha, escolher) {
      final cores = Theme.of(folha).colorScheme;
      return ColoredBox(
        color: cores.surface,
        child: SafeArea(
          top: cena == null,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (cena != null)
                  SizedBox(height: largo ? 260 : 190, child: cena),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 26, 28, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: letra(
                          30,
                          700,
                          altura: 1.05,
                        ).copyWith(color: cores.onSurface),
                      ),
                      if (detalhe != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            detalhe,
                            style: letra(
                              15,
                              500,
                            ).copyWith(color: cores.onSurfaceVariant),
                          ),
                        ),
                    ],
                  ),
                ),
                for (final a in acoes)
                  Tocavel(
                    selecionado: a.marcada ? true : null,
                    aoTocar: () => escolher(a),
                    builder: (context, aceso) => Container(
                      constraints: const BoxConstraints(minHeight: 54),
                      padding: const EdgeInsets.fromLTRB(25, 11, 28, 11),
                      decoration: BoxDecoration(
                        color: aceso ? cores.surfaceContainer : null,
                        border: Border(
                          left: BorderSide(
                            width: 3,
                            color: aceso || a.marcada
                                ? cores.primary
                                : cores.surface,
                          ),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.nome,
                            style: letra(17.5, a.marcada ? 750 : 600).copyWith(
                              color: a.perigo ? cores.error : cores.onSurface,
                            ),
                          ),
                          if (a.detalhe != null)
                            Text(
                              a.detalhe!,
                              style: letra(
                                13.5,
                                450,
                              ).copyWith(color: cores.onSurfaceVariant),
                            ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Future<void> _fichaDaObra(BuildContext context, Controle c, Obra o) => _ficha(
  context,
  o.nome.titulo,
  c.acoesDaEdicao(o),
  detalhe: situacaoDaObra(c, o) ?? tr('Ainda não começou'),
  cena: CapaCheia(c.acervo, o, alinhar: const Alignment(0, -.5)),
);

class _PecasCinema extends Pecas {
  const _PecasCinema();

  @override
  double get raio => 0;

  @override
  Widget titulo(BuildContext context, String nome) => Semantics(
    header: true,
    child: Text(
      nome,
      style: letra(
        26,
        700,
        altura: 1.1,
      ).copyWith(color: Theme.of(context).colorScheme.onSurface),
    ),
  );

  @override
  Widget escolha(
    BuildContext context,
    String nome,
    bool escolhida,
    VoidCallback aoTocar,
  ) => Padding(
    padding: const EdgeInsets.only(right: 18),
    child: _Palavra(nome, escolhida: escolhida, aoTocar: aoTocar, tamanho: 17),
  );

  @override
  Widget botao(
    BuildContext context,
    String nome,
    VoidCallback aoTocar, {
    bool forte = false,
    Glifo? glifo,
  }) => _BotaoCinema(nome, aoTocar: aoTocar, forte: forte, glifo: glifo);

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
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          AnimatedContainer(
            duration: breve(context, 120),
            width: 3,
            height: 34,
            margin: const EdgeInsets.only(right: 14),
            color: marcada
                ? cores.primary
                : aceso
                ? cores.outline
                : cores.outline.withValues(alpha: 0),
          ),
          if (antes != null) ...[antes, const SizedBox(width: 16)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: letra(
                    17,
                    marcada ? 750 : 600,
                  ).copyWith(color: cores.onSurface),
                ),
                if (detalhe != null)
                  Text(
                    detalhe,
                    style: letra(
                      14,
                      450,
                    ).copyWith(color: cores.onSurfaceVariant),
                  ),
                ?embaixo,
              ],
            ),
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
