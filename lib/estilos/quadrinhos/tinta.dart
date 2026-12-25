part of 'quadrinhos.dart';

// O traço: letras, retícula, quadro, balão, estouro, raios, onomatopeia e a
// marca. Tudo desenhado aqui, sem desfoque nenhum.

TextStyle _titulo(double tamanho, {Color? cor, double altura = .98}) =>
    TextStyle(
      fontFamily: 'Grandstander',
      fontSize: tamanho,
      fontWeight: FontWeight.w900,
      fontVariations: const [FontVariation('wght', 900)],
      height: altura,
      color: cor,
    );

TextStyle _fala(double tamanho, {Color? cor, double altura = 1.2}) => TextStyle(
  fontFamily: 'Comic',
  fontSize: tamanho,
  fontWeight: FontWeight.w700,
  height: altura,
  color: cor,
);

TextStyle _corpo(double tamanho, {Color? cor, int peso = 500}) => TextStyle(
  fontFamily: 'Figtree',
  fontSize: tamanho,
  fontWeight: FontWeight.values[(peso ~/ 100) - 1],
  fontVariations: [FontVariation('wght', peso.toDouble())],
  height: 1.35,
  color: cor,
);

/// Letra de capa: sombra seca na segunda cor.
List<Shadow> _relevo(Color cor, [double d = 3]) => [
  Shadow(color: cor, offset: Offset(d * .5, d * .5)),
  Shadow(color: cor, offset: Offset(d, d)),
];

// Curvas do protótipo.
const _sai = Cubic(.16, 1, .3, 1);
const _corta = Cubic(.7, 0, .2, 1);
const _voa = Cubic(.2, .8, .2, 1);
const _abreLombada = Cubic(.55, 0, .15, 1);

/// Mola em tempo normalizado.
class _Mola extends Curve {
  const _Mola(this.z, this.w);
  final double z, w;

  @override
  double transformInternal(double t) {
    final wd = w * math.sqrt(1 - z * z);
    return 1 -
        math.exp(-z * w * t) *
            (math.cos(wd * t) + z * w / wd * math.sin(wd * t));
  }
}

const _pula = _Mola(.52, 14);
const _treme = _Mola(.34, 17);

/// Retícula: um ladrilho feito uma vez e repetido pela placa de vídeo, nunca
/// um círculo por ponto a cada pintura.
abstract final class _Reticula {
  static const _passo = 11.0;
  static final _ladrilhos = <(int, int), ui.ImageShader>{};

  static Paint? pincel(Color cor, double densidade) {
    final d = densidade.clamp(1.0, 3.0);
    final chave = (cor.toARGB32(), (d * 100).round());
    final shader = _ladrilhos[chave] ??= () {
      final lado = (_passo * d).round();
      final gravador = ui.PictureRecorder();
      final tela = Canvas(gravador);
      final ponto = Paint()..color = cor;
      final s = lado.toDouble();
      for (final centro in [Offset(s / 4, s / 4), Offset(s * .75, s * .75)]) {
        tela.drawCircle(centro, s * .14, ponto);
      }
      final desenho = gravador.endRecording();
      final imagem = desenho.toImageSync(lado, lado);
      desenho.dispose();
      final escala = _passo / lado;
      return ui.ImageShader(
        imagem,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.diagonal3Values(escala, escala, 1).storage,
        filterQuality: FilterQuality.low,
      );
    }();
    return Paint()..shader = shader;
  }
}

/// Quanto cada canto do quadro entra (para dentro da caixa).
@immutable
class _Cantos {
  const _Cantos({
    this.se = Offset.zero,
    this.sd = Offset.zero,
    this.id = Offset.zero,
    this.ie = Offset.zero,
  });

  /// Calha torta, mas discreta: um canto ou outro fora do esquadro.
  factory _Cantos.torto(int semente, [double forca = 5]) {
    final s = math.Random(semente * 31 + 7);
    double v() => s.nextDouble() * forca;
    return _Cantos(
      se: Offset(v() * .5, v()),
      sd: Offset(v() * .5, v() * .4),
      id: Offset(v(), v() * .5),
      ie: Offset(v() * .4, v()),
    );
  }

  /// Superior esquerdo, superior direito, inferior direito, inferior esquerdo.
  final Offset se, sd, id, ie;

