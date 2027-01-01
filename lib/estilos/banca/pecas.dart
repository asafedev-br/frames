part of 'banca.dart';

/// Lona listrada com a barra em ondas. [cheio] é a parte lisa de cima, atrás
/// da barra do sistema.
class _Toldo extends CustomPainter {
  _Toldo(this.esmalte, this.lona, {this.cheio = 0});

  final Color esmalte;
  final Color lona;
  final double cheio;

  @override
  void paint(Canvas canvas, Size s) {
    if (cheio > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, s.width, cheio + .5),
        Paint()..color = esmalte,
      );
    }
    final alto = s.height - cheio;
    // Número ímpar de faixas: começa e termina na cor da banca.
    var n = (s.width / (alto * 1.7).clamp(26, 46)).round();
    if (n.isEven) n++;
    final w = s.width / n;
    final curva = math.min(w / 2, alto * .6);
    final sombra = Paint()
      ..color = const Color(0x33000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    Path faixa(int i) => Path()
      ..moveTo(i * w, cheio)
      ..lineTo((i + 1) * w, cheio)
      ..lineTo((i + 1) * w, s.height - curva)
      ..arcToPoint(
        Offset(i * w, s.height - curva),
        radius: Radius.elliptical(w / 2, curva),
      )
      ..close();
    final tudo = Path();
    for (var i = 0; i < n; i++) {
      tudo.addPath(faixa(i), Offset.zero);
    }
    canvas.drawPath(tudo.shift(const Offset(0, 4)), sombra);
    for (var i = 0; i < n; i++) {
      canvas.drawPath(faixa(i), Paint()..color = i.isEven ? esmalte : lona);
    }
    // A dobra onde a lona passa da tampa para a barra.
    canvas.drawRect(
      Rect.fromLTWH(0, cheio, s.width, 2),
      Paint()..color = const Color(0x24000000),
    );
  }

  @override
  bool shouldRepaint(_Toldo a) =>
      a.esmalte != esmalte || a.lona != lona || a.cheio != cheio;
}

class _Correntes extends CustomPainter {
  _Correntes(this.cor, this.altura);

  final Color cor;
  final double altura;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final x in [18.0, s.width - 18]) {
      for (var y = altura - 3; y > -4; y -= 5) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 3.5, height: 6),
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Correntes a) => a.cor != cor || a.altura != altura;
}

/// Etiqueta amarela de preço, recortada em pontas, com o número da edição.
class _Preco extends StatelessWidget {
  const _Preco(this.texto, {this.tamanho = 40});

