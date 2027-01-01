import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../estilos/textos.dart';

/// Como a página é trocada. A primeira é o padrão.
enum Transicao {
  folhear('Folhear'),
  livro('Livro grosso'),
  dura('Álbum de capa dura'),
  bloco('Bloco de notas'),
  cartas('Cartas'),
  coverflow('Coverflow'),
  aproximar('Aproximar'),
  deslizar('Deslizar'),
  dissolver('Dissolver'),
  instantaneo('Instantâneo');

  const Transicao(this._nome);

  final String _nome;
  String get nome => tr(_nome);

  /// Usam o shader da folha.
  bool get dobraPapel => this == folhear || this == livro;
}

/// Quanto tempo dura a virada.
enum Ritmo {
  normal('Normal', 750),
  calmo('Calmo', 1100),
  rapido('Rápido', 420);

  const Ritmo(this._nome, this.milissegundos);

  final String _nome;
  String get nome => tr(_nome);
  final int milissegundos;
}

/// Uma imagem na tela. [lombada] é a fração da largura onde as duas páginas se
/// encontram; nula quando é uma página só.
class Lado {
  const Lado(this.imagem, this.onde, [this.lombada]);

  final ui.Image imagem;
  final Rect onde;
  final double? lombada;

  double? get x => lombada == null ? null : onde.left + onde.width * lombada!;
}

/// Verdadeiro quando as duas vistas são o mesmo livro aberto e a folha pode
/// girar na lombada.
bool mesmoLivro(Lado a, Lado b) =>
    a.x != null &&
    b.x != null &&
    (a.x! - b.x!).abs() < a.onde.width * .02 &&
    (a.onde.width - b.onde.width).abs() < a.onde.width * .2 &&
    (a.onde.height - b.onde.height).abs() < a.onde.height * .2;

/// Desenha a folha indo de [antiga] para [nova]. [t] vai de 0 a 1.
class FolhaVirando extends CustomPainter {
  FolhaVirando({
    required this.shader,
    required this.antiga,
    required this.nova,
    required this.fundo,
    required this.t,
    this.espelhada = false,
  }) : super(repaint: t);

  /// No mangá a folha sai da esquerda: a conta é a mesma, refletida.
  final bool espelhada;

  final ui.FragmentShader shader;
  final Lado antiga;
  final Lado nova;
  final Color fundo;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final tela = Offset.zero & size;
    Lado refletir(Lado l) => Lado(
      l.imagem,
      Rect.fromLTRB(
        size.width - l.onde.right,
        l.onde.top,
        size.width - l.onde.left,
        l.onde.bottom,
      ),
      l.lombada == null ? null : 1 - l.lombada!,
    );
    final antiga = espelhada ? refletir(this.antiga) : this.antiga;
    final nova = espelhada ? refletir(this.nova) : this.nova;
    final aberto = mesmoLivro(antiga, nova);
    // Com folga dos lados: o livro fechado desliza enquanto abre.
    final area = antiga.onde
        .expandToInclude(nova.onde)
        .intersect(tela.inflate(size.width / 2));
    final lombada = aberto ? antiga.x! : -1.0;
    final visivel = antiga.onde.intersect(tela);
    final folha = aberto
        ? Rect.fromLTRB(lombada, visivel.top, visivel.right, visivel.bottom)
        : visivel;
    if (folha.width <= 0 || folha.height <= 0) return;

    final v = t.value.clamp(0.0, 1.0);
    final base = math.max(24.0, folha.width * .085);
    final raio = aberto ? base * (1 - v) + .5 : base * (1 - .35 * v);
    // Começa inclinada e vai ficando em pé, como papel puxado pelo canto.
    final angulo = aberto ? .24 * (1 - v) : .24 * (1 - v) + .02;
    final folga = math.tan(angulo) * folha.height / 2;
    final de = (aberto ? folha.right : area.right) + folga;
    // Aberto, a aba termina exatamente sobre a página da esquerda.
    final ate = aberto
        ? lombada - math.pi * raio / 2
        : area.left - folga - raio;
    final x = de + (ate - de) * v;
    final valores = [
      folha.left, folha.top, folha.width, folha.height, //
      antiga.onde.left, antiga.onde.top, antiga.onde.width, antiga.onde.height,
      nova.onde.left, nova.onde.top, nova.onde.width, nova.onde.height,
      area.left, area.top, area.width, area.height,
      fundo.r, fundo.g, fundo.b, aberto ? 0.0 : 1.0,
      x, folha.center.dy,
      math.cos(angulo), -math.sin(angulo),
      raio,
      lombada,
      aberto ? math.min(1.0, math.sin(math.pi * v) * 1.6) : 1.0,
      espelhada ? 1.0 : 0.0,
      size.width,
    ];
    for (var i = 0; i < valores.length; i++) {
      shader.setFloat(i, valores[i].toDouble());
    }
    shader.setImageSampler(
      0,
      antiga.imagem,
      filterQuality: FilterQuality.medium,
    );
    shader.setImageSampler(1, nova.imagem, filterQuality: FilterQuality.medium);
    canvas.drawRect(area, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(FolhaVirando o) =>
      o.espelhada != espelhada ||
      o.antiga.imagem != antiga.imagem ||
      o.antiga.onde != antiga.onde;

  @override
  bool hitTest(Offset position) => false;
}

/// Desenha um pedaço de uma imagem (uma das duas metades do quadrinho aberto).
class Recorte extends CustomPainter {
  Recorte(this.imagem, this.de, this.ate);

