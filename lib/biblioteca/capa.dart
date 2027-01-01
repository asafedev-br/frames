import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../acervo/acervo.dart';
import '../aparencia.dart';
import '../tema.dart';
import '../estilos/textos.dart';

/// Como o papel da capa é impresso: escolhas da Aparência.
class Impressao {
  const Impressao({this.papel = 'brilho', this.raio = 4, this.gibi = false});

  /// brilho, fosco, jornal ou liso.
  final String papel;
  final double raio;
  final bool gibi;

  /// Sem [ComAparencia] (testes soltos) vale a de fábrica.
  static Impressao de(BuildContext context) {
    final fixa = context.dependOnInheritedWidgetOfExactType<ComImpressao>();
    if (fixa != null) return fixa.impressao;
    final a = context
        .dependOnInheritedWidgetOfExactType<ComAparencia>()
        ?.notifier;
    if (a == null) return const Impressao();
    return Impressao(
      papel: a.texto('papel'),
      raio: a.valor('raio'),
      gibi: a.jeito == Jeito.quadrinhos,
    );
  }
}

/// Um tema com acabamento próprio (iOS, Pixel Style) fixa o das capas dele.
class ComImpressao extends InheritedWidget {
  const ComImpressao({
    super.key,
    required this.impressao,
    required super.child,
  });

  final Impressao impressao;

  @override
  bool updateShouldNotify(ComImpressao antes) =>
      antes.impressao.raio != impressao.raio ||
      antes.impressao.papel != impressao.papel;
}

/// A capa como revista impressa: arte inteira na própria proporção, maço de
/// folhas no corte, dobra com brilho, grampos e sombra no pé. A caixa só
/// alinha pela base; a arte nunca é cortada.
class Capa extends StatelessWidget {
  const Capa(
    this.acervo,
    this.obra, {
    super.key,
    this.pilha = false,
    this.lida = false,
  });

  final Acervo acervo;
  final Obra obra;

  /// Série com várias edições: aparece o maço de revistas atrás.
  final bool pilha;
  final bool lida;

  @override
  Widget build(BuildContext context) {
    final densidade = MediaQuery.devicePixelRatioOf(context);
    return _NaTela(
      key: ValueKey(obra.path),
      acervo: acervo,
      obra: obra,
      child: _desenho(densidade),
    );
  }

  Widget _desenho(double densidade) {
    return LayoutBuilder(
      builder: (context, limites) {
        final pixels = limites.maxWidth.isFinite
            ? limites.maxWidth * densidade
            : 0.0;
        // Decodifica no tamanho em que aparece (em degraus, para uma janela
        // mudando de tamanho não redecodificar a cada ponto).
        final decodificar = pixels > 0 ? (pixels / 32).ceil() * 32 : null;
        if (pixels <= 520) return _feita(context, false, null, decodificar);
        // Grande: a pequena segura o lugar até a nítida ficar pronta.
        return _feita(context, true, acervo.capaJa(obra), decodificar);
      },
    );
  }

  Widget _feita(
    BuildContext context,
    bool grande,
    CapaPronta? reserva,
    int? decodificar,
  ) {
    final impressao = Impressao.de(context);
    return FutureBuilder(
      key: ValueKey((obra.path, grande)),
      future: acervo.capa(obra, grande: grande, descartavel: true),
      initialData: acervo.capaJa(obra, grande: grande),
      builder: (context, feito) {
        final pronta = feito.data;
        final arquivo = pronta?.arquivo ?? reserva?.arquivo;
        Widget prova() => AspectRatio(
          aspectRatio: 2 / 3,
          child: _semArte(context, falhou: pronta != null && arquivo == null),
        );
        Widget imagem(File de, Widget Function() enquanto) => Image.file(
          de,
          fit: BoxFit.contain,
          cacheWidth: decodificar,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          semanticLabel: tr('Capa de {0}', [obra.nome.titulo]),
          // Guarda o lugar até a imagem decodificar.
          frameBuilder: (context, child, quadro, sincrono) =>
              quadro == null && !sincrono ? enquanto() : child,
        );
        final antes = reserva?.arquivo;
        return Align(
          alignment: Alignment.bottomCenter,
          child: ObjetoImpresso(
            impressao: impressao,
            pilha: pilha,
            lida: lida,
            favorita: !pilha && acervo.favorita(obra),
            child: arquivo == null
                ? prova()
                : imagem(
                    arquivo,
                    antes == null || antes.path == arquivo.path
                        ? prova
                        : () => imagem(antes, prova),
                  ),
          ),
        );
      },
    );
  }

