/// Tema Cinema: a capa projetada de ponta a ponta, título enorme, e tudo mais
/// em película. O menu é só texto. Tocar num fotograma põe a edição na tela.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../acervo/acervo.dart';
import '../../biblioteca/capa.dart';
import '../../biblioteca/enfeites.dart' show NaPrateleira;
import '../../biblioteca/icones.dart' show Marca;
import '../../biblioteca/icones_novos.dart';
import '../../tema.dart';
import '../comum.dart';
import '../controle.dart';
import '../estilo.dart';
import '../kit.dart';
import '../perfil.dart';
import '../textos.dart';

part 'pecas.dart';
part 'telas.dart';

class EstiloCinema extends EstiloDoApp {
  const EstiloCinema();

  @override
  bool get ajustesEmTela => true;

  @override
  Widget casca(BuildContext context, Controle c, Size tela) => ComImpressao(
    impressao: const Impressao(papel: 'liso', raio: 0),
    child: Scaffold(
      body: Pilha(
        c: c,
        raiz: KeyedSubtree(
          key: ValueKey((c.acervo.bibliotecas.isEmpty, c.secao)),
          child: Builder(
            builder: (context) => raizDoTema(
              context,
              c,
              this,
              semNada: (_) => _SemNadaCinema(c),
              recentes: (_) => _RecentesCinema(c),
            ),
          ),
        ),
        serie: (nome) => serie(context, c, nome),
        pagina: (chave, tela) => MaterialPage<void>(key: chave, child: tela),
      ),
    ),
  );

  @override
  Widget inicio(BuildContext context, Controle c) => _InicioCinema(c);

  @override
  Widget biblioteca(BuildContext context, Controle c) => _BibliotecaCinema(c);

  @override
  Widget serie(BuildContext context, Controle c, String nome) =>
      _SerieCinema(c, nome);

  @override
  Widget ajustes(BuildContext context, Controle c) => _AjustesCinema(c);

  @override
  Widget vazio(BuildContext context, Controle c) => _VazioCinema(c);

  @override
  Future<void> folha(BuildContext context, String titulo, List<Acao> acoes) =>
      _ficha(context, titulo, acoes);
}

/// Telefone em pé: o menu desce para o pé da tela.
bool _menuEmbaixo(BuildContext context) {
  final t = MediaQuery.sizeOf(context);
  return !telaLarga(t) && t.width < 600;
}

double _margem(BuildContext context) {
  final t = MediaQuery.sizeOf(context);
  return telaLarga(t) ? 56 : 20;
}

/// Toda tela é uma sala: a projeção ao fundo, o menu e o conteúdo.
class _Sala extends StatelessWidget {
  const _Sala(this.c, {required this.child, this.projetada});

  final Controle c;

  /// A capa ao fundo; nula é a sala apagada.
  final Obra? projetada;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final tem = c.acervo.bibliotecas.isNotEmpty;
    final embaixo = _menuEmbaixo(context);
    final bordas = MediaQuery.paddingOf(context);
    return Material(
      color: cores.surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (projetada != null) _Projecao(c, projetada!),
          Column(
            children: [
              if (!embaixo && tem) _Menu(c) else SizedBox(height: bordas.top),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  removeBottom: embaixo && tem,
                  child: child,
                ),
              ),
              if (embaixo && tem) _MenuDoPe(c),
            ],
          ),
        ],
      ),
    );
  }
}

/// O menu de palavras, no alto.
class _Menu extends StatelessWidget {
  const _Menu(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final bordas = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        _margem(context) + bordas.left,
        bordas.top + (largo ? 16 : 2),
        _margem(context) - 10 + bordas.right,
        largo ? 10 : 0,
      ),
      child: Row(
        children: [
          Marca(tamanho: largo ? 34 : 28),
          SizedBox(width: largo ? 36 : 20),
          Expanded(
            child: Row(
              children: [
                for (final (secao, _, nome) in destinos)
                  Flexible(
                    child: Padding(
                      padding: EdgeInsets.only(right: largo ? 30 : 18),
                      child: _Palavra(
                        nome,
                        tamanho: largo ? 18 : 15,
                        escolhida: destinoAtual(c, secao),
                        aoTocar: () => c.ir(secao),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (largo)
            SizedBox(width: 260, child: _BuscaCinema(c))
          else
            IconButton(
              tooltip: Textos.buscar,
              onPressed: c.buscar,
              icon: const Icon(Icons.search_rounded),
            ),
          const SizedBox(width: 6),
          ..._pastasEPerfil(context, c),
        ],
      ),
    );
  }
}

List<Widget> _pastasEPerfil(BuildContext context, Controle c) => [
  IconButton(
    tooltip: Textos.pastasEArquivos,
    icon: const IconeNovo(Glifo.pasta),
    onPressed: () =>
        unawaited(_ficha(context, Textos.pastasEArquivos, c.acoesDePastas())),
  ),
  PerfilFlutuante(
    aparencia: c.aparencia,
    child: Padding(
      padding: const EdgeInsets.all(7),
      child: AvatarDoPerfil(aparencia: c.aparencia, tamanho: 34),
    ),
  ),
];

class _MenuDoPe extends StatelessWidget {
  const _MenuDoPe(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surface,
    child: SafeArea(
      top: false,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: LayoutBuilder(
            // Encolhe as quatro juntas, nunca uma só.
            builder: (context, caixa) => FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: caixa.maxWidth),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final (secao, _, nome) in destinos)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: _Palavra(
                          nome,
                          tamanho: 14.5,
                          escolhida: destinoAtual(c, secao),
                          aoTocar: () => c.ir(secao),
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
  );
}