  final ui.Image imagem;

  /// Trecho horizontal da imagem, em frações.
  final double de;
  final double ate;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImageRect(
      imagem,
      Rect.fromLTRB(
        imagem.width * de,
        0,
        imagem.width * ate,
        imagem.height.toDouble(),
      ),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(Recorte o) =>
      o.imagem != imagem || o.de != de || o.ate != ate;
}

/// Sombra da lombada, pilha de folhas do livro grosso e espiral do bloco.
class Encadernacao extends CustomPainter {
  Encadernacao(
    this.onde, {
    this.lombada,
    this.grosso = false,
    this.espiral = false,
  });

  final Rect onde;
  final double? lombada;
  final bool grosso;
  final bool espiral;

  @override
  void paint(Canvas canvas, Size size) {
    if (grosso) {
      final claro = Paint()..color = const Color(0xFFD9D5CA);
      final escuro = Paint()..color = const Color(0xFF8E8A80);
      for (var i = 0; i < 3; i++) {
        final d = i * 2.0;
        for (final x in [onde.left - d - 2, onde.right + d]) {
          final r = Rect.fromLTWH(
            x,
            onde.top + d + 1,
            2,
            onde.height - 2 * d - 2,
          );
          canvas.drawRect(r, claro);
          canvas.drawRect(Rect.fromLTWH(x + 1, r.top, 1, r.height), escuro);
        }
      }
    }
    if (lombada != null) {
      final meio = onde.left + onde.width * lombada!;
      final meia = onde.width * .032;
      final faixa = Rect.fromLTRB(
        meio - meia,
        onde.top,
        meio + meia,
        onde.bottom,
      );
      canvas.drawRect(
        faixa,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0x00000000),
              Color(0x78000000),
              Color(0x30FFFFFF),
              Color(0x00000000),
            ],
            stops: [0, .49, .54, 1],
          ).createShader(faixa),
      );
      if (!grosso && !espiral) _grampos(canvas, meio);
    }
    if (espiral) {
      final fio = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFB9BCC4);
      final topo = math.max(2.0, onde.top);
      for (var x = onde.left + 18; x < onde.right - 12; x += 26) {
        canvas.drawOval(Rect.fromLTWH(x, topo - 2, 8, 20), fio);
      }
    }
  }

  /// Os dois grampos da dobra, como numa revista aberta no meio.
  void _grampos(Canvas canvas, double meio) {
    final alto = onde.height * .075;
    for (final y in [.24, .76]) {
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(meio, onde.top + onde.height * y),
          width: 4,
          height: alto,
        ),
        const Radius.circular(2),
      );
      canvas
        ..drawRRect(
          r.shift(const Offset(1, 1)),
          Paint()..color = const Color(0x99000000),
        )
        ..drawRRect(r, Paint()..color = const Color(0xFFD5D8DE));
    }
  }

  @override
  bool shouldRepaint(Encadernacao o) =>
      o.onde != onde ||
      o.lombada != lombada ||
      o.grosso != grosso ||
      o.espiral != espiral;
}

/// Desenha o shader uma vez à toa, para a primeira virada não engasgar. A
/// imagem é esperada: descartada antes disso, a placa de vídeo nem chega a
/// montar o shader.
Future<void> aquecer(ui.FragmentShader shader) async {
  const lado = 64.0;
  Future<ui.Image> desenhar(void Function(Canvas) desenho) async {
    final gravador = ui.PictureRecorder();
    desenho(Canvas(gravador));
    final quadro = gravador.endRecording();
    try {
      return await quadro.toImage(lado.toInt(), lado.toInt());
    } finally {
      quadro.dispose();
    }
  }

  final pagina = await desenhar(
    (c) => c.drawColor(Colors.white, BlendMode.src),
  );
  final folha = Lado(pagina, const Rect.fromLTWH(0, 0, lado, lado));
  final pronta = await desenhar(
    (c) => FolhaVirando(
      shader: shader,
      antiga: folha,
      nova: folha,
      fundo: Colors.black,
      t: const AlwaysStoppedAnimation(.5),
    ).paint(c, const Size(lado, lado)),
  );
  pronta.dispose();
  pagina.dispose();
}