  /// Como uma prova de gráfica: cor neutra com nome e número.
  Widget _semArte(BuildContext context, {required bool falhou}) {
    final cores = Theme.of(context).colorScheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: SizedBox.expand(
        child: ColoredBox(
          color: Color.alphaBlend(
            cores.onSurface.withValues(alpha: .14),
            cores.surface,
          ),
          // Numa miniatura de lista só cabe o número (ou a inicial).
          child: LayoutBuilder(
            builder: (context, caixa) => caixa.maxHeight < 110
                ? Center(
                    child: FittedBox(
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Text(
                          obra.nome.numero != null
                              ? '${obra.nome.numero}'
                              : obra.nome.serie.characters.take(1).toString(),
                          style: numeral(22).copyWith(
                            color: falhou ? cores.error : cores.onSurface,
                          ),
                        ),
                      ),
                    ),
                  )
                : _nomeENumero(cores, falhou),
          ),
        ),
      ),
    );
  }

  Widget _nomeENumero(ColorScheme cores, bool falhou) => Padding(
    padding: const EdgeInsets.all(8),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            obra.nome.serie,
            textAlign: TextAlign.center,
            overflow: TextOverflow.fade,
            style: letra(12, 700).copyWith(color: cores.onSurface),
          ),
        ),
        if (obra.nome.numero != null)
          Text(
            '${obra.nome.numero}',
            style: numeral(28).copyWith(color: cores.onSurface),
          ),
        if (falhou)
          Text(
            tr('Não abre'),
            style: letra(12, 700).copyWith(color: cores.error),
          ),
      ],
    ),
  );
}

/// Avisa o acervo que a capa desta obra está montada.
/// A arte da capa preenchendo o espaço, cortada onde sobrar, sem papel nem
/// sombra: quem usa dá a moldura.
class CapaCheia extends StatelessWidget {
  const CapaCheia(
    this.acervo,
    this.obra, {
    super.key,
    this.alinhar = Alignment.topCenter,
    this.lapis,
  });

  final Acervo acervo;
  final Obra obra;
  final Alignment alinhar;

  /// Como um esboço a lápis desta cor, ainda sem as cores da arte.
  final Color? lapis;

  @override
  Widget build(BuildContext context) {
    final densidade = MediaQuery.devicePixelRatioOf(context);
    return _NaTela(
      key: ValueKey(obra.path),
      acervo: acervo,
      obra: obra,
      child: LayoutBuilder(
        builder: (context, caixa) {
          final pixels = caixa.maxWidth * densidade;
          final grande = pixels > 520;
          return FutureBuilder(
            key: ValueKey((obra.path, grande)),
            future: acervo.capa(obra, grande: grande, descartavel: true),
            initialData:
                acervo.capaJa(obra, grande: grande) ?? acervo.capaJa(obra),
            builder: (context, feito) {
              final arquivo = feito.data?.arquivo;
              final prova = Capa(acervo, obra)._semArte(
                context,
                falhou:
                    feito.connectionState == ConnectionState.done &&
                    arquivo == null,
              );
              if (arquivo == null) return prova;
              return Image.file(
                arquivo,
                width: caixa.maxWidth,
                height: caixa.maxHeight.isFinite ? caixa.maxHeight : null,
                fit: BoxFit.cover,
                alignment: alinhar,
                color: lapis,
                colorBlendMode: lapis == null ? null : BlendMode.color,
                opacity: lapis == null
                    ? null
                    : const AlwaysStoppedAnimation(.72),
                cacheWidth: (pixels / 32).ceil() * 32,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                semanticLabel: tr('Capa de {0}', [obra.nome.titulo]),
                frameBuilder: (context, child, quadro, sincrono) =>
                    quadro == null && !sincrono ? prova : child,
              );
            },
          );
        },
      ),
    );
  }
}

