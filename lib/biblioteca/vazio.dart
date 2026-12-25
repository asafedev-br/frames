import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../acervo/acervo.dart';
import '../aparencia.dart';
import '../estilos/textos.dart';
import '../tema.dart';
import 'icones.dart';
import 'icones_novos.dart';

// Cores do logo Kabum: valem em qualquer tema, como um pôster.
const _tinta = Color(0xFF17120F);
const _creme = Color(0xFFFFF6E2);
const _vermelho = Color(0xFFD7261E);
const _amarelo = Color(0xFFFFC928);
const _azul = Color(0xFF1F6FD0);

/// A primeira tela: uma página de gibi que ocupa a janela e já resolve tipo,
/// visual e onde estão os quadrinhos.
class TelaVazia extends StatefulWidget {
  const TelaVazia({
    super.key,
    required this.aparencia,
    required this.aoAdicionar,
    required this.aoAbrir,
    required this.aoAparencia,
  });

  final Aparencia aparencia;
  final void Function(Direcao) aoAdicionar;
  final VoidCallback aoAbrir;
  final VoidCallback aoAparencia;

  @override
  State<TelaVazia> createState() => _TelaVaziaState();
}

class _TelaVaziaState extends State<TelaVazia> {
  Direcao _tipo = Direcao.ocidental;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _creme,
      child: CustomPaint(
        painter: const _Pagina(),
        child: LayoutBuilder(
          builder: (context, limites) {
            final largo = limites.maxWidth >= 860;
            final margem = limites.maxWidth < 500 ? 20.0 : 48.0;
            final capa = _Estouro(
              lado: largo
                  ? math.min(limites.maxWidth * .4, limites.maxHeight * .82)
                  // Sobra altura para o botão aparecer sem rolar.
                  : math.min(
                      math.min(limites.maxWidth * .8, 300),
                      limites.maxHeight * .3,
                    ),
            );
            final texto = _chamada(context, largo);
            return SingleChildScrollView(
              padding: EdgeInsets.all(margem),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, limites.maxHeight - 2 * margem),
                ),
                child: largo
                    ? Row(
                        children: [
                          capa,
                          const SizedBox(width: 40),
                          Expanded(child: texto),
                        ],
                      )
                    : Column(
                        children: [
                          if (limites.maxHeight >= 520) capa,
                          const SizedBox(height: 12),
                          texto,
                        ],
                      ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _chamada(BuildContext context, bool largo) {
    final estreito = MediaQuery.sizeOf(context).width < 500;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Textos.semQuadrinhos,
          style: TextStyle(
            fontFamily: 'Barlow',
            fontWeight: FontWeight.w700,
            fontSize: largo ? 58 : (estreito ? 36 : 44),
            height: .98,
            color: _tinta,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          // No telefone não há o que arrastar.
          switch (Theme.of(context).platform) {
            TargetPlatform.android ||
            TargetPlatform.iOS => Textos.semQuadrinhosNoToque,
            _ => Textos.semQuadrinhosFrase,
          },
          style: letra(15, 550, altura: 1.45).copyWith(color: _tinta),
        ),
        const SizedBox(height: 22),
        Text(
          tr('O que você vai guardar'),
          style: letra(14, 750).copyWith(color: _tinta),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _tipoDe(Direcao.ocidental, tr('HQ'), Glifo.hq),
            _tipoDe(Direcao.manga, tr('Mangá'), Glifo.manga),
            _tipoDe(Direcao.webtoon, tr('Webtoon'), Glifo.webtoon),
          ],
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _BotaoDeGibi(
              tr('Adicionar pasta'),
              fundo: _vermelho,
              frente: const Color(0xFFFFFFFF),
              icone: const IconeNovo(Glifo.adicionar),
              aoTocar: () => widget.aoAdicionar(_tipo),
            ),
            _BotaoDeGibi(
              tr('Abrir um arquivo'),
              fundo: const Color(0xFFFFFFFF),
              frente: _tinta,
              icone: const Icone(Desenho.abrir),
              aoTocar: widget.aoAbrir,
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          tr('Abre CBZ, CBR, CB7, CBT, PDF, EPUB e pastas de imagens.'),
          style: letra(13, 600).copyWith(color: _tinta),
        ),
        const SizedBox(height: 16),
        Text(Textos.tema, style: letra(14, 750).copyWith(color: _tinta)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final j in Jeito.values)
              _Escolha(
                escolhida: widget.aparencia.jeito == j,
                aoTocar: () => widget.aparencia.escolherTema(j),
                child: Text(j.nome),
              ),
            _Escolha(
              escolhida: false,
              aoTocar: widget.aoAparencia,
              child: Text(Textos.configuracoes),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tipoDe(Direcao d, String nome, Glifo glifo) => _Escolha(
    escolhida: _tipo == d,
    aoTocar: () => setState(() => _tipo = d),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconeNovo(glifo, tamanho: 24, cor: _tinta),
        const SizedBox(width: 8),
        Text(nome),
      ],
    ),
  );
}

/// Opção com contorno de nanquim; a escolhida vira amarela.
class _Escolha extends StatelessWidget {
  const _Escolha({
    required this.escolhida,
    required this.aoTocar,
    required this.child,
  });

  final bool escolhida;
  final VoidCallback aoTocar;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: escolhida,
    child: Material(
      color: escolhida ? _amarelo : const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        side: BorderSide(color: _tinta, width: 2),
      ),
      child: InkWell(
        onTap: aoTocar,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: DefaultTextStyle.merge(
                style: letra(14, 750).copyWith(color: _tinta),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Botão de pôster: contorno grosso e sombra dura que afunda no toque.
class _BotaoDeGibi extends StatefulWidget {
  const _BotaoDeGibi(
    this.texto, {
    required this.fundo,
    required this.frente,
    required this.icone,
    required this.aoTocar,
  });

  final String texto;
  final Color fundo;
  final Color frente;
  final Widget icone;
  final VoidCallback aoTocar;

  @override
  State<_BotaoDeGibi> createState() => _BotaoDeGibiState();
}

class _BotaoDeGibiState extends State<_BotaoDeGibi> {
  bool _apertado = false;

  @override
  Widget build(BuildContext context) {
    final afunda = _apertado ? 4.0 : 0.0;
    return Semantics(
      button: true,
      child: Transform.translate(
        offset: Offset(afunda, afunda),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(color: _tinta, offset: Offset(5 - afunda, 5 - afunda)),
            ],
          ),
          child: Material(
            color: widget.fundo,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
              side: BorderSide(color: _tinta, width: 3),
            ),
            child: InkWell(
              onTap: widget.aoTocar,
              onHighlightChanged: (v) => setState(() => _apertado = v),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 54),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 10,
                  ),
                  child: IconTheme(
                    data: IconThemeData(color: widget.frente),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        widget.icone,
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            widget.texto,
                            style: letra(
                              16,
                              800,
                            ).copyWith(color: widget.frente),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// O logo grande no meio de um estouro.
class _Estouro extends StatelessWidget {
  const _Estouro({required this.lado});

  final double lado;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: lado,
      child: CustomPaint(
        painter: const _Explosao(),
        child: Center(
          child: Image.asset(
            'assets/icone/marca-grande.png',
            width: lado * .62,
            height: lado * .62,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    ),
  );
}

class _Explosao extends CustomPainter {
  const _Explosao();

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final raio = size.width / 2;
    Path estrela(double fora, double dentro, int pontas, double giro) {
      final p = Path();
      for (var i = 0; i < pontas * 2; i++) {
        // Pontas de tamanhos desiguais, como desenhadas à mão.
        final r = i.isEven ? fora * (i % 6 == 0 ? 1 : .9) : dentro;
        final a = giro + i * math.pi / pontas;
        final onde = centro + Offset(math.cos(a), math.sin(a)) * r;
        i == 0 ? p.moveTo(onde.dx, onde.dy) : p.lineTo(onde.dx, onde.dy);
      }
      return p..close();
    }

    final contorno = Paint()
      ..color = _tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(3, raio * .02)
      ..strokeJoin = StrokeJoin.miter;
    final fora = estrela(raio * .98, raio * .7, 14, -.2);
    final dentro = estrela(raio * .8, raio * .6, 14, .02);
    canvas
      ..drawPath(
        fora.shift(Offset(raio * .04, raio * .05)),
        Paint()..color = _tinta,
      )
      ..drawPath(fora, Paint()..color = _vermelho)
      ..drawPath(fora, contorno)
      ..drawPath(dentro, Paint()..color = _amarelo)
      ..drawPath(dentro, contorno);
  }

  @override
  bool shouldRepaint(_Explosao antigo) => false;
}

/// Creme com retícula Ben-Day em dois cantos e moldura de página.
class _Pagina extends CustomPainter {
  const _Pagina();

  @override
  void paint(Canvas canvas, Size size) {
    void pontos(Offset canto, Color cor) {
      final alcance = size.shortestSide * .75;
      final tinta = Paint()..color = cor;
      for (var y = 7.0; y < size.height; y += 14) {
        for (var x = 7.0; x < size.width; x += 14) {
          final t = 1 - (Offset(x, y) - canto).distance / alcance;
          if (t > 0) canvas.drawCircle(Offset(x, y), 6 * t, tinta);
        }
      }
    }

    pontos(Offset(size.width, 0), _azul.withValues(alpha: .34));
    pontos(Offset(0, size.height), _vermelho.withValues(alpha: .26));
    canvas.drawRect(
      (Offset.zero & size).deflate(8),
      Paint()
        ..color = _tinta
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Pagina antigo) => false;
}