  final String texto;
  final double tamanho;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -.14,
    child: CustomPaint(
      painter: const _Pontas(),
      child: SizedBox.square(
        dimension: tamanho,
        child: Padding(
          padding: EdgeInsets.all(tamanho * .2),
          child: FittedBox(
            child: Text(
              texto,
              textScaler: TextScaler.noScaling,
              style: numeral(20).copyWith(color: _nanquim),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Pontas extends CustomPainter {
  const _Pontas();

  @override
  void paint(Canvas canvas, Size s) {
    const n = 18;
    final r = s.width / 2;
    final c = s.center(Offset.zero);
    final forma = Path();
    for (var i = 0; i < n * 2; i++) {
      final a = i * math.pi / n;
      final q = c + Offset(math.cos(a), math.sin(a)) * (i.isEven ? r : r * .88);
      i == 0 ? forma.moveTo(q.dx, q.dy) : forma.lineTo(q.dx, q.dy);
    }
    forma.close();
    canvas
      ..drawPath(
        forma.shift(const Offset(0, 2)),
        Paint()..color = const Color(0x52000000),
      )
      ..drawPath(forma, Paint()..color = _amarelo);
  }

  @override
  bool shouldRepaint(_Pontas a) => false;
}

/// Etiqueta de papelão com furo, para filtros e escolhas.
class _Etiqueta extends StatelessWidget {
  const _Etiqueta(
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
      builder: (context, aceso) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: CustomPaint(
            painter: _PapelDaEtiqueta(
              fundo: escolhida ? _amarelo : cores.surfaceContainer,
              traco: escolhida
                  ? _nanquim
                  : aceso
                  ? cores.outline
                  : cores.outlineVariant,
              furo: cores.surface,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(30, 9, 16, 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (glifo != null) ...[
                    IconeNovo(
                      glifo!,
                      tamanho: 18,
                      cor: escolhida ? _nanquim : cores.onSurface,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      nome,
                      style: letra(
                        14,
                        escolhida ? 750 : 600,
                      ).copyWith(color: escolhida ? _nanquim : cores.onSurface),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PapelDaEtiqueta extends CustomPainter {
  _PapelDaEtiqueta({
    required this.fundo,
    required this.traco,
    required this.furo,
  });

  final Color fundo;
  final Color traco;
  final Color furo;

  @override
  void paint(Canvas canvas, Size s) {
    const q = 10.0;
    final forma = Path()
      ..moveTo(q, .75)
      ..lineTo(s.width - 4, .75)
      ..quadraticBezierTo(s.width - .75, .75, s.width - .75, 4)
      ..lineTo(s.width - .75, s.height - 4)
      ..quadraticBezierTo(
        s.width - .75,
        s.height - .75,
        s.width - 4,
        s.height - .75,
      )
      ..lineTo(q, s.height - .75)
      ..lineTo(.75, s.height - q)
      ..lineTo(.75, q)
      ..close();
    final risco = Paint()
      ..color = traco
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final onde = Offset(15, s.height / 2);
    canvas
      ..drawPath(forma, Paint()..color = fundo)
      ..drawPath(forma, risco)
      ..drawCircle(onde, 4, Paint()..color = furo)
      ..drawCircle(onde, 4, risco);
  }

  @override
  bool shouldRepaint(_PapelDaEtiqueta a) =>
      a.fundo != fundo || a.traco != traco || a.furo != furo;
}

/// Botão esmaltado, com a borda de baixo mais escura; afunda ao passar.
class _BotaoBanca extends StatelessWidget {
  const _BotaoBanca(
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
    final tinta = forte ? _nanquim : cores.onSurface;
    return Tocavel(
      aoTocar: aoTocar,
      builder: (context, aceso) => Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
        decoration: ShapeDecoration(
          color: forte ? _amarelo : cores.surfaceContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(
              color: forte ? _nanquim : cores.outline,
              width: 1.5,
            ),
          ),
          shadows: [
            BoxShadow(
              color: forte ? const Color(0xFF9A7400) : cores.outline,
              offset: Offset(0, aceso ? 1 : 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (glifo != null) ...[
              IconeNovo(glifo!, cor: tinta, tamanho: 20, ativo: forte),
              const SizedBox(width: 8),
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

class _BuscaBanca extends StatelessWidget {
  const _BuscaBanca(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: cores.surfaceContainer,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: cores.outlineVariant, width: 1.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: CampoDeBusca(c),
    );
  }
}

/// O recibo: folha de ações com a borda picotada.
Future<void> _recibo(
  BuildContext context,
  String titulo,
  List<Acao> acoes, {
  Widget? topo,
}) {
  final largo = telaLarga(MediaQuery.sizeOf(context));
  return mostrarAcoes(
    context,
    largura: 420,
    corpo: (folha, escolher) {
      final cores = Theme.of(folha).colorScheme;
      return ClipPath(
        clipper: _Picote(embaixo: largo),
        child: ColoredBox(
          color: cores.surfaceContainer,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  topo ??
                      Text(
                        titulo,
                        textAlign: TextAlign.center,
                        style: letra(
                          20,
                          800,
                          altura: 1.2,
                        ).copyWith(color: cores.onSurface),
                      ),
                  const SizedBox(height: 18),
                  for (final a in acoes) ...[
                    _tracejado(cores.outlineVariant),
                    Tocavel(
                      selecionado: a.marcada ? true : null,
                      aoTocar: () => escolher(a),
                      builder: (context, aceso) => Container(
                        color: aceso
                            ? cores.onSurface.withValues(alpha: .06)
                            : null,
                        constraints: const BoxConstraints(minHeight: 52),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            IconeNovo(
                              a.glifo,
                              ativo: a.marcada,
                              cor: a.perigo ? cores.error : cores.primary,
                            ),
                            const SizedBox(width: 14),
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
                                      style: letra(
                                        13,
                                        450,
                                      ).copyWith(color: cores.onSurfaceVariant),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  _tracejado(cores.outlineVariant),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

Widget _tracejado(Color cor) =>
    SizedBox(height: 1.5, child: CustomPaint(painter: _LinhaTracejada(cor)));

class _LinhaTracejada extends CustomPainter {
  _LinhaTracejada(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size s) => tracejar(
    canvas,
    Path()
      ..moveTo(0, s.height / 2)
      ..lineTo(s.width, s.height / 2),
    Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.height,
  );

  @override
  bool shouldRepaint(_LinhaTracejada a) => a.cor != cor;
}

class _Picote extends CustomClipper<Path> {
  _Picote({required this.embaixo});

  final bool embaixo;

  @override
  Path getClip(Size s) {
    const alto = 7.0;
    final n = (s.width / 14).round();
    final w = s.width / n;
    final p = Path()..moveTo(0, alto);
    for (var i = 0; i < n; i++) {
      p
        ..lineTo((i + .5) * w, 0)
        ..lineTo((i + 1) * w, alto);
    }
    if (!embaixo) {
      return p
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close();
    }
    p.lineTo(s.width, s.height - alto);
    for (var i = n; i > 0; i--) {
      p
        ..lineTo((i - .5) * w, s.height)
        ..lineTo((i - 1) * w, s.height - alto);
    }
    return p..close();
  }

  @override
  bool shouldReclip(_Picote a) => a.embaixo != embaixo;
}

/// A edição, com a capa no alto do recibo.
Future<void> _reciboDaObra(BuildContext context, Controle c, Obra o) {
  final cores = Theme.of(context).colorScheme;
  return _recibo(
    context,
    o.nome.titulo,
    c.acoesDaEdicao(o),
    topo: Row(
      children: [
        SizedBox(width: 76, height: 114, child: CapaCheia(c.acervo, o)),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                o.nome.titulo,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: letra(
                  19,
                  800,
                  altura: 1.2,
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

class _PecasBanca extends Pecas {
  const _PecasBanca();

  @override
  double get raio => 4;

  @override
  Widget titulo(BuildContext context, String nome) => Semantics(
    header: true,
    child: Text(
      nome,
      style: letra(
        20,
        800,
      ).copyWith(color: Theme.of(context).colorScheme.onSurface),
    ),
  );

  @override
  Widget escolha(
    BuildContext context,
    String nome,
    bool escolhida,
    VoidCallback aoTocar,
  ) => _Etiqueta(nome, escolhida: escolhida, aoTocar: aoTocar);

  @override
  Widget botao(
    BuildContext context,
    String nome,
    VoidCallback aoTocar, {
    bool forte = false,
    Glifo? glifo,
  }) => _BotaoBanca(nome, aoTocar: aoTocar, forte: forte, glifo: glifo);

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
      color: aceso ? cores.onSurface.withValues(alpha: .05) : null,
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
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
            Container(
              padding: const EdgeInsets.all(4),
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: _amarelo,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const IconeNovo(
                Glifo.lida,
                cor: _nanquim,
                tamanho: 18,
                ativo: true,
              ),
            ),
          ?fim,
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        aoTocar == null
            ? corpo(false)
            : Tocavel(
                aoTocar: aoTocar,
                selecionado: marcada ? true : null,
                builder: (context, aceso) => corpo(aceso),
              ),
        _tracejado(cores.outlineVariant),
      ],
    );
  }
}