  Path caminho(Size t, [EdgeInsets fora = EdgeInsets.zero]) => Path()
    ..moveTo(se.dx - fora.left, se.dy - fora.top)
    ..lineTo(t.width - sd.dx + fora.right, sd.dy - fora.top)
    ..lineTo(t.width - id.dx + fora.right, t.height - id.dy + fora.bottom)
    ..lineTo(ie.dx - fora.left, t.height - ie.dy + fora.bottom)
    ..close();

  @override
  bool operator ==(Object o) =>
      o is _Cantos && o.se == se && o.sd == sd && o.id == id && o.ie == ie;

  @override
  int get hashCode => Object.hash(se, sd, id, ie);
}

/// O quadro: sombra seca, nanquim mais grosso embaixo e à direita (como no
/// logo), papel e retícula.
class _PintaQuadro extends CustomPainter {
  const _PintaQuadro({
    required this.cor,
    required this.tinta,
    required this.cantos,
    required this.sombra,
    this.pontos,
    this.densidade = 1,
    this.foco,
  });

  final Color cor, tinta;
  final Color? pontos;
  final _Cantos cantos;
  final double sombra, densidade;
  static const traco = 3.0;

  /// Ponto de onde saem as linhas de ação.
  final Alignment? foco;

  @override
  void paint(Canvas canvas, Size size) {
    final fora = EdgeInsets.fromLTRB(
      traco * .15,
      traco * .1,
      traco * .55,
      traco * .9,
    );
    final borda = cantos.caminho(size, fora);
    if (sombra > 0) {
      canvas.drawPath(
        borda.shift(Offset(sombra, sombra * 1.2)),
        Paint()..color = tinta,
      );
    }
    canvas.drawPath(borda, Paint()..color = tinta);
    final dentro = cantos.caminho(size, EdgeInsets.all(-traco * .85));
    canvas.drawPath(dentro, Paint()..color = cor);
    final pincel = pontos == null ? null : _Reticula.pincel(pontos!, densidade);
    if (pincel == null && foco == null) return;
    canvas
      ..save()
      ..clipPath(dentro);
    final area = Offset.zero & size;
    if (pincel != null) canvas.drawRect(area, pincel);
    if (foco case final f?) {
      final centro = f.withinRect(area);
      final raio = size.longestSide * 1.5;
      final s = math.Random(11);
      final linhas = Path();
      for (var a = 0.0; a < math.pi * 2; a += .09 + s.nextDouble() * .1) {
        final de = size.shortestSide * (.55 + s.nextDouble() * .35);
        final meia = .004 + s.nextDouble() * .012;
        linhas
          ..moveTo(centro.dx + math.cos(a) * de, centro.dy + math.sin(a) * de)
          ..lineTo(
            centro.dx + math.cos(a - meia) * raio,
            centro.dy + math.sin(a - meia) * raio,
          )
          ..lineTo(
            centro.dx + math.cos(a + meia) * raio,
            centro.dy + math.sin(a + meia) * raio,
          )
          ..close();
      }
      canvas.drawPath(linhas, Paint()..color = const Color(0x24FFFFFF));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PintaQuadro a) =>
      a.cor != cor ||
      a.tinta != tinta ||
      a.pontos != pontos ||
      a.cantos != cantos ||
      a.sombra != sombra ||
      a.densidade != densidade ||
      a.foco != foco;
}

class _RecorteDeQuadro extends CustomClipper<Path> {
  const _RecorteDeQuadro(this.cantos, this.traco);

  final _Cantos cantos;
  final double traco;

  @override
  Path getClip(Size size) => cantos.caminho(size, EdgeInsets.all(-traco * .85));

  @override
  bool shouldReclip(_RecorteDeQuadro a) =>
      a.cantos != cantos || a.traco != traco;
}

/// Onde o balão tem o rabicho.
enum _Rabicho { nenhum, baixoEsquerda, baixoDireita, esquerda }

/// Balão de fala num caminho só (superelipse e rabicho).
class _PintaBalao extends CustomPainter {
  const _PintaBalao({
    required this.cor,
    required this.tinta,
    required this.rabicho,
    this.foco = false,
    this.aro,
  });

  final Color cor, tinta;
  final _Rabicho rabicho;
  final bool foco;
  final Color? aro;

