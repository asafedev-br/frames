import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'paginas.dart';
import 'virada.dart';

/// Páginas reduzidas, só em memória, para a prévia da régua e a grade.
class Miniaturas {
  Miniaturas(this.paginas);

  final Paginas paginas;

  static const _maximo = 80;
  static const _largura = 240;

  // A ordem de inserção é a idade: a primeira é a mais antiga.
  final _prontas = <int, ui.Image>{};
  final _pedidos = <int, List<void Function(ui.Image?)>>{};
  bool _trabalhando = false;
  bool _fechada = false;

  /// [ouvinte] recebe um clone, e quem recebe o descarta. Nulo: página ruim.
  void pedir(int i, void Function(ui.Image?) ouvinte) {
    if (_fechada) return;
    final pronta = _prontas.remove(i);
    if (pronta != null) {
      _prontas[i] = pronta;
      ouvinte(pronta.clone());
      return;
    }
    // Reinsere no fim: a última pedida é feita primeiro.
    final espera = _pedidos.remove(i) ?? [];
    _pedidos[i] = espera..add(ouvinte);
    unawaited(_trabalhar());
  }

  void desistir(int i, void Function(ui.Image?) ouvinte) {
    final espera = _pedidos[i];
    espera?.remove(ouvinte);
    if (espera != null && espera.isEmpty) _pedidos.remove(i);
  }

  Future<void> _trabalhar() async {
    if (_trabalhando) return;
    _trabalhando = true;
    while (_pedidos.isNotEmpty && !_fechada) {
      final i = _pedidos.keys.last;
      ui.Image? imagem;
      try {
        final codec = await ui.instantiateImageCodec(
          await paginas.medir(i),
          targetWidth: _largura,
          allowUpscaling: false,
        );
        imagem = (await codec.getNextFrame()).image;
        codec.dispose();
      } catch (_) {
        // Página ilegível fica só com o número.
      }
      if (_fechada) {
        imagem?.dispose();
        break;
      }
      for (final ouvinte in _pedidos.remove(i) ?? const []) {
        ouvinte(imagem?.clone());
      }
      if (imagem != null) {
        _prontas.remove(i)?.dispose();
        _prontas[i] = imagem;
        while (_prontas.length > _maximo) {
          _prontas.remove(_prontas.keys.first)!.dispose();
        }
      }
    }
    _trabalhando = false;
  }

  void fechar() {
    _fechada = true;
    _pedidos.clear();
    for (final imagem in _prontas.values) {
      imagem.dispose();
    }
    _prontas.clear();
  }
}

/// A miniatura de uma página, sem corte, alinhada pela base. Sem imagem ainda,
/// uma vaga com o número.
class Miniatura extends StatefulWidget {
  const Miniatura(
    this.miniaturas,
    this.indice, {
    super.key,
    this.contorno,
    this.marcada = false,
    this.naVaga,
  });

  final Miniaturas miniaturas;
  final int indice;

  /// Anel de 3 em volta, afastado 3: a página atual.
  final Color? contorno;

  /// Fita no canto superior direito.
  final bool marcada;

  /// O que a vaga mostra enquanto não há imagem.
  final Widget? naVaga;

  @override
  State<Miniatura> createState() => _MiniaturaState();
}

class _MiniaturaState extends State<Miniatura> {
  ui.Image? _imagem;

  @override
  void initState() {
    super.initState();
    widget.miniaturas.pedir(widget.indice, _chegou);
  }

  @override
  void didUpdateWidget(Miniatura antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.indice == widget.indice &&
        antigo.miniaturas == widget.miniaturas) {
      return;
    }
    antigo.miniaturas.desistir(antigo.indice, _chegou);
    _imagem?.dispose();
    _imagem = null;
    widget.miniaturas.pedir(widget.indice, _chegou);
  }

  void _chegou(ui.Image? imagem) {
    if (!mounted) {
      imagem?.dispose();
      return;
    }
    // Pode vir na hora, de dentro do initState.
    _imagem?.dispose();
    _imagem = imagem;
    if ((context as Element).dirty) return;
    setState(() {});
  }

  @override
  void dispose() {
    widget.miniaturas.desistir(widget.indice, _chegou);
    _imagem?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final imagem = _imagem;
    final proporcao = imagem == null ? 2 / 3 : imagem.width / imagem.height;
    return Align(
      alignment: Alignment.bottomCenter,
      child: AspectRatio(
        aspectRatio: proporcao,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: imagem == null
                  ? ColoredBox(
                      color: cores.surface,
                      child: Center(child: widget.naVaga),
                    )
                  // Nunca RawImage: a leitura conta com um só na tela.
                  : CustomPaint(painter: Recorte(imagem, 0, 1)),
            ),
            if (widget.contorno != null)
              Positioned(
                left: -6,
                top: -6,
                right: -6,
                bottom: -6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: widget.contorno!, width: 3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            if (widget.marcada)
              Positioned(
                top: 0,
                right: 6,
                width: 14,
                height: 22,
                child: CustomPaint(
                  painter: _Fita(cores.primary, cores.onPrimary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Fita extends CustomPainter {
  const _Fita(this.cor, this.borda);

  final Color cor;
  final Color borda;

  @override
  void paint(Canvas canvas, Size size) {
    final fita = Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height - 6)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fita, Paint()..color = cor);
    canvas.drawPath(
      fita,
      Paint()
        ..color = borda
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_Fita antigo) => antigo.cor != cor;
}