class _NaTela extends StatefulWidget {
  const _NaTela({
    super.key,
    required this.acervo,
    required this.obra,
    required this.child,
  });

  final Acervo acervo;
  final Obra obra;
  final Widget child;

  @override
  State<_NaTela> createState() => _NaTelaState();
}

class _NaTelaState extends State<_NaTela> {
  late final void Function() _sair;

  @override
  void initState() {
    super.initState();
    _sair = widget.acervo.querer(widget.obra);
  }

  @override
  void dispose() {
    _sair();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// O papel em volta de uma arte qualquer (capa de verdade ou amostra).
class ObjetoImpresso extends StatelessWidget {
  const ObjetoImpresso({
    super.key,
    required this.child,
    this.impressao = const Impressao(),
    this.pilha = false,
    this.lida = false,
    this.favorita = false,
  });

  final Widget child;
  final Impressao impressao;
  final bool pilha;
  final bool lida;
  final bool favorita;

  @override
  Widget build(BuildContext context) {
    final liso = impressao.papel == 'liso';
    final gibi = impressao.gibi;
    final cantos = gibi
        ? BorderRadius.circular(2)
        : BorderRadius.horizontal(
            left: Radius.circular(impressao.raio * .6),
            right: Radius.circular(impressao.raio),
          );
    final arte = switch (impressao.papel) {
      // Papel jornal: tinta menos viva, puxando para o amarelado.
      'jornal' => ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          .87, .14, .02, 0, 6, //
          .06, .88, .02, 0, 4, //
          .05, .10, .74, 0, 0, //
          0, 0, 0, 1, 0,
        ]),
        child: child,
      ),
      _ => child,
    };
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (!liso)
          const Positioned(
            left: 0,
            right: 0,
            bottom: 1,
            height: 14,
            child: CustomPaint(painter: _Pe()),
          ),
        if (pilha)
          const Positioned(
            top: 3,
            bottom: 3,
            left: 8,
            right: -8,
            child: CustomPaint(painter: _Maco()),
          ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: cantos,
              boxShadow: liso
                  ? const [
                      BoxShadow(
                        color: Color(0x66000000),
                        offset: Offset(0, 8),
                        blurRadius: 18,
                        spreadRadius: -8,
                      ),
                    ]
                  : const [
                      // A de baixo primeiro: as folhas do corte vão por cima.
                      BoxShadow(
                        color: Color(0x73000000),
                        offset: Offset(6, 16),
                        blurRadius: 24,
                        spreadRadius: -9,
                      ),
                      BoxShadow(
                        color: Color(0x4D000000),
                        offset: Offset(0, 2),
                        blurRadius: 3,
                      ),
                      BoxShadow(color: Color(0xFFB9B5AB), offset: Offset(4, 2)),
                      BoxShadow(color: Color(0xFFEFECE4), offset: Offset(3, 1)),
                      BoxShadow(color: Color(0xFFC9C5BB), offset: Offset(2, 1)),
                      BoxShadow(color: Color(0xFFF1EEE6), offset: Offset(1, 0)),
                    ],
            ),
          ),
        ),
        ClipRRect(borderRadius: cantos, child: arte),
        if (!liso)
          Positioned.fill(
            child: IgnorePointer(
              child: ClipRRect(
                borderRadius: cantos,
                child: CustomPaint(painter: _Luz(impressao.papel)),
              ),
            ),
          ),
        if (gibi)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: cantos,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.onSurface,
                    width: 3,
                  ),
                ),
              ),
            ),
          ),
        if (lida)
          Positioned.fill(
            child: Align(
              alignment: Alignment.bottomRight,
              child: FractionallySizedBox(
                widthFactor: .2,
                child: Semantics(
                  label: tr('Lida'),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: CustomPaint(
                      painter: _Canto(Theme.of(context).colorScheme.surface),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (favorita)
          const Positioned.fill(
            child: Align(
              alignment: Alignment.bottomLeft,
              child: FractionallySizedBox(
                widthFactor: .24,
                child: AspectRatio(aspectRatio: 1, child: _Estrela()),
              ),
            ),
          ),
      ],
    );
  }
}

/// A estrela das favoritas, com traço escuro para se ler em qualquer arte.
/// Numa miniatura de lista ela seria um borrão: não aparece.
class _Estrela extends StatelessWidget {
  const _Estrela();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caixa) => caixa.maxWidth < 16
        ? const SizedBox.shrink()
        : Semantics(
            label: tr('Favorita'),
            child: const CustomPaint(painter: _TintaDaEstrela()),
          ),
  );
}