  static Path forma(Size s, _Rabicho r) {
    final w = s.width, h = s.height;
    final k = math.min(h * .55, 30.0);
    var corpo = Path()
      ..moveTo(k, 0)
      ..cubicTo(w * .35, -2, w * .65, -1, w - k, 0)
      ..cubicTo(w - k * .25, 0, w, h * .22, w, h * .5)
      ..cubicTo(w, h * .8, w - k * .3, h, w - k, h)
      ..cubicTo(w * .65, h + 1, w * .35, h + 2, k, h)
      ..cubicTo(k * .3, h, 0, h * .8, 0, h * .5)
      ..cubicTo(0, h * .2, k * .25, 0, k, 0)
      ..close();
    if (r == _Rabicho.nenhum) return corpo;
    final ponta = Path();
    switch (r) {
      case _Rabicho.baixoEsquerda:
        ponta
          ..moveTo(k * .7, h - 4)
          ..quadraticBezierTo(k * .5, h + 6, -4, h + 11)
          ..quadraticBezierTo(k * 1.2, h + 8, k + 16, h - 3);
      case _Rabicho.baixoDireita:
        ponta
          ..moveTo(w - k * .7, h - 4)
          ..quadraticBezierTo(w - k * .5, h + 6, w + 4, h + 11)
          ..quadraticBezierTo(w - k * 1.2, h + 8, w - k - 16, h - 3);
      case _Rabicho.esquerda:
        ponta
          ..moveTo(6, h * .36)
          ..quadraticBezierTo(-4, h * .52, -15, h * .66)
          ..quadraticBezierTo(0, h * .72, 12, h * .7);
      case _Rabicho.nenhum:
    }
    ponta.close();
    corpo = Path.combine(PathOperation.union, corpo, ponta);
    return corpo;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final caminho = forma(size, rabicho);
    canvas
      ..drawPath(caminho.shift(const Offset(4, 5)), Paint()..color = tinta)
      ..drawPath(caminho, Paint()..color = cor)
      ..drawPath(
        caminho,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 3
          ..color = tinta,
      );
    if (foco) {
      canvas.drawPath(
        forma(
          Size(size.width + 10, size.height + 10),
          rabicho,
        ).shift(const Offset(-5, -5)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = aro ?? tinta,
      );
    }
  }

  @override
  bool shouldRepaint(_PintaBalao a) =>
      a.cor != cor ||
      a.tinta != tinta ||
      a.rabicho != rabicho ||
      a.foco != foco;
}

/// Estouro com lados curvos e semente fixa: sempre o mesmo desenho.
Path _estouro(Rect r, {int pontas = 14, double fundo = .68, int semente = 3}) {
  final s = math.Random(semente);
  final c = r.center;
  Offset em(double a, double f) => Offset(
    c.dx + math.cos(a) * r.width / 2 * f,
    c.dy + math.sin(a) * r.height / 2 * f,
  );
  final caminho = Path();
  final passo = math.pi * 2 / pontas;
  for (var i = 0; i < pontas; i++) {
    final a = i * passo - math.pi / 2;
    final ponta = em(a, .86 + s.nextDouble() * .14);
    if (i == 0) {
      caminho.moveTo(ponta.dx, ponta.dy);
    } else {
      final vale = em(a - passo / 2, fundo);
      caminho.quadraticBezierTo(vale.dx, vale.dy, ponta.dx, ponta.dy);
    }
    if (i == pontas - 1) {
      final vale = em(a + passo / 2, fundo);
      final primeira = math.Random(semente).nextDouble();
      final fim = em(-math.pi / 2, .86 + primeira * .14);
      caminho.quadraticBezierTo(vale.dx, vale.dy, fim.dx, fim.dy);
    }
  }
  return caminho..close();
}

class _PintaEstouro extends CustomPainter {
  const _PintaEstouro({
    required this.cor,
    required this.tinta,
    this.miolo,
    this.pontas = 14,
    this.semente = 3,
  });

  final Color cor, tinta;
  final Color? miolo;
  final int pontas, semente;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final fora = _estouro(r, pontas: pontas, semente: semente);
    final traco = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.5, size.shortestSide * .018)
      ..color = tinta;
    canvas
      ..drawPath(fora.shift(const Offset(3, 5)), Paint()..color = tinta)
      ..drawPath(fora, Paint()..color = cor)
      ..drawPath(fora, traco);
    if (miolo case final m?) {
      final dentro = _estouro(
        r.deflate(size.shortestSide * .09),
        pontas: pontas,
        semente: semente,
      );
      canvas
        ..drawPath(dentro, Paint()..color = m)
        ..drawPath(dentro, traco..strokeWidth *= .7);
    }
  }

