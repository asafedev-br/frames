import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../biblioteca/icones.dart';
import '../tema.dart';
import 'miniaturas.dart';
import 'moldura.dart';
import '../estilos/textos.dart';

/// "Ir para a página": devolve o índice escolhido, ou nulo ao fechar.
Future<int?> mostrarGrade(
  BuildContext context, {
  required Miniaturas miniaturas,
  required int total,
  required int atual,
  required Set<int> marcadas,
  bool rtl = false,
}) {
  final tema = Theme.of(context);
  final cheia = telefone(context);
  final duracao = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 240);
  return showGeneralDialog<int>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('Fechar'),
    barrierColor: Colors.black.withValues(alpha: .6),
    transitionDuration: duracao,
    transitionBuilder: (context, animacao, _, child) {
      final curva = animacao.drive(CurveTween(curve: Curves.easeOutCubic));
      return FadeTransition(
        opacity: curva,
        child: AnimatedBuilder(
          animation: curva,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, 24 * (1 - curva.value)),
            child: child,
          ),
          child: child,
        ),
      );
    },
    pageBuilder: (context, _, _) {
      final tela = MediaQuery.sizeOf(context);
      final grade = _Grade(
        miniaturas: miniaturas,
        total: total,
        atual: atual,
        marcadas: marcadas,
        rtl: rtl,
      );
      return Theme(
        data: tema,
        child: cheia
            ? Material(
                color: tema.colorScheme.surfaceContainer,
                child: SafeArea(child: grade),
              )
            : Center(
                child: SizedBox(
                  width: math.min(880, tela.width - 32),
                  height: tela.height * .85,
                  child: Superficie(raio: 24, child: grade),
                ),
              ),
      );
    },
  );
}

class _Grade extends StatefulWidget {
  const _Grade({
    required this.miniaturas,
    required this.total,
    required this.atual,
    required this.marcadas,
    required this.rtl,
  });

  /// No mangá a primeira página fica no alto à direita.
  final bool rtl;
  final Miniaturas miniaturas;
  final int total;
  final int atual;
  final Set<int> marcadas;

  @override
  State<_Grade> createState() => _GradeState();
}

class _GradeState extends State<_Grade> {
  bool _soMarcadas = false;
  ScrollController? _rolagem;

  @override
  void dispose() {
    _rolagem?.dispose();
    super.dispose();
  }

  void _ir(String texto) {
    final numero = int.tryParse(texto);
    if (numero == null) return;
    Navigator.of(context).pop(numero.clamp(1, widget.total) - 1);
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final paginas = _soMarcadas
        ? (widget.marcadas.toList()..sort())
        : List.generate(widget.total, (i) => i);
    // Com letra grande o campo desce para o título não virar uma coluna.
    final escala = MediaQuery.textScalerOf(context).scale(1);
    final apertado = escala > 1.3 && telefone(context);
    final campo = SizedBox(
      width: 108 * escala.clamp(1.0, 1.5),
      child: _campo(cores),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr('Ir para a página'),
                  style: letra(
                    20,
                    800,
                    espaco: -.01,
                  ).copyWith(color: cores.onSurface),
                ),
              ),
              if (!apertado) ...[const SizedBox(width: 8), campo],
              const SizedBox(width: 4),
              BotaoDeIcone(
                Desenho.fechar,
                dica: tr('Fechar'),
                aoTocar: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        if (apertado)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Align(alignment: Alignment.centerLeft, child: campo),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 280,
              child: Segmentado<bool>(
                opcoes: const [false, true],
                atual: _soMarcadas,
                nome: (o) => o ? tr('Marcadas') : tr('Todas|páginas'),
                escolher: (o) => setState(() {
                  _soMarcadas = o;
                  // A lista mudou: recomeça do topo.
                  _rolagem?.dispose();
                  _rolagem = o ? ScrollController() : null;
                }),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: paginas.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      defaultTargetPlatform == TargetPlatform.android ||
                              defaultTargetPlatform == TargetPlatform.iOS
                          ? tr(
                              'Nenhuma página marcada. Use o marcador no topo.',
                            )
                          : tr(
                              'Nenhuma página marcada. Use o marcador no topo ou a tecla M.',
                            ),
                      textAlign: TextAlign.center,
                      style: letra(
                        13,
                        450,
                      ).copyWith(color: cores.onSurfaceVariant),
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, limites) =>
                      _celulas(context, limites, paginas),
                ),
        ),
      ],
    );
  }

  Widget _campo(ColorScheme cores) {
    final borda = OutlineInputBorder(
      borderRadius: BorderRadius.circular(100),
      borderSide: BorderSide(color: cores.outlineVariant),
    );
    return TextField(
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.go,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textAlign: TextAlign.center,
      style: letra(14, 650).copyWith(color: cores.onSurface),
      onSubmitted: _ir,
      decoration: InputDecoration(
        isDense: true,
        hintText: tr('Número'),
        hintStyle: letra(14, 500).copyWith(color: cores.onSurfaceVariant),
        filled: true,
        fillColor: cores.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: borda,
        focusedBorder: borda.copyWith(
          borderSide: BorderSide(color: cores.primary, width: 2),
        ),
      ),
    );
  }

  Widget _celulas(
    BuildContext context,
    BoxConstraints limites,
    List<int> paginas,
  ) {
    final cores = Theme.of(context).colorScheme;
    const lado = 20.0, vao = 12.0, entre = 16.0;
    final maximo = telefone(context) ? 112.0 : 140.0;
    final util = limites.maxWidth - 2 * lado;
    final colunas = math.max(1, ((util + vao) / (maximo + vao)).ceil());
    final largura = (util - vao * (colunas - 1)) / colunas;
    final rotulo = 8 + MediaQuery.textScalerOf(context).scale(16);
    final altura = largura * 1.5 + rotulo;
    // Abre já na linha da página atual.
    _rolagem ??= ScrollController(
      initialScrollOffset: math.max(
        0,
        (widget.atual ~/ colunas) * (altura + entre) -
            (limites.maxHeight - altura) / 2,
      ),
    );
    final grade = GridView.builder(
      controller: _rolagem,
      padding: const EdgeInsets.fromLTRB(lado, 8, lado, 24),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: colunas,
        mainAxisExtent: altura,
        crossAxisSpacing: vao,
        mainAxisSpacing: entre,
      ),
      itemCount: paginas.length,
      itemBuilder: (context, n) {
        final i = paginas[n];
        final daqui = i == widget.atual;
        return Apertavel(
          autofoco: daqui,
          anel: !daqui,
          raio: BorderRadius.circular(8),
          aoTocar: () => Navigator.of(context).pop(i),
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  child: Miniatura(
                    widget.miniaturas,
                    i,
                    contorno: daqui ? cores.primary : null,
                    marcada: widget.marcadas.contains(i),
                  ),
                ),
              ),
              SizedBox(
                height: rotulo,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Text(
                    '${i + 1}',
                    style: numeral(
                      14,
                    ).copyWith(color: daqui ? cores.primary : cores.onSurface),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
    // Só a grade espelha; título e campo continuam como no resto do app.
    return Directionality(
      textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: grade,
    );
  }
}
