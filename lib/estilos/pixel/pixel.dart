/// Tema Pixel Style (Material 3): barra de navegação com indicador no
/// telefone, trilho no computador, barra superior que rola, botão flutuante,
/// chips, folhas, cor dinâmica e a troca de telas em fade through.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../acervo/acervo.dart';
import '../../apoio.dart';
import '../../atualizacao.dart';
import '../../aparencia.dart';
import '../../aparencia/painel.dart' show EsbocoDoTema;
import '../../biblioteca/capa.dart';
import '../../biblioteca/enfeites.dart' show NaPrateleira;
import '../../biblioteca/icones.dart' show Marca;
import '../../tema.dart';
import '../comum.dart';
import '../controle.dart';
import '../estilo.dart';
import '../perfil.dart';
import '../textos.dart';
import 'cores_pixel.dart';

part 'ajustes.dart';
part 'pecas.dart';
part 'telas.dart';

class EstiloPixel extends EstiloDoApp {
  const EstiloPixel();

  @override
  bool get ajustesEmTela => true;

  @override
  Widget casca(BuildContext context, Controle c, Size tela) => ComImpressao(
    impressao: const Impressao(papel: 'liso', raio: 18),
    child: _CascaPixel(c, tela),
  );

  @override
  Widget inicio(BuildContext context, Controle c) => _InicioPixel(c);

  @override
  Widget biblioteca(BuildContext context, Controle c) => _BibliotecaPixel(c);

  @override
  Widget serie(BuildContext context, Controle c, String nome) =>
      _SeriePixel(c, nome);

  @override
  Widget ajustes(BuildContext context, Controle c) => _AjustesPixel(c);

  @override
  Widget vazio(BuildContext context, Controle c) => _VazioPixel(c);

  @override
  Future<void> folha(BuildContext context, String titulo, List<Acao> acoes) =>
      _folhaPixel(context, titulo, acoes);
}

List<(Secao, IconData, IconData, String)> get _destinos => [
  (Secao.lendo, Icons.home_outlined, Icons.home_rounded, Textos.inicio),
  (
    Secao.biblioteca,
    Icons.collections_bookmark_outlined,
    Icons.collections_bookmark_rounded,
    Textos.biblioteca,
  ),
  (
    Secao.recentes,
    Icons.history_rounded,
    Icons.history_rounded,
    tr('Recentes'),
  ),
  (
    Secao.ajustes,
    Icons.settings_outlined,
    Icons.settings_rounded,
    Textos.configuracoes,
  ),
];

class _CascaPixel extends StatelessWidget {
  const _CascaPixel(this.c, this.tela);

  final Controle c;
  final Size tela;

  int get _atual => switch (c.secao) {
    Secao.lendo => 0,
    Secao.biblioteca || Secao.estante => 1,
    Secao.recentes => 2,
    Secao.ajustes => 3,
  };

  Widget _raiz(BuildContext context) {
    const estilo = EstiloPixel();
    if (c.secao == Secao.ajustes) return estilo.ajustes(context, c);
    if (c.acervo.bibliotecas.isEmpty) return estilo.vazio(context, c);
    if (c.obras.isEmpty) return _SemNadaPixel(c);
    return switch (c.secao) {
      Secao.lendo => estilo.inicio(context, c),
      Secao.recentes => _RecentesPixel(c),
      _ => estilo.biblioteca(context, c),
    };
  }

  Widget _trilho(BuildContext context) {
    final tem = c.obras.isNotEmpty;
    return NavigationRail(
      backgroundColor: Colors.transparent,
      minWidth: 100,
      selectedIndex: _atual,
      onDestinationSelected: (i) => c.ir(_destinos[i].$1),
      labelType: NavigationRailLabelType.all,
      scrollable: true,
      leading: Column(
        children: [
          const SizedBox(height: 8),
          const Marca(tamanho: 34),
          const SizedBox(height: 16),
          FloatingActionButton(
            heroTag: null,
            elevation: 0,
            tooltip: tem ? Textos.continuarLendo : Textos.adicionarPasta,
            onPressed: () =>
                unawaited(tem ? c.ler(c.destaque.path) : c.adicionarPasta()),
            child: Icon(
              tem
                  ? Icons.auto_stories_rounded
                  : Icons.create_new_folder_rounded,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
      trailing: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            IconButton(
              tooltip: Textos.pastasEArquivos,
              icon: const Icon(Icons.folder_open_rounded),
              onPressed: () => unawaited(
                _folhaPixel(context, Textos.pastasEArquivos, c.acoesDePastas()),
              ),
            ),
            const SizedBox(height: 8),
            PerfilFlutuante(
              aparencia: c.aparencia,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: AvatarDoPerfil(aparencia: c.aparencia),
              ),
            ),
          ],
        ),
      ),
      destinations: [
        for (final (_, icone, cheio, nome) in _destinos)
          NavigationRailDestination(
            icon: Icon(icone),
            selectedIcon: Icon(cheio),
            label: Text(nome),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final temBiblioteca = c.acervo.bibliotecas.isNotEmpty;
    final largo = telaLarga(tela);
    // Telefone deitado também usa o trilho.
    final trilho =
        temBiblioteca &&
        (largo || (tela.width >= 600 && tela.width > tela.height));
    final pilha = Pilha(
      c: c,
      // Fade through: a aba que entra surge sobre o fundo.
      raiz: _Entrada(
        // O fundo atrás da aba, que é o que o véu imita.
        fundo: cores.surface,
        child: KeyedSubtree(
          key: ValueKey(
            '$temBiblioteca ${switch (c.secao) {
              Secao.estante => Secao.biblioteca,
              final s => s,
            }}',
          ),
          child: Builder(builder: _raiz),
        ),
      ),
      serie: (nome) => _SeriePixel(c, nome),
      pagina: (chave, tela) => MaterialPage<void>(key: chave, child: tela),
    );
    final barra = temBiblioteca && !trilho;
    return Scaffold(
      // Com trilho o conteúdo é um painel claro sobre um fundo um tom acima.
      backgroundColor: trilho ? cores.surfaceContainer : null,
      body: trilho
          ? SafeArea(
              right: false,
              bottom: false,
              child: Row(
                children: [
                  _trilho(context),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8, right: 8),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                        child: pilha,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : pilha,
      bottomNavigationBar: barra
          ? NavigationBar(
              selectedIndex: _atual,
              onDestinationSelected: (i) => c.ir(_destinos[i].$1),
              destinations: [
                for (final (_, icone, cheio, nome) in _destinos)
                  NavigationDestination(
                    icon: Icon(icone),
                    selectedIcon: Icon(cheio),
                    label: nome,
                  ),
              ],
            )
          : null,
    );
  }
}

/// A aba nova surge de trás de um véu na cor do fundo. Esmaecer a tela em si
/// pedia camadas do tamanho da janela, e ampliar a aba redesenhava todo o
/// texto a cada quadro: em 4K os dois passavam de 16 ms.
class _Entrada extends StatelessWidget {
  const _Entrada({required this.fundo, required this.child});

  final Color fundo;
  final KeyedSubtree child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    // Aba nova, animação nova.
    key: child.key,
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 210),
    curve: Easing.emphasizedDecelerate,
    child: child,
    builder: (context, t, child) => Stack(
      fit: StackFit.passthrough,
      children: [
        child!,
        if (t < 1)
          Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(color: fundo.withValues(alpha: 1 - t)),
            ),
          ),
      ],
    ),
  );
}