  @override
  bool shouldRepaint(_PintaEstouro a) =>
      a.cor != cor || a.miolo != miolo || a.tinta != tinta;
}

/// Raios de sol. O giro é feito por quem usa, com Transform: pintar uma vez.
class _PintaRaios extends CustomPainter {
  const _PintaRaios(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final raio = size.longestSide;
    final caminho = Path();
    const n = 22;
    for (var i = 0; i < n; i++) {
      final a = i * math.pi * 2 / n;
      caminho
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a) * raio, c.dy + math.sin(a) * raio)
        ..lineTo(
          c.dx + math.cos(a + math.pi / n) * raio,
          c.dy + math.sin(a + math.pi / n) * raio,
        )
        ..close();
    }
    canvas.drawPath(caminho, Paint()..color = cor);
  }

  @override
  bool shouldRepaint(_PintaRaios a) => a.cor != cor;
}

/// Onomatopeia: letra por letra em três passadas (sombra, contorno, cor), com
/// inclinação alternada. [t] de 0 a 1 faz as letras entrarem.
class _PintaOnomatopeia extends CustomPainter {
  _PintaOnomatopeia(
    this.palavra, {
    this.t,
    this.cor = Gibi.amarelo,
    this.tamanho = 64,
  }) : super(repaint: t);

  final String palavra;
  final Animation<double>? t;
  final Color cor;
  final double tamanho;

  @override
  void paint(Canvas canvas, Size size) {
    final letras = palavra.characters.toList();
    TextPainter pintor(String l, Paint? traco, Color? cheio) => TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: l,
        style: _titulo(tamanho, cor: cheio).copyWith(foreground: traco),
      ),
    )..layout();
    final contorno = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = tamanho * .17
      ..color = Gibi.tinta;
    final medidas = [for (final l in letras) pintor(l, null, cor)];
    final total = medidas.fold(0.0, (s, m) => s + m.width * .96);
    final escala = math.min(1.0, (size.width - 12) / total);
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(escala);
    var x = -total / 2;
    for (var i = 0; i < letras.length; i++) {
      final m = medidas[i];
      final avanco = m.width * .96;
      var k = 1.0;
      if (t != null) {
        final ini = i * .09;
        k = _treme.transform(((t!.value - ini) / .5).clamp(0.0, 1.0));
      }
      if (k > 0) {
        final borda = pintor(letras[i], contorno, null);
        canvas
          ..save()
          ..translate(x + avanco / 2, (i.isEven ? -1 : 1) * tamanho * .05)
          ..rotate((i.isEven ? -1 : 1) * .09)
          ..scale(k);
        final o = Offset(-m.width / 2, -m.height / 2);
        borda.paint(canvas, o + Offset(tamanho * .06, tamanho * .08));
        borda.paint(canvas, o);
        m.paint(canvas, o);
        canvas.restore();
        borda.dispose();
      }
      x += avanco;
    }
    for (final m in medidas) {
      m.dispose();
    }
  }

  @override
  bool shouldRepaint(_PintaOnomatopeia a) =>
      a.palavra != palavra || a.cor != cor || a.tamanho != tamanho;
}

/// Caminho SVG mínimo (M, L, Q, C e Z absolutos), para a marca.
Path _svg(String d) {
  final caminho = Path();
  for (final m in RegExp(r'([MLQCZ])([^MLQCZ]*)').allMatches(d)) {
    final n = [
      for (final v in RegExp(r'-?\d+(\.\d+)?').allMatches(m[2]!))
        double.parse(v[0]!),
    ];
    switch (m[1]) {
      case 'M':
        caminho.moveTo(n[0], n[1]);
      case 'L':
        caminho.lineTo(n[0], n[1]);
      case 'Q':
        caminho.quadraticBezierTo(n[0], n[1], n[2], n[3]);
      case 'C':
        caminho.cubicTo(n[0], n[1], n[2], n[3], n[4], n[5]);
      case 'Z':
        caminho.close();
    }
  }
  return caminho;
}

