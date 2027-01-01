/// A cor da página na leitura: brilho, contraste e tintas prontas. Vale para
/// todos os quadrinhos e não toca nos arquivos.
library;

import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../estilos/textos.dart';
import '../tema.dart';
import 'moldura.dart';

enum Tinta {
  original('Original'),
  viva('Viva'),
  papel('Papel'),
  noite('Noite'),
  cinza('Cinza');

  const Tinta(this._nome);
  final String _nome;
  String get nome => tr(_nome);
}

class Tom {
  const Tom({this.tinta = Tinta.original, this.brilho = 0, this.contraste = 0});

  final Tinta tinta;

  /// De -1 a 1; zero não muda nada.
  final double brilho;
  final double contraste;

  bool get neutro => tinta == Tinta.original && brilho == 0 && contraste == 0;

  Tom copiar({Tinta? tinta, double? brilho, double? contraste}) => Tom(
    tinta: tinta ?? this.tinta,
    brilho: brilho ?? this.brilho,
    contraste: contraste ?? this.contraste,
  );

  static List<double> _saturar(double s) {
    const r = .2126, g = .7152, b = .0722;
    return [
      r + (1 - r) * s, g - g * s, b - b * s, 0, 0, //
      r - r * s, g + (1 - g) * s, b - b * s, 0, 0, //
      r - r * s, g - g * s, b + (1 - b) * s, 0, 0, //
      0, 0, 0, 1, 0,
    ];
  }

  /// A matriz de cor, linha a linha.
  List<double> get matriz {
    final base = switch (tinta) {
      Tinta.original => _saturar(1),
      Tinta.viva => _saturar(1.35),
      Tinta.cinza => _saturar(0),
      // Papel antigo: branco amarelado, preto um pouco lavado.
      Tinta.papel => <double>[
        .90, .08, .00, 0, 8, //
        .05, .88, .02, 0, 5, //
        .04, .10, .70, 0, 2, //
        0, 0, 0, 1, 0,
      ],
      // Menos azul e menos luz, para ler no escuro.
      Tinta.noite => <double>[
        .80, 0, 0, 0, 0, //
        0, .68, 0, 0, 0, //
        0, 0, .48, 0, 0, //
        0, 0, 0, 1, 0,
      ],
    };
    final c = 1 + contraste * .6;
    final soma = 128 * (1 - c) + brilho * 90;
    return [
      for (var l = 0; l < 4; l++)
        for (var i = 0; i < 5; i++)
          if (l == 3)
            base[l * 5 + i]
          else if (i == 4)
            base[l * 5 + i] * c + soma
          else
            base[l * 5 + i] * c,
    ];
  }
}

/// O tom em uso, guardado entre sessões.
class TomDaLeitura extends ValueNotifier<Tom> {
  TomDaLeitura() : super(const Tom());

  static const _chave = 'tom_da_leitura';
  Timer? _gravar;

  Future<void> carregar() async {
    final lido = (await SharedPreferences.getInstance()).getStringList(_chave);
    if (lido == null || lido.length != 3) return;
    value = Tom(
      tinta: Tinta.values.asNameMap()[lido[0]] ?? Tinta.original,
      brilho: (double.tryParse(lido[1]) ?? 0).clamp(-1, 1),
      contraste: (double.tryParse(lido[2]) ?? 0).clamp(-1, 1),
    );
  }

  void mudar(Tom novo) {
    value = novo;
    _gravar?.cancel();
    _gravar = Timer(const Duration(milliseconds: 300), () async {
      final g = await SharedPreferences.getInstance();
      await g.setStringList(_chave, [
        novo.tinta.name,
        '${novo.brilho}',
        '${novo.contraste}',
      ]);
    });
  }

  @override
  void dispose() {
    _gravar?.cancel();
    super.dispose();
  }
}

/// Pinta a página. Sem mudança nenhuma não cria camada: não custa nada.
class ComTom extends StatelessWidget {
  const ComTom({super.key, required this.tom, required this.child});

  final ValueNotifier<Tom> tom;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: tom,
    child: child,
    builder: (context, t, child) => _Filtro(
      filtro: t.neutro ? null : ColorFilter.matrix(t.matriz),
      child: child,
    ),
  );
}

// Um objeto só para os dois casos: trocar de tom não remonta a página.
class _Filtro extends SingleChildRenderObjectWidget {
  const _Filtro({required this.filtro, super.child});

  final ColorFilter? filtro;

  @override
  RenderObject createRenderObject(BuildContext context) => _Pintado(filtro);

  @override
  void updateRenderObject(BuildContext context, _Pintado o) =>
      o.filtro = filtro;
}

class _Pintado extends RenderProxyBox {
  _Pintado(this._filtro);

  ColorFilter? _filtro;
  set filtro(ColorFilter? novo) {
    if (novo == _filtro) return;
    final mudou = (novo == null) != (_filtro == null);
    _filtro = novo;
    if (mudou) markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => _filtro != null && child != null;

  @override
  void paint(PaintingContext context, Offset offset) {
    final f = _filtro;
    if (f == null) {
      layer = null;
      return super.paint(context, offset);
    }
    layer = context.pushColorFilter(
      offset,
      f,
      super.paint,
      oldLayer: layer as ColorFilterLayer?,
    );
  }
}

/// O grupo "Cor da página" dos ajustes de leitura.
class GrupoDoTom extends StatelessWidget {
  const GrupoDoTom(this.tom, {super.key});

  final TomDaLeitura tom;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: tom,
    builder: (context, t, _) {
      final cores = Theme.of(context).colorScheme;
      Widget regua(String nome, double valor, void Function(double) mudar) =>
          Row(
            children: [
              SizedBox(
                width: 84,
                child: Text(
                  nome,
                  style: letra(13, 500).copyWith(color: cores.onSurface),
                ),
              ),
              Expanded(
                child: Slider(
                  value: valor,
                  min: -1,
                  max: 1,
                  divisions: 20,
                  semanticFormatterCallback: (v) =>
                      '$nome ${(v * 100).round()}',
                  onChanged: mudar,
                ),
              ),
            ],
          );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Segmentado<Tinta>(
            opcoes: Tinta.values,
            atual: t.tinta,
            nome: (o) => o.nome,
            escolher: (o) => tom.mudar(t.copiar(tinta: o)),
          ),
          const SizedBox(height: 8),
          regua(
            tr('Brilho'),
            t.brilho,
            (v) => tom.mudar(t.copiar(brilho: v.abs() < .05 ? 0 : v)),
          ),
          regua(
            tr('Contraste'),
            t.contraste,
            (v) => tom.mudar(t.copiar(contraste: v.abs() < .05 ? 0 : v)),
          ),
        ],
      );
    },
  );
}