class _TintaDaEstrela extends CustomPainter {
  const _TintaDaEstrela();

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width * .36;
    final centro = Offset(size.width * .5, size.height * .5);
    final forma = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final ponto =
          centro + Offset(math.cos(a), math.sin(a)) * (i.isEven ? r : r * .46);
      i == 0
          ? forma.moveTo(ponto.dx, ponto.dy)
          : forma.lineTo(ponto.dx, ponto.dy);
    }
    forma.close();
    canvas
      ..drawPath(
        forma,
        Paint()
          ..color = const Color(0xFF17130A)
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = size.width * .18,
      )
      ..drawPath(forma, Paint()..color = const Color(0xFFFFD23F));
  }

  @override
  bool shouldRepaint(_TintaDaEstrela antes) => false;
}

/// Sombra curva no pé: a revista não encosta inteira na mesa.
class _Pe extends CustomPainter {
  const _Pe();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawOval(
      Rect.fromLTRB(size.width * .05, 2, size.width * .95, size.height + 9),
      Paint()
        ..color = const Color(0x57000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
  }

  @override
  bool shouldRepaint(_Pe antigo) => false;
}

/// Folhas empilhadas vistas pelo corte, atrás de uma pilha de série.
class _Maco extends CustomPainter {
  const _Maco();

  @override
  void paint(Canvas canvas, Size size) {
    final forma = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(4),
    );
    canvas
      ..drawShadow(Path()..addRRect(forma), const Color(0xFF000000), 6, false)
      ..clipRRect(forma);
    for (var x = 0.0, i = 0; x < size.width; i++) {
      final w = i.isEven ? 2.0 : 1.0;
      canvas.drawRect(
        Rect.fromLTWH(x, 0, w, size.height),
        Paint()..color = Color(i.isEven ? 0xFFF4F2EC : 0xFFB3B0A8),
      );
      x += w;
    }
  }

  @override
  bool shouldRepaint(_Maco antigo) => false;
}

/// Dobra na lombada, brilho do papel e grampos.
class _Luz extends CustomPainter {
  const _Luz(this.papel);

  final String papel;

  /// Os degradês, os grampos e o grão são desenhados uma vez por papel e
  /// depois só esticados: três degradês novos por capa a cada quadro eram a
  /// maior parte do tempo de desenho da biblioteca.
  static final _impressos = <String, ui.Image>{};
  static const _molde = Size(640, 960);