/// A marca A Kabum (nossa): livro aberto na frente do estouro, em vetor, nítida
/// em qualquer tela.
class _PintaMarca extends CustomPainter {
  const _PintaMarca();

  static final _fora = _svg(
    'M548 62Q567 194 600 250Q643 245 742 128Q723 228 728 296Q801 298 962 236'
    'Q861 335 828 400Q864 456 988 500Q842 524 836 556Q862 641 928 742'
    'Q793 695 744 706Q731 778 760 902Q667 809 612 790Q558 817 524 976'
    'Q484 867 440 800Q378 812 276 918Q304 801 292 742Q218 733 72 780'
    'Q201 659 196 602Q137 549 34 500Q167 469 196 426Q173 346 84 236'
    'Q229 294 304 300Q331 254 280 100Q369 194 442 252Q497 203 548 62Z',
  );
  static final _dentro = _svg(
    'M539 177Q560 251 588 286Q627 274 696 203Q692 272 700 323Q744 334 832 314'
    'Q790 373 781 416Q807 462 879 501Q799 523 791 549Q795 611 820 680'
    'Q744 665 712 678Q700 737 710 823Q645 768 599 753Q554 764 521 839'
    'Q487 787 451 756Q401 766 330 823Q337 751 323 709Q273 694 186 709'
    'Q247 632 240 588Q196 543 130 501Q211 472 237 436Q239 382 208 314'
    'Q289 335 335 331Q354 289 333 193Q397 250 452 287Q497 255 539 177Z',
  );
  static final _capa = _svg(
    'M512 470C448 396 316 372 176 432C170 434 168 440 169 446L212 724'
    'C213 734 222 739 232 736C330 700 424 706 476 752C490 766 534 766 548 752'
    'C600 706 694 700 792 736C802 739 811 734 812 724L855 446'
    'C856 440 854 434 848 432C708 372 576 396 512 470Z',
  );
  static final _esq = _svg(
    'M512 436C474 344 336 330 200 404L236 696C350 640 448 648 512 718Z',
  );
  static final _dir = _svg(
    'M512 436C550 344 688 330 824 404L788 696C674 640 576 648 512 718Z',
  );
  static final _q1 = _svg(
    'M252 414C340 380 430 390 490 434L488 535C430 505 350 525 266 568Z',
  );
  static final _q2 = _svg(
    'M269 601C350 556 420 540 486 567L484 660C420 615 350 620 273 646Z',
  );
  static final _q3 = _svg(
    'M534 434C594 390 684 380 772 414L751 646C674 620 604 620 540 660Z',
  );
  static final _estrela = _svg(
    'M642 427Q648 456 654 479Q673 470 700 453Q687 477 676 501Q688 515 708 531'
    'Q682 529 660 531Q656 556 654 587Q640 559 626 543Q605 555 582 571'
    'Q595 543 602 521Q587 506 566 491Q592 489 612 485Q609 465 600 437'
    'Q616 456 630 473Q636 454 642 427Z',
  );
  static final _riscos = _svg(
    'M140 137L222 212L160 120ZM106 172L170 224L118 160ZM865 109L806 206L887 127Z'
    'M918 161L872 226L930 171ZM900 859L824 806L884 877Z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.shortestSide / 1024);
    Paint cheio(Color c) => Paint()..color = c;
    Paint traco(double w) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeJoin = StrokeJoin.miter
      ..color = Gibi.tinta;
    void peca(Path p, Color c, double w) {
      canvas
        ..drawPath(p, traco(w))
        ..drawPath(p, cheio(c));
    }

    peca(_fora.shift(const Offset(6, 14)), Gibi.tinta, 24);
    peca(_fora, Gibi.vermelho, 40);
    peca(_dentro, Gibi.amarelo, 28);
    canvas.drawPath(_riscos, cheio(Gibi.tinta));
    canvas
      ..translate(512, 556)
      ..rotate(-.087)
      ..scale(1.09)
      ..translate(-512, -556);
    peca(_capa, Gibi.azul, 38);
    peca(_esq, Gibi.creme, 24);
    peca(_dir, Gibi.creme, 24);
    peca(_q1, Gibi.vermelho, 20);
    peca(_q2, Gibi.azul, 20);
    peca(_q3, Gibi.amarelo, 20);
    peca(_estrela, Gibi.creme, 20);
  }

  @override
  bool shouldRepaint(_PintaMarca a) => false;
}
