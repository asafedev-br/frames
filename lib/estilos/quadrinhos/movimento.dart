part of 'quadrinhos.dart';

// Movimento. Nada se mexe em repouso: cada animação tem começo e fim.

/// Marca quando a tela nasceu: só o que já está nela entra quadro a quadro; o
/// que a rolagem traz depois aparece pronto.
class _Palco extends StatefulWidget {
  const _Palco({required this.child});

  final Widget child;

  @override
  State<_Palco> createState() => _PalcoState();
}

class _PalcoState extends State<_Palco> {
  bool _abrindo = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _abrindo = false);
  }

  @override
  Widget build(BuildContext context) => _Abrindo(this, child: widget.child);
}

class _Abrindo extends InheritedWidget {
  const _Abrindo(this.palco, {required super.child});

  final _PalcoState palco;

  @override
  bool updateShouldNotify(_Abrindo antes) => false;
}

/// Um quadro entra por um corte inclinado, na ordem de leitura.
class _Entrada extends StatefulWidget {
  const _Entrada({required this.ordem, required this.child});

  final int ordem;
  final Widget child;

  @override
  State<_Entrada> createState() => _EntradaState();
}

class _EntradaState extends State<_Entrada>
    with SingleTickerProviderStateMixin {
  static const _passo = 60, _duracao = 380;
  AnimationController? _t;
  bool _decidido = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_decidido) return;
    _decidido = true;
    final abrindo =
        context.getInheritedWidgetOfExactType<_Abrindo>()?.palco._abrindo ??
        false;
    if (!abrindo || _parado(context)) return;
    final total = _duracao + _passo * math.min<int>(widget.ordem, 5);
    _t = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    )..forward();
  }

  @override
  void dispose() {
    _t?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    final filho = RepaintBoundary(child: widget.child);
    if (t == null) return filho;
    final total = t.duration!.inMilliseconds;
    return AnimatedBuilder(
      animation: t,
      child: filho,
      builder: (context, child) {
        final v = _sai.transform(
          ((t.value * total - (total - _duracao)) / _duracao).clamp(0.0, 1.0),
        );
        return ClipPath(
          clipper: _Revela(v),
          clipBehavior: v >= 1 ? Clip.none : Clip.antiAlias,
          child: Transform.scale(scale: 1.05 - .05 * v, child: child),
        );
      },
    );
  }
}

/// Corte inclinado que descobre da esquerda para a direita.
class _Revela extends CustomClipper<Path> {
  const _Revela(this.t);

  final double t;

  @override
  Path getClip(Size s) {
    final inclina = s.height * .45;
    final x = -20 + (s.width + inclina + 60) * t;
    return Path()
      ..moveTo(-30, -30)
      ..lineTo(x, -30)
      ..lineTo(x - inclina, s.height + 30)
      ..lineTo(-30, s.height + 30)
      ..close();
  }

  @override
  bool shouldReclip(_Revela a) => a.t != t;
}

/// Troca de seção: um risco em diagonal corta a página antiga, e as duas
/// metades saem cada uma para um lado. A antiga vira uma imagem só (uma vez);
/// a nova é montada por baixo.
class _CorteDeCalha extends StatefulWidget {
  const _CorteDeCalha({
    required this.chave,
    required this.ordem,
    required this.child,
  });

  final String chave;
  final int ordem;
  final Widget child;

  @override
  State<_CorteDeCalha> createState() => _CorteDeCalhaState();
}

class _CorteDeCalhaState extends State<_CorteDeCalha>
    with SingleTickerProviderStateMixin {
  final _foto = GlobalKey();
  ui.Image? _antiga;
  bool _voltando = false;

  late final _t =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 540),
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed) setState(_largar);
      });

  void _largar() {
    _antiga?.dispose();
    _antiga = null;
  }

  @override
  void didUpdateWidget(_CorteDeCalha antes) {
    super.didUpdateWidget(antes);
    if (antes.chave == widget.chave) return;
    _largar();
    if (_parado(context)) return;
    final caixa = _foto.currentContext?.findRenderObject();
    if (caixa is! RenderRepaintBoundary || !caixa.hasSize) return;
    var sujo = false;
    assert(() {
      sujo = caixa.debugNeedsPaint;
      return true;
    }());
    if (sujo) return;
    _antiga = caixa.toImageSync(pixelRatio: _densidade(context));
    _voltando = widget.ordem < antes.ordem;
    _t.forward(from: 0);
  }

  @override
  void dispose() {
    _largar();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(
        key: _foto,
        child: _Fundo(
          child: KeyedSubtree(key: ValueKey(widget.chave), child: widget.child),
        ),
      ),
      if (_antiga case final imagem?)
        IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(painter: _PintaCorte(imagem, _t, _voltando)),
          ),
        ),
    ],
  );
}