  @override
  void paint(Canvas canvas, Size size) {
    final impresso = _impressos[papel] ??= () {
      final gravador = ui.PictureRecorder();
      _desenhar(Canvas(gravador), _molde);
      final desenho = gravador.endRecording();
      final imagem = desenho.toImageSync(
        _molde.width.toInt(),
        _molde.height.toInt(),
      );
      desenho.dispose();
      return imagem;
    }();
    canvas.drawImageRect(
      impresso,
      Offset.zero & _molde,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _desenhar(Canvas canvas, Size size) {
    final tudo = Offset.zero & size;
    void faixa(
      List<Color> cores,
      List<double> onde,
      Alignment a,
      Alignment b,
    ) => canvas.drawRect(
      tudo,
      Paint()
        ..shader = LinearGradient(
          begin: a,
          end: b,
          colors: cores,
          stops: onde,
        ).createShader(tudo),
    );
    faixa(
      const [
        Color(0x6B000000),
        Color(0x6BFFFFFF),
        Color(0x33000000),
        Color(0x24FFFFFF),
        Color(0x0D000000),
        Color(0x00000000),
      ],
      const [0, .024, .046, .064, .09, .13],
      Alignment.centerLeft,
      Alignment.centerRight,
    );
    faixa(
      const [
        Color(0x59FFFFFF),
        Color(0x00FFFFFF),
        Color(0x00000000),
        Color(0x47000000),
      ],
      const [0, .012, .986, 1],
      Alignment.topCenter,
      Alignment.bottomCenter,
    );
    if (papel == 'brilho') {
      faixa(
        const [
          Color(0x00FFFFFF),
          Color(0x2BFFFFFF),
          Color(0x0AFFFFFF),
          Color(0x00FFFFFF),
        ],
        const [.22, .38, .47, .6],
        const Alignment(-1, -.5),
        const Alignment(1, .5),
      );
    } else if (papel == 'fosco') {
      faixa(
        const [Color(0x17FFFFFF), Color(0x00FFFFFF)],
        const [0, .55],
        Alignment.topCenter,
        Alignment.bottomCenter,
      );
    } else {
      // Grão do papel jornal, sempre o mesmo desenho.
      final sorte = math.Random(7);
      final grao = Paint()..color = const Color(0x2E6B5C44);
      // O molde é maior que a capa na tela: menos grãos, um pouco maiores.
      for (var i = 0; i < size.width * size.height / 80; i++) {
        canvas.drawRect(
          Rect.fromLTWH(
            sorte.nextDouble() * size.width,
            sorte.nextDouble() * size.height,
            1.8,
            1.8,
          ),
          grao,
        );
      }
    }
    final grampo = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF777777), Color(0xFFEEEEEE), Color(0xFF888888)],
      ).createShader(Rect.fromLTWH(size.width * .016, 0, size.width * .018, 1));
    for (final y in const [.17, .77]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            size.width * .016,
            size.height * y,
            size.width * .018,
            size.height * .055,
          ),
          const Radius.circular(5),
        ),
        grampo,
      );
    }
  }

  @override
  bool shouldRepaint(_Luz antigo) => antigo.papel != papel;
}

/// O canto dobrado de quem já leu, com o visto.
class _Canto extends CustomPainter {
  const _Canto(this.fundo);

  final Color fundo;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas
      ..drawPath(
        Path()
          ..moveTo(w, 0)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        Paint()..color = fundo,
      )
      ..drawShadow(
        Path()
          ..moveTo(w, 0)
          ..lineTo(0, h)
          ..lineTo(0, 0)
          ..close(),
        const Color(0x66000000),
        1,
        true,
      )
      ..drawPath(
        Path()
          ..moveTo(w, 0)
          ..lineTo(0, h)
          ..lineTo(0, 0)
          ..close(),
        Paint()..color = const Color(0xFFF2F0E9),
      )
      ..drawPath(
        Path()
          ..moveTo(w * .16, h * .28)
          ..lineTo(w * .27, h * .4)
          ..lineTo(w * .46, h * .14),
        Paint()
          ..color = const Color(0xFF19191B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_Canto antigo) => antigo.fundo != fundo;
}
