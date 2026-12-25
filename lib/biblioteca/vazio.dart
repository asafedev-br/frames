import 'package:material_ui/material_ui.dart';

import '../acervo/acervo.dart';
import '../aparencia.dart';
import '../estilos/textos.dart';
import '../tema.dart';
import 'icones.dart';
import 'icones_novos.dart';

/// A primeira tela do tema Frames: resolve tipo, visual e onde estão os
/// quadrinhos.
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
    final cores = Theme.of(context).colorScheme;
    return ColoredBox(
      color: cores.surface,
      child: LayoutBuilder(
        builder: (context, limites) {
          final margem = limites.maxWidth < 500 ? 20.0 : 40.0;
          return SingleChildScrollView(
            padding: EdgeInsets.all(margem),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (limites.maxHeight - 2 * margem).clamp(
                  0,
                  double.infinity,
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Sobra altura para o botão aparecer sem rolar.
                      if (limites.maxHeight >= 520) ...[
                        ExcludeSemantics(
                          child: Image.asset(
                            'assets/icone/marca-grande.png',
                            width: 96,
                            height: 96,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      ..._chamada(context, limites.maxWidth < 500),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _chamada(BuildContext context, bool estreito) {
    final cores = Theme.of(context).colorScheme;
    final apagado = cores.onSurfaceVariant;
    Widget rotulo(String texto) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(texto, style: letra(14, 700).copyWith(color: apagado)),
    );
    return [
      Text(
        Textos.semQuadrinhos,
        style: letra(estreito ? 28 : 36, 850, altura: 1.1, espaco: -.025),
      ),
      const SizedBox(height: 10),
      Text(
        // No telefone não há o que arrastar.
        switch (Theme.of(context).platform) {
          TargetPlatform.android ||
          TargetPlatform.iOS => Textos.semQuadrinhosNoToque,
          _ => Textos.semQuadrinhosFrase,
        },
        style: letra(15, 450, altura: 1.45).copyWith(color: apagado),
      ),
      rotulo(tr('O que você vai guardar')),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (d, nome) in [
            (Direcao.ocidental, tr('HQ')),
            (Direcao.manga, tr('Mangá')),
            (Direcao.webtoon, tr('Webtoon')),
          ])
            ChoiceChip(
              label: Text(nome),
              selected: _tipo == d,
              onSelected: (_) => setState(() => _tipo = d),
            ),
        ],
      ),
      const SizedBox(height: 24),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          FilledButton.icon(
            onPressed: () => widget.aoAdicionar(_tipo),
            icon: const IconeNovo(Glifo.adicionar),
            label: Text(tr('Adicionar pasta')),
          ),
          OutlinedButton.icon(
            onPressed: widget.aoAbrir,
            icon: const Icone(Desenho.abrir),
            label: Text(tr('Abrir um arquivo')),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Text(
        tr('Abre CBZ, CBR, CB7, CBT, PDF, EPUB e pastas de imagens.'),
        style: letra(13, 450).copyWith(color: apagado),
      ),
      rotulo(Textos.tema),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final j in Jeito.values)
            ChoiceChip(
              label: Text(j.nome),
              selected: widget.aparencia.jeito == j,
              onSelected: (_) => widget.aparencia.escolherTema(j),
            ),
          ActionChip(
            label: Text(Textos.configuracoes),
            onPressed: widget.aoAparencia,
          ),
        ],
      ),
    ];
  }
}