class _PintaCorte extends CustomPainter {
  _PintaCorte(this.imagem, this.t, this.voltando) : super(repaint: t);

  final ui.Image imagem;
  final Animation<double> t;
  final bool voltando;

  @override
  void paint(Canvas canvas, Size s) {
    final alto = s.width * (voltando ? .32 : .68);
    final baixo = s.width * (voltando ? .68 : .32);
    final a = Offset(alto, 0), b = Offset(baixo, s.height);
    final risco = Curves.easeInOut.transform((t.value / .26).clamp(0.0, 1.0));
    final abre = _corta.transform(((t.value - .24) / .76).clamp(0.0, 1.0));
    final fonte = Rect.fromLTWH(
      0,
      0,
      imagem.width.toDouble(),
      imagem.height.toDouble(),
    );
    for (final lado in const [-1, 1]) {
      final x = lado < 0 ? 0.0 : s.width;
      final metade = Path()
        ..moveTo(x, 0)
        ..lineTo(a.dx, 0)
        ..lineTo(b.dx, s.height)
        ..lineTo(x, s.height)
        ..close();
      canvas
        ..save()
        ..translate(s.width / 2 + lado * abre * s.width * .7, s.height / 2)
        ..rotate(lado * abre * .052)
        ..translate(-s.width / 2, -s.height / 2)
        ..save()
        ..clipPath(metade)
        ..drawImageRect(
          imagem,
          fonte,
          Offset.zero & s,
          Paint()..filterQuality = FilterQuality.low,
        )
        ..restore();
      if (risco > 0) {
        final fim = Offset.lerp(a, b, risco)!;
        canvas
          ..drawLine(
            a,
            fim,
            Paint()
              ..color = Gibi.tinta
              ..strokeWidth = 12,
          )
          ..drawLine(
            a,
            fim,
            Paint()
              ..color = Gibi.creme
              ..strokeWidth = 5,
          );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PintaCorte a) => a.imagem != imagem;
}

/// A série entra por cima da aba num corte em diagonal.
class _PaginaCortada extends Page<void> {
  const _PaginaCortada({super.key, required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) {
    final parado = _parado(context);
    return PageRouteBuilder<void>(
      settings: this,
      transitionDuration: Duration(milliseconds: parado ? 0 : 460),
      reverseTransitionDuration: Duration(milliseconds: parado ? 0 : 380),
      pageBuilder: (context, _, _) =>
          (ModalRoute.of(context)!.settings as _PaginaCortada).child,
      transitionsBuilder: (context, a, _, child) {
        final corte = CurvedAnimation(parent: a, curve: _corta);
        return AnimatedBuilder(
          animation: corte,
          child: RepaintBoundary(child: child),
          builder: (context, child) => CustomPaint(
            foregroundPainter: corte.value <= 0 || corte.value >= 1
                ? null
                : _PintaBorda(corte.value),
            child: ClipPath(
              clipper: _Revela(corte.value),
              clipBehavior: corte.value >= 1 ? Clip.none : Clip.antiAlias,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// A calha que corre na frente do corte.
class _PintaBorda extends CustomPainter {
  const _PintaBorda(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    final inclina = s.height * .45;
    final x = -20 + (s.width + inclina + 60) * t;
    final a = Offset(x, -10), b = Offset(x - inclina, s.height + 10);
    canvas
      ..clipRect(Offset.zero & s)
      ..drawLine(
        a,
        b,
        Paint()
          ..color = Gibi.tinta
          ..strokeWidth = 16,
      )
      ..drawLine(
        a,
        b,
        Paint()
          ..color = Gibi.creme
          ..strokeWidth = 8,
      );
  }

  @override
  bool shouldRepaint(_PintaBorda a) => a.t != t;
}

// Onomatopeia solta.

void _onomatopeia(
  OverlayState sobre,
  String palavra, {
  Alignment onde = Alignment.center,
  bool parado = false,
}) {
  if (!_prefs.onomatopeias || !sobre.mounted) return;
  late final OverlayEntry entrada;
  entrada = OverlayEntry(
    builder: (context) => Positioned.fill(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Align(
            alignment: onde,
            child: _Grito(
              palavra,
              parado: parado,
              fim: () => entrada
                ..remove()
                ..dispose(),
            ),
          ),
        ),
      ),
    ),
  );
  sobre.insert(entrada);
}

/// Estouro que cresce girando, letras que entram uma a uma e saem subindo.
class _Grito extends StatefulWidget {
  const _Grito(this.palavra, {required this.fim, this.parado = false});

  final String palavra;
  final VoidCallback fim;
  final bool parado;

  @override
  State<_Grito> createState() => _GritoState();
}

class _GritoState extends State<_Grito> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    _t.forward().whenComplete(widget.fim);
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final desenho = RepaintBoundary(
      child: SizedBox(
        width: 340,
        height: 230,
        child: CustomPaint(
          painter: const _PintaEstouro(
            cor: Gibi.vermelho,
            miolo: Gibi.creme,
            tinta: Gibi.tinta,
            pontas: 15,
            semente: 12,
          ),
          child: CustomPaint(
            painter: _PintaOnomatopeia(
              widget.palavra,
              t: widget.parado
                  ? null
                  : CurvedAnimation(parent: _t, curve: const Interval(.1, .65)),
              tamanho: 74,
            ),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _t,
      child: desenho,
      builder: (context, child) {
        final sai = Curves.easeInCubic.transform(
          ((_t.value - .8) / .2).clamp(0.0, 1.0),
        );
        if (widget.parado) return Opacity(opacity: 1 - sai, child: child);
        final entra = _pula.transform((_t.value / .42).clamp(0.0, 1.0));
        return Transform.translate(
          offset: Offset(0, -40 * sai),
          child: Transform.rotate(
            angle: -.6 * (1 - entra) - .06,
            child: Transform.scale(
              scale: math.max(0, entra * (1 - sai)),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

// Abrir edição: a capa voa até o centro e abre pela lombada.

/// Abre [obra]. Com a capa na tela ([de]) ela voa e vira; um toque pula. Na
/// volta, se a edição acabou de ser lida, vem o FIM.
Future<void> _abrirEdicao(
  BuildContext context,
  Controle c,
  Obra obra,
  Rect? de, {
  // Quando o contexto é o da própria camada de cima.
  OverlayState? camada,
}) async {
  final sobre = camada ?? Overlay.of(context, rootOverlay: true);
  final parado = _parado(context);
  final jaLida = c.lida(obra);
  final capa = c.acervo.capaJa(obra)?.arquivo;
  Future<void>? leitura;
  Future<void> ler() => leitura ??= c.ler(obra.path);

  if (!parado && !_prefs.abrirRapido && capa != null) {
    final imagem = await _decodificar(capa, 720);
    if (imagem != null && sobre.mounted) {
      final caixa = sobre.context.findRenderObject()! as RenderBox;
      final tela = caixa.size;
      final pronto = Completer<void>();
      final pagina = c.acervo.progresso(obra.path)?.pagina ?? 0;
      late final OverlayEntry entrada;
      entrada = OverlayEntry(
        builder: (context) => _Abertura(
          imagem: imagem,
          de:
              de ??
              Rect.fromCenter(
                center: tela.center(Offset.zero),
                width: tela.height * .3,
                height: tela.height * .45,
              ),
          tela: tela,
          pagina: c.acervo.pagina(obra, pagina),
          ler: () => unawaited(ler()),
          flap: () =>
              _onomatopeia(sobre, tr('FLAP!'), onde: const Alignment(.55, -.6)),
          fim: () {
            entrada
              ..remove()
              ..dispose();
            imagem.dispose();
            pronto.complete();
          },
        ),
      );
      sobre.insert(entrada);
      await pronto.future;
    }
  }
  await ler();
  if (!jaLida && c.lida(obra) && sobre.mounted) {
    _fimDeEdicao(sobre, c, obra, parado: parado);
  }
}

Future<ui.Image?> _decodificar(File arquivo, int largura) async {
  try {
    final codec = await ui.instantiateImageCodec(
      await arquivo.readAsBytes(),
      targetWidth: largura,
      allowUpscaling: false,
    );
    final quadro = await codec.getNextFrame();
    codec.dispose();
    return quadro.image;
  } catch (e) {
    debugPrint('Sem capa para a abertura: $e');
    return null;
  }
}

class _Abertura extends StatefulWidget {
  const _Abertura({
    required this.imagem,
    required this.de,
    required this.tela,
    required this.pagina,
    required this.ler,
    required this.flap,
    required this.fim,
  });

  final ui.Image imagem;
  final Rect de;
  final Size tela;
  final Future<File?> pagina;
  final VoidCallback ler, flap, fim;

  @override
  State<_Abertura> createState() => _AberturaState();
}

class _AberturaState extends State<_Abertura>
    with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1180),
  );
  bool _gritou = false, _leu = false, _acabou = false;

  @override
  void initState() {
    super.initState();
    _t
      ..addListener(() {
        if (!_gritou && _t.value > .5) {
          _gritou = true;
          widget.flap();
        }
        // O leitor entra por baixo antes de a capa terminar de sair.
        if (!_leu && _t.value > .62) {
          _leu = true;
          widget.ler();
        }
      })
      ..forward().whenComplete(_acabar);
  }

  void _acabar() {
    if (_acabou) return;
    _acabou = true;
    if (!_leu) widget.ler();
    // Depois do quadro: não se tira a entrada no meio de um aviso dela.
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.fim());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tela = widget.tela;
    final aspecto = widget.imagem.width / widget.imagem.height;
    final altura = math.min(tela.height * .84, tela.width * .82 / aspecto);
    final ate = Rect.fromCenter(
      center: tela.center(Offset.zero),
      width: altura * aspecto,
      height: altura,
    );
    final arco = tela.width >= 700 ? 70.0 : 34.0;
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _acabar,
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, _) {
            final t = _t.value;
            final voo = _voa.transform(((t - .07) / .38).clamp(0.0, 1.0));
            final aperto = math.sin((t / .1).clamp(0.0, 1.0) * math.pi);
            final vira = _abreLombada.transform(
              ((t - .34) / .62).clamp(0.0, 1.0),
            );
            final some = ((t - .9) / .1).clamp(0.0, 1.0);
            final rect = Rect.lerp(
              widget.de,
              ate,
              voo,
            )!.shift(Offset(0, -math.sin(voo * math.pi) * arco));
            return Opacity(
              opacity: 1 - some,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(
                      color: const Color(0xFF120E16).withValues(alpha: voo),
                    ),
                  ),
                  if (vira > 0)
                    Positioned.fromRect(
                      rect: ate,
                      child: FutureBuilder(
                        future: widget.pagina,
                        builder: (context, feito) => feito.data == null
                            ? RawImage(
                                image: widget.imagem,
                                fit: BoxFit.contain,
                              )
                            : Image.file(
                                feito.data!,
                                fit: BoxFit.contain,
                                cacheWidth: (ate.width * _densidade(context))
                                    .ceil(),
                              ),
                      ),
                    ),
                  Positioned.fromRect(
                    rect: rect,
                    child: Transform.rotate(
                      angle: math.sin(voo * math.pi) * -.09,
                      child: Transform.scale(
                        scale: 1 - .06 * aperto,
                        child: CustomPaint(
                          painter: _PintaFolha(widget.imagem, vira),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A capa virando na lombada, como malha: a ponta solta atrasa e o verso é
/// papel. [t] de 0 (fechada) a 1 (virada).
class _PintaFolha extends CustomPainter {
  const _PintaFolha(this.imagem, this.t);

  final ui.Image imagem;
  final double t;

  static const _nx = 24, _ny = 16;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    if (t <= 0) {
      canvas
        ..drawRect(r.shift(const Offset(6, 8)), Paint()..color = Gibi.tinta)
        ..drawImageRect(
          imagem,
          Offset.zero & Size(imagem.width.toDouble(), imagem.height.toDouble()),
          r,
          Paint()..filterQuality = FilterQuality.medium,
        );
      canvas.drawRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Gibi.tinta,
      );
      return;
    }
    final fi = t * math.pi * .985;
    final total = (_nx + 1) * (_ny + 1);
    final pontos = Float32List(total * 2), uv = Float32List(total * 2);
    final luz = Int32List(total);
    final verso = List.filled(_nx + 1, false);
    final centro = s.height / 2, distancia = 2.6 * s.longestSide;
    for (var i = 0; i <= _nx; i++) {
      final u = i / _nx;
      final a = fi - .55 * u * math.sin(fi);
      final x = u * s.width;
      final z = x * math.sin(a);
      final escala = distancia / (distancia - z);
      verso[i] = math.cos(a) < 0;
      final sombra = (255 * (1 - .42 * math.sin(a) * math.sin(a))).round();
      for (var j = 0; j <= _ny; j++) {
        final k = i * (_ny + 1) + j;
        final y = j / _ny * s.height;
        pontos[k * 2] = x * math.cos(a) * escala;
        pontos[k * 2 + 1] = centro + (y - centro) * escala;
        uv[k * 2] = u * imagem.width;
        uv[k * 2 + 1] = j / _ny * imagem.height;
        luz[k] = 0xFF000000 | sombra << 16 | sombra << 8 | sombra;
      }
    }
    // Ordem do pintor: depois dos 90 graus a ponta fica atrás.
    final frente = <int>[], costas = <int>[];
    final colunas = [for (var i = 0; i < _nx; i++) i];
    for (final i in fi > math.pi / 2 ? colunas.reversed : colunas) {
      for (var j = 0; j < _ny; j++) {
        final a = i * (_ny + 1) + j, b = a + _ny + 1;
        (verso[i] ? costas : frente).addAll([a, b, a + 1, a + 1, b, b + 1]);
      }
    }
    void malha(List<int> indices, Paint pincel, {required bool arte}) {
      if (indices.isEmpty) return;
      final v = ui.Vertices.raw(
        VertexMode.triangles,
        pontos,
        textureCoordinates: arte ? uv : null,
        colors: luz,
        indices: Uint16List.fromList(indices),
      );
      canvas.drawVertices(v, BlendMode.modulate, pincel);
      v.dispose();
    }

    final shader = ui.ImageShader(
      imagem,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.medium,
    );
    malha(frente, Paint()..shader = shader, arte: true);
    malha(costas, Paint()..color = Gibi.creme, arte: false);
    malha(
      costas,
      Paint()
        ..shader = shader
        ..color = const Color(0x29000000),
      arte: true,
    );
    shader.dispose();
  }

  @override
  bool shouldRepaint(_PintaFolha a) => a.t != t || a.imagem != imagem;
}

// Fim de edição.

void _fimDeEdicao(
  OverlayState sobre,
  Controle c,
  Obra obra, {
  bool parado = false,
}) {
  final edicoes = c.series.values.firstWhere(
    (l) => l.any((o) => o.path == obra.path),
    orElse: () => const [],
  );
  final proxima = edicoes
      .skip(edicoes.indexWhere((o) => o.path == obra.path) + 1)
      .firstOrNull;
  late final OverlayEntry entrada;
  var fechado = false;
  void fechar([Obra? abrir]) {
    if (fechado) return;
    fechado = true;
    entrada
      ..remove()
      ..dispose();
    if (abrir != null && sobre.mounted) {
      unawaited(_abrirEdicao(sobre.context, c, abrir, null, camada: sobre));
    }
  }

  entrada = OverlayEntry(
    builder: (context) =>
        Positioned.fill(child: _Fim(c, obra, proxima, fechar, parado: parado)),
  );
  sobre.insert(entrada);
  HapticFeedback.mediumImpact();
}

/// "FIM!", a capa lida com o carimbo e a próxima chegando.
class _Fim extends StatefulWidget {
  const _Fim(
    this.c,
    this.obra,
    this.proxima,
    this.fechar, {
    required this.parado,
  });

  final Controle c;
  final Obra obra;
  final Obra? proxima;
  final void Function([Obra?]) fechar;
  final bool parado;

  @override
  State<_Fim> createState() => _FimState();
}

class _FimState extends State<_Fim> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
    value: widget.parado ? 1 : 0,
  );

  @override
  void initState() {
    super.initState();
    if (!widget.parado) _t.forward();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Animation<double> _trecho(int de, int ate, [Curve curva = _sai]) =>
      CurvedAnimation(
        parent: _t,
        curve: Interval(de / 2000, ate / 2000, curve: curva),
      );

  @override
  Widget build(BuildContext context) {
    final proxima = widget.proxima;
    final queda = _trecho(760, 930, Curves.easeInQuad);
    final grito = _trecho(180, 900, Curves.linear);
    final lida = Column(
      children: [
        Expanded(
          child: ScaleTransition(
            scale: _trecho(260, 740, _pula),
            child: Stack(
              alignment: Alignment.center,
              children: [
                _CapaGibi(
                  widget.c,
                  widget.obra,
                  giro: -.05,
                  alinha: Alignment.center,
                  aoTocar: widget.fechar,
                  aoSegurar: () {},
                ),
                FadeTransition(
                  opacity: _trecho(760, 800),
                  child: ScaleTransition(
                    scale: Tween(begin: 3.0, end: 1.0).animate(queda),
                    child: IgnorePointer(
                      child: FittedBox(
                        child: _Carimbo(tr('LIDA'), tamanho: 44),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    final conteudo = Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Flexible(
            flex: 3,
            child: ScaleTransition(
              scale: _trecho(150, 610, _pula),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: CustomPaint(
                  painter: const _PintaEstouro(
                    cor: Gibi.vermelho,
                    miolo: Gibi.amarelo,
                    tinta: Gibi.tinta,
                    pontas: 16,
                    semente: 6,
                  ),
                  child: Semantics(
                    label: tr('Fim de {0}', [widget.obra.nome.titulo]),
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _PintaOnomatopeia(
                        tr('FIM!'),
                        t: widget.parado ? null : grito,
                        cor: Gibi.creme,
                        tamanho: 92,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            flex: 5,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Row(
                children: [
                  Expanded(child: lida),
                  if (proxima != null) ...[
                    const SizedBox(width: 26),
                    Expanded(
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(3, 0),
                          end: Offset.zero,
                        ).animate(_trecho(980, 1600, _voa)),
                        child: _CapaGibi(
                          widget.c,
                          proxima,
                          giro: .04,
                          alinha: Alignment.center,
                          aoTocar: () => widget.fechar(proxima),
                          aoSegurar: () {},
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          ScaleTransition(
            alignment: Alignment.bottomLeft,
            scale: _trecho(1350, 1870, _pula),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              children: [
                if (proxima != null)
                  _Balao(
                    proxima.nome.numero == null
                        ? tr('Ler a próxima')
                        : tr('Ler a {0}', [proxima.nome.numero]),
                    () => widget.fechar(proxima),
                    cor: Gibi.amarelo,
                    tamanho: 20,
                  ),
                _Balao(
                  proxima == null
                      ? tr('Acabou, por enquanto...')
                      : tr('Depois'),
                  widget.fechar,
                  cor: Gibi.creme,
                  rabicho: _Rabicho.baixoDireita,
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.fechar,
      },
      child: Focus(
        autofocus: true,
        child: GestureDetector(
          // Um toque pula para o fim; outro, fora dos botões, fecha.
          onTap: () => _t.isAnimating ? _t.value = 1 : widget.fechar(),
          child: AnimatedBuilder(
            animation: _t,
            child: Material(
              color: Gibi.azul,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Os raios são pintados uma vez; só o giro anima.
                  RotationTransition(
                    turns: Tween(
                      begin: 0.0,
                      end: 40 / 360,
                    ).animate(_trecho(0, 2000)),
                    child: const RepaintBoundary(
                      child: CustomPaint(
                        painter: _PintaRaios(Color(0x24FFF6E2)),
                      ),
                    ),
                  ),
                  SafeArea(child: conteudo),
                ],
              ),
            ),
            builder: (context, child) {
              final abre = _trecho(0, 420, _corta).value;
              return ClipPath(
                clipper: _Circulo(abre),
                clipBehavior: abre >= 1 ? Clip.none : Clip.antiAlias,
                child: child,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Circulo extends CustomClipper<Path> {
  const _Circulo(this.t);

  final double t;

  @override
  Path getClip(Size s) => Path()
    ..addOval(
      Rect.fromCircle(
        center: s.center(Offset.zero),
        radius: Offset(s.width, s.height).distance / 2 * t,
      ),
    );

  @override
  bool shouldReclip(_Circulo a) => a.t != t;
}
