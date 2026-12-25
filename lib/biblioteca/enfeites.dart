import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../acervo/acervo.dart';
import '../aparencia.dart';
import '../tema.dart';
import '../estilos/textos.dart';

/// O que fica atrás de tudo: a escolha "Fundo" da Aparência.
class FundoDoApp extends StatefulWidget {
  const FundoDoApp({
    super.key,
    required this.aparencia,
    required this.tintas,
    required this.capas,
  });

  final Aparencia aparencia;

  /// Cores tiradas das capas e os arquivos delas, para o mosaico.
  final List<Color> tintas;
  final List<File> capas;

  @override
  State<FundoDoApp> createState() => _FundoDoAppState();
}

class _FundoDoAppState extends State<FundoDoApp>
    with SingleTickerProviderStateMixin {
  late final _deriva = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );

  @override
  void dispose() {
    _deriva.dispose();
    super.dispose();
  }

  static const _forcas = {
    'cores': .34,
    'reticula': .22,
    'quadros': .12,
    'velocidade': .08,
    'mosaico': .26,
    'foto': .34,
  };

  @override
  Widget build(BuildContext context) {
    final a = widget.aparencia;
    final cores = Theme.of(context).colorScheme;
    final tipo = a.texto('fundo');
    final mexe = a.ligado('mexe') && !MediaQuery.disableAnimationsOf(context);
    if (mexe && !_deriva.isAnimating) {
      _deriva.repeat(reverse: true);
    } else if (!mexe && _deriva.isAnimating) {
      _deriva.stop();
    }
    if (tipo == 'liso') return ColoredBox(color: cores.surface);
    final forca = (_forcas[tipo] ?? 0) * a.valor('forca') / 100;
    final desfoque = a.valor('desfoque');
    final escuro =
        a.valor('escurecer') /
        100 *
        (cores.brightness == Brightness.light ? .3 : 1);
    final foto = a.texto('foto');
    Widget desenho = switch (tipo) {
      'mosaico' when widget.capas.isNotEmpty => GridView.builder(
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 170,
          childAspectRatio: 2 / 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: 60,
        itemBuilder: (_, i) => Image.file(
          widget.capas[i % widget.capas.length],
          fit: BoxFit.cover,
          cacheWidth: 200,
          // Opacidade na própria imagem: sem camada do tamanho da tela.
          opacity: AlwaysStoppedAnimation(forca),
        ),
      ),
      'foto' when foto.isNotEmpty => Image.file(
        File(foto),
        fit: BoxFit.cover,
        // Foto de celular decodificada inteira passava de 100 MB.
        cacheWidth:
            (MediaQuery.sizeOf(context).width *
                    MediaQuery.devicePixelRatioOf(context))
                .round(),
        opacity: AlwaysStoppedAnimation(forca),
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
      _ => CustomPaint(
        painter: _Fundo(tipo, forca, widget.tintas, cores),
        child: const SizedBox.expand(),
      ),
    };
    if (desfoque > 0) {
      desenho = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(
          sigmaX: desfoque / 2,
          sigmaY: desfoque / 2,
        ),
        child: desenho,
      );
    }
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ColoredBox(
          color: cores.surface,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _deriva,
                  builder: (context, child) {
                    final t = Curves.easeInOut.transform(_deriva.value);
                    return Transform.translate(
                      offset: Offset(32 * t, -24 * t),
                      child: Transform.scale(
                        scale: 1.04 + .04 * t,
                        child: child,
                      ),
                    );
                  },
                  child: desenho,
                ),
              ),
              if (escuro > 0)
                ColoredBox(color: Color.fromRGBO(0, 0, 0, escuro)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Fundo extends CustomPainter {
  _Fundo(this.tipo, this.forca, this.tintas, this.cores);

  final String tipo;
  final double forca;
  final List<Color> tintas;
  final ColorScheme cores;

  @override
  void paint(Canvas canvas, Size size) {
    switch (tipo) {
      case 'cores':
        // Manchas largas nos cantos, com as cores das capas.
        const onde = [
          Offset(.12, .1),
          Offset(.9, .12),
          Offset(.8, .9),
          Offset(.15, .95),
        ];
        if (tintas.isEmpty) return;
        for (var i = 0; i < 4; i++) {
          final c = tintas[i % tintas.length];
          final centro = onde[i].scale(size.width, size.height);
          canvas.drawRect(
            Offset.zero & size,
            Paint()
              ..shader = ui.Gradient.radial(centro, size.longestSide * .5, [
                c.withValues(alpha: forca),
                c.withValues(alpha: 0),
              ]),
          );
        }
      case 'reticula':
        final pontos = _Pontos();
        for (var y = 8.0; y < size.height; y += 14) {
          for (var x = 8.0; x < size.width; x += 14) {
            // Cresce nos cantos e some no meio, para o texto respirar.
            final t = (x / size.width + y / size.height) / 2;
            final m = ((t - .5).abs() * 2 - .15).clamp(0.0, 1.0);
            if (m > 0) pontos.por(x, y, 4 * m);
          }
        }
        pontos.pintar(canvas, cores.primary.withValues(alpha: forca));
      case 'quadros':
        final traco = Paint()
          ..color = cores.onSurface.withValues(alpha: forca)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5;
        const quadros = [
          Rect.fromLTWH(10, 10, 300, 190),
          Rect.fromLTWH(326, 10, 184, 190),
          Rect.fromLTWH(10, 216, 150, 294),
          Rect.fromLTWH(176, 216, 334, 130),
          Rect.fromLTWH(176, 362, 160, 148),
          Rect.fromLTWH(352, 362, 158, 148),
        ];
        for (var y = 0.0; y < size.height; y += 520) {
          for (var x = 0.0; x < size.width; x += 520) {
            for (final q in quadros) {
              canvas.drawRect(q.shift(Offset(x, y)), traco);
            }
          }
        }
      case 'velocidade':
        final centro = Offset(size.width * .78, size.height * .3);
        final raio = size.longestSide * 1.5;
        final tinta = Paint()
          ..shader = ui.Gradient.radial(
            centro,
            size.longestSide * .7,
            [
              cores.onSurface.withValues(alpha: 0),
              cores.onSurface.withValues(alpha: forca),
            ],
            const [.12, 1],
          );
        for (var g = 0.0; g < 360; g += 4) {
          final a = g * math.pi / 180, b = (g + .6) * math.pi / 180;
          canvas.drawPath(
            Path()
              ..moveTo(centro.dx, centro.dy)
              ..lineTo(
                centro.dx + math.cos(a) * raio,
                centro.dy + math.sin(a) * raio,
              )
              ..lineTo(
                centro.dx + math.cos(b) * raio,
                centro.dy + math.sin(b) * raio,
              )
              ..close(),
            tinta,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_Fundo a) {
    if (a.tipo != tipo || a.forca != forca || a.cores != cores) return true;
    if (a.tintas.length != tintas.length) return true;
    for (var i = 0; i < tintas.length; i++) {
      if (a.tintas[i] != tintas[i]) return true;
    }
    return false;
  }
}

/// Milhares de pontos num desenho só: um carimbo redondo repetido. Um
/// `drawCircle` por ponto custava dezenas de milissegundos por quadro em tela
/// grande.
class _Pontos {
  static const _raio = 8.0, _lado = 18;
  static ui.Image? _carimbo;

  final _onde = <double>[];

  void por(double x, double y, double raio) {
    final escala = raio / _raio;
    _onde
      ..add(escala)
      ..add(0)
      ..add(x - escala * _lado / 2)
      ..add(y - escala * _lado / 2);
  }

  void pintar(Canvas canvas, Color cor) {
    if (_onde.isEmpty) return;
    final carimbo = _carimbo ??= () {
      final gravador = ui.PictureRecorder();
      Canvas(gravador).drawCircle(
        const Offset(_lado / 2, _lado / 2),
        _raio,
        Paint()..color = const Color(0xFFFFFFFF),
      );
      final desenho = gravador.endRecording();
      final imagem = desenho.toImageSync(_lado, _lado);
      desenho.dispose();
      return imagem;
    }();
    final quantos = _onde.length ~/ 4;
    final recortes = Float32List(quantos * 4);
    for (var i = 0; i < quantos; i++) {
      recortes[i * 4 + 2] = _lado.toDouble();
      recortes[i * 4 + 3] = _lado.toDouble();
    }
    canvas.drawRawAtlas(
      carimbo,
      Float32List.fromList(_onde),
      recortes,
      null,
      null,
      null,
      Paint()
        ..filterQuality = FilterQuality.low
        ..colorFilter = ColorFilter.mode(cor, BlendMode.srcIn),
    );
  }
}

/// Retícula de impressão do destaque: pontos que engrossam para a direita (de
/// cima para baixo, no telefone).
class Reticula extends CustomPainter {
  const Reticula({this.deCima = false});

  final bool deCima;

  @override
  void paint(Canvas canvas, Size size) {
    final pontos = _Pontos();
    for (var y = 5.5; y < size.height; y += 11) {
      for (var x = 5.5; x < size.width; x += 11) {
        final t = deCima
            ? 1 - (y / size.height) / .6
            : ((x / size.width - .42 + (y / size.height - .5) * .12) / .58);
        if (t > 0) pontos.por(x, y, 2.6 * t.clamp(0.0, 1.0));
      }
    }
    pontos.pintar(canvas, const Color(0x2EFFFFFF));
  }

  @override
  bool shouldRepaint(Reticula a) => a.deCima != deCima;
}

/// Um tique por página; lidas em branco, a atual mais alta.
class Tiques extends CustomPainter {
  Tiques(this.pagina, this.total);

  final int pagina;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    // Edição muito longa vira uma barra contínua.
    final vao = total > 90 ? 0.0 : 2.0;
    final largura = (size.width - vao * (total - 1)) / total;
    for (var i = 0; i < total; i++) {
      final alto = i == pagina ? size.height : 11.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            i * (largura + vao),
            size.height - alto,
            math.max(largura, 1),
            alto,
          ),
          const Radius.circular(1),
        ),
        Paint()..color = Color(i <= pagina ? 0xFFFFFFFF : 0x47FFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(Tiques a) => a.pagina != pagina || a.total != total;
}

/// A página onde a pessoa parou, como um quadro de gibi inclinado.
class QuadroDaPagina extends StatefulWidget {
  const QuadroDaPagina({
    super.key,
    required this.carregar,
    required this.pagina,
    required this.aoTocar,
    this.largura = 270,
    this.altura = 340,
    this.torto = true,
    this.redondo = false,
  });

  final Future<File?> Function() carregar;
  final int pagina;
  final VoidCallback aoTocar;
  final double largura;
  final double altura;
  final bool torto;
  final bool redondo;

  @override
  State<QuadroDaPagina> createState() => _QuadroDaPaginaState();
}

class _QuadroDaPaginaState extends State<QuadroDaPagina> {
  // A chave muda com a obra e a página; reconstruir não entra de novo na fila.
  late final _arquivo = widget.carregar();
  bool _sobre = false;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _arquivo,
      builder: (context, feito) {
        final arquivo = feito.data;
        if (arquivo == null) return SizedBox(width: widget.largura);
        return Semantics(
          button: true,
          label: tr('Continuar na página {0}', [widget.pagina + 1]),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _sobre = true),
            onExit: (_) => setState(() => _sobre = false),
            child: GestureDetector(
              onTap: widget.aoTocar,
              child: AnimatedRotation(
                turns: widget.torto && !_sobre ? 2.2 / 360 : 0,
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                child: Container(
                  width: widget.largura,
                  height: widget.altura,
                  padding: EdgeInsets.all(widget.redondo ? 0 : 8),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF),
                    borderRadius: widget.redondo
                        ? BorderRadius.circular(14)
                        : null,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x99000000),
                        offset: Offset(0, 22),
                        blurRadius: 40,
                        spreadRadius: -12,
                      ),
                    ],
                  ),
                  child: Image.file(
                    arquivo,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -.6),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Uma edição na prateleira.
class NaPrateleira {
  const NaPrateleira({
    required this.serie,
    this.numero,
    this.obra,
    this.lida = false,
    this.andando = false,
  });

  final String serie;
  final int? numero;

  /// Nula: falta no acervo.
  final Obra? obra;
  final bool lida;
  final bool andando;
}

/// Lombadas em pé sobre a tábua; um toque puxa, o outro lê.
class Prateleira extends StatefulWidget {
  const Prateleira({
    super.key,
    required this.acervo,
    required this.itens,
    required this.puxada,
    required this.aoPuxar,
    required this.aoLer,
    required this.material,
    this.alta,
  });

  final Acervo acervo;
  final List<NaPrateleira> itens;
  final String? puxada;
  final void Function(Obra) aoPuxar;
  final void Function(Obra, BuildContext) aoLer;

  /// liso, madeira, metal ou nenhum.
  final String material;

  /// Altura da prateleira; nula acompanha a altura da janela.
  final double? alta;

  @override
  State<Prateleira> createState() => _PrateleiraState();
}

class _PrateleiraState extends State<Prateleira> {
  final _rolagem = ScrollController();

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    // Em tela grande a lombada cresce junto, até 400 pontos.
    final lombada = widget.alta == null
        ? (MediaQuery.sizeOf(context).height * .27).clamp(262.0, 400.0)
        : widget.alta! - 34;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                cores.onSurface.withValues(alpha: 0),
                cores.onSurface.withValues(alpha: .08),
              ],
              stops: const [.5, 1],
            ),
          ),
          child: SizedBox(
            height: lombada + 34,
            // Só o que está à vista é montado: séries longas não pesam.
            child: ListView.builder(
              controller: _rolagem,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: widget.itens.length,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.only(right: 3),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: _lombada(context, widget.itens[i], lombada),
                ),
              ),
            ),
          ),
        ),
        CustomPaint(
          size: const Size.fromHeight(20),
          painter: _Tabua(widget.material, cores),
        ),
      ],
    );
  }

  Widget _lombada(BuildContext context, NaPrateleira item, double alta) {
    final cores = Theme.of(context).colorScheme;
    final obra = item.obra;
    if (obra == null) {
      return Semantics(
        label: tr('Falta o número {0}', [item.numero]),
        child: CustomPaint(
          painter: _Vaga(cores.onSurface.withValues(alpha: .45)),
          child: SizedBox(
            width: _Lombada.largura(alta),
            height: alta,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  '${item.numero}',
                  textScaler: TextScaler.noScaling,
                  style: numeral(17).copyWith(color: cores.onSurfaceVariant),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Builder(
      builder: (origem) => _Lombada(
        key: ValueKey(obra.path),
        acervo: widget.acervo,
        item: item,
        alta: alta,
        puxada: widget.puxada == obra.path,
        aoTocar: () => widget.puxada == obra.path
            ? widget.aoLer(obra, origem)
            : widget.aoPuxar(obra),
      ),
    );
  }
}

class _Lombada extends StatefulWidget {
  const _Lombada({
    super.key,
    required this.acervo,
    required this.item,
    required this.alta,
    required this.puxada,
    required this.aoTocar,
  });

  static double largura(double alta) => (alta * .24).roundToDouble();

  final Acervo acervo;
  final NaPrateleira item;
  final double alta;
  final bool puxada;
  final VoidCallback aoTocar;

  @override
  State<_Lombada> createState() => _LombadaState();
}

class _LombadaState extends State<_Lombada> {
  bool _sobre = false;
  late final void Function() _sair;

  @override
  void initState() {
    super.initState();
    _sair = widget.acervo.querer(widget.item.obra!);
  }

  @override
  void dispose() {
    _sair();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final obra = item.obra!;
    final puxada = widget.puxada;
    final parado = MediaQuery.disableAnimationsOf(context);
    final dura = Duration(milliseconds: parado ? 0 : 400);
    const curva = Cubic(.16, 1, .3, 1);
    final sobe = puxada ? 10.0 : (_sobre ? 12.0 : 0.0);
    final verbo = item.andando ? tr('Continuar') : tr('Ler');
    const branco = Color(0xFFFFFFFF);
    const tintaPreta = Color(0xFF141416);
    final alta = widget.alta;
    // Medidas desenhadas para uma lombada de 262 pontos.
    final k = alta / 262;
    final fina = _Lombada.largura(alta);
    // Aberta, a capa inteira na proporção de revista.
    final aberta = (alta * 2 / 3).roundToDouble();
    // A arte inteira cabe na largura da lombada, acima do número.
    final pe = 44 * k;
    final arteAlta = (fina - 6) * 1.5;
    final decodificar = (aberta * MediaQuery.devicePixelRatioOf(context))
        .round();
    return Semantics(
      button: true,
      selected: puxada,
      label:
          '${obra.nome.titulo}, ${puxada ? tr('toque para {0}', [verbo.toLowerCase()]) : tr('toque para puxar')}',
      child: InkWell(
        onTap: widget.aoTocar,
        onHover: (v) => setState(() => _sobre = v),
        onFocusChange: (v) => setState(() => _sobre = v),
        child: FutureBuilder(
          future: widget.acervo.capa(obra, descartavel: true),
          builder: (context, feito) {
            final tinta = feito.data?.cor ?? Acervo.corSemCapa;
            final arte = feito.data?.arquivo;
            return AnimatedContainer(
              duration: dura,
              curve: curva,
              width: puxada ? aberta : fina,
              height: alta,
              transform: Matrix4.translationValues(0, -sobe, 0),
              // Recorte só na capa aberta: um por lombada pesava o quadro.
              clipBehavior: puxada ? Clip.antiAlias : Clip.none,
              decoration: BoxDecoration(
                color: tinta,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(3),
                  bottom: Radius.circular(1),
                ),
                boxShadow: puxada
                    ? const [
                        BoxShadow(
                          color: Color(0x80000000),
                          offset: Offset(0, 18),
                          blurRadius: 26,
                          spreadRadius: -8,
                        ),
                      ]
                    : null,
              ),
              child: ExcludeSemantics(
                child: Stack(
                  children: [
                    // Volume da lombada.
                    const Positioned.fill(
                      child: CustomPaint(painter: _Volume()),
                    ),
                    if (arte != null)
                      Positioned(
                        left: puxada ? 0 : 3,
                        right: puxada ? 0 : 3,
                        top: puxada ? 0 : null,
                        bottom: puxada ? 0 : pe + 3,
                        height: puxada ? null : arteAlta,
                        // Nunca cortada: inteira, na proporção dela.
                        child: Image.file(
                          arte,
                          fit: BoxFit.contain,
                          cacheWidth: decodificar,
                          filterQuality: FilterQuality.medium,
                          alignment: puxada
                              ? Alignment.center
                              : Alignment.bottomCenter,
                        ),
                      ),
                    if (!puxada) ...[
                      Positioned(
                        top: 10 * k,
                        left: 0,
                        right: 0,
                        height: alta - pe - arteAlta - 20 * k,
                        child: Center(
                          child: RotatedBox(
                            quarterTurns: 1,
                            child: SizedBox(
                              width: alta - pe - arteAlta - 20 * k,
                              child: Text(
                                item.serie.replaceAll(RegExp(r' *\(.*\)'), ''),
                                // Lombada larga cabe o nome em duas linhas.
                                maxLines: fina >= 70 ? 2 : 1,
                                overflow: TextOverflow.ellipsis,
                                textScaler: TextScaler.noScaling,
                                style: numeral(14 * k).copyWith(color: branco),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: pe,
                        child: ColoredBox(
                          color: item.lida ? branco : const Color(0x33000000),
                          child: Center(
                            child: Text(
                              '${item.numero ?? ''}',
                              textScaler: TextScaler.noScaling,
                              style:
                                  numeral(
                                    ((item.numero ?? 0) > 999 ? 19 : 22) * k,
                                  ).copyWith(
                                    color: item.lida ? tintaPreta : branco,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ] else
                      Positioned(
                        left: 8,
                        right: 8,
                        bottom: 10,
                        height: 36,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: branco,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              verbo,
                              overflow: TextOverflow.clip,
                              softWrap: false,
                              textScaler: TextScaler.noScaling,
                              style: letra(13, 750).copyWith(color: tintaPreta),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Luz e sombra da lombada, num degradê desenhado uma vez só e esticado: um
/// degradê novo por lombada a cada quadro era caro na estante cheia.
class _Volume extends CustomPainter {
  const _Volume();

  static ui.Image? _degrade;

  @override
  void paint(Canvas canvas, Size size) {
    final degrade = _degrade ??= () {
      final gravador = ui.PictureRecorder();
      Canvas(gravador).drawRect(
        const Rect.fromLTWH(0, 0, 128, 4),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            const Offset(128, 0),
            const [
              Color(0x6B000000),
              Color(0x30FFFFFF),
              Color(0x00000000),
              Color(0x47000000),
            ],
            const [0, .18, .46, 1],
          ),
      );
      final desenho = gravador.endRecording();
      final imagem = desenho.toImageSync(128, 4);
      desenho.dispose();
      return imagem;
    }();
    canvas.drawImageRect(
      degrade,
      const Rect.fromLTWH(0, 1, 128, 2),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_Volume antigo) => false;
}

/// Contorno tracejado, aberto embaixo, de uma vaga na prateleira.
class _Vaga extends CustomPainter {
  _Vaga(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final traco = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final forma = Path()
      ..moveTo(.75, size.height)
      ..lineTo(.75, 3)
      ..lineTo(size.width - .75, 3)
      ..lineTo(size.width - .75, size.height);
    for (final trecho in forma.computeMetrics()) {
      for (var d = 0.0; d < trecho.length; d += 8) {
        canvas.drawPath(trecho.extractPath(d, d + 4), traco);
      }
    }
  }

  @override
  bool shouldRepaint(_Vaga a) => a.cor != cor;
}

/// Tábua de 20: pintada, de madeira, de metal ou uma linha.
class _Tabua extends CustomPainter {
  _Tabua(this.material, this.cores);

  final String material;
  final ColorScheme cores;

  @override
  void paint(Canvas canvas, Size size) {
    if (material == 'nenhum') {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, 1.5),
        Paint()..color = cores.onSurface.withValues(alpha: .2),
      );
      return;
    }
    final (alto, filete, baixo) = switch (material) {
      'madeira' => (
        const Color(0xFFB98A5A),
        const Color(0xFF5E3C1F),
        const Color(0xFF8A5F38),
      ),
      'metal' => (
        const Color(0xFFEEF1F5),
        const Color(0xFF6D7582),
        const Color(0xFFA5ADBA),
      ),
      _ => (
        const Color(0xFFD5D3CF),
        const Color(0xFFA8A59F),
        const Color(0xFFB9B6B0),
      ),
    };
    final tudo = Offset.zero & size;
    canvas
      ..drawShadow(
        Path()..addRect(tudo.deflate(2)),
        const Color(0xFF000000),
        8,
        false,
      )
      ..drawRect(tudo, Paint()..color = baixo)
      ..drawRect(Rect.fromLTWH(0, 0, size.width, 7), Paint()..color = alto)
      ..drawRect(Rect.fromLTWH(0, 7, size.width, 1), Paint()..color = filete);
    if (material == 'madeira') {
      // Veios corridos, em comprimentos desencontrados.
      canvas
        ..save()
        ..clipRect(tudo);
      final sorte = math.Random(3);
      final veio = Paint()..color = const Color(0x333C1E08);
      for (var y = 2.0; y < size.height; y += 3.5) {
        var x = -sorte.nextDouble() * 120;
        while (x < size.width) {
          final w = 40 + sorte.nextDouble() * 160;
          canvas.drawRect(Rect.fromLTWH(x, y, w, 1), veio);
          x += w + 12 + sorte.nextDouble() * 40;
        }
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Tabua a) => a.material != material || a.cores != cores;
}
