import 'package:material_ui/material_ui.dart';

import '../acervo/biblioteca.dart';
import '../tema.dart';
import 'conforto.dart';
import 'moldura.dart';
import 'tom.dart';
import 'virada.dart';
import '../estilos/textos.dart';

/// Como a página está dimensionada; [livre] é o zoom escolhido à mão.
enum Tamanho {
  inteira('Inteira'),
  largura('Largura'),
  altura('Altura'),
  real('Real'),
  livre('');

  const Tamanho(this._nome);

  final String _nome;
  String get nome => tr(_nome);
}

/// O que o painel mostra e o que ele muda. O leitor é a fonte de verdade.
class Ajustes {
  const Ajustes({
    required this.dupla,
    required this.tamanho,
    required this.transicao,
    required this.ritmo,
    required this.corDaCapa,
    this.direcao,
    this.automatica = Direcao.ocidental,
  });

  /// Sentido escolhido para este quadrinho; nulo é o automático.
  final Direcao? direcao;

  /// O que o automático dá neste quadrinho.
  final Direcao automatica;

  final bool corDaCapa;
  final bool dupla;
  final Tamanho tamanho;
  final Transicao transicao;
  final Ritmo ritmo;
}

/// Folha inferior no telefone, painel à direita no computador. A mudança vale
/// na hora, na página aberta, que fica à vista.
Future<void> mostrarAjustes(
  BuildContext context, {
  required Ajustes Function() ler,
  required void Function(bool) dupla,
  required void Function(Tamanho) tamanho,
  required void Function(Transicao) transicao,
  required void Function(Ritmo) ritmo,
  required VoidCallback verDeNovo,
  required void Function(bool) corDaCapa,
  required ThemeData Function() temaAtual,
  required void Function(Direcao?) direcao,
  required TomDaLeitura tom,
  required Conforto conforto,
}) {
  final tema = Theme.of(context);
  final parado = MediaQuery.disableAnimationsOf(context);
  final duracao = parado ? Duration.zero : const Duration(milliseconds: 300);
  Widget painel({required bool folha}) => _Painel(
    folha: folha,
    ler: ler,
    dupla: dupla,
    tamanho: tamanho,
    transicao: transicao,
    ritmo: ritmo,
    verDeNovo: verDeNovo,
    corDaCapa: corDaCapa,
    direcao: direcao,
    tom: tom,
    conforto: conforto,
  );
  // O destaque pode mudar com o painel aberto.
  Widget vestido(Widget child) => _Vestido(temaAtual: temaAtual, child: child);
  if (telefone(context)) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      barrierColor: Colors.transparent,
      backgroundColor: tema.colorScheme.surfaceContainer,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .6,
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: duracao,
        reverseDuration: duracao,
      ),
      builder: (_) => vestido(painel(folha: true)),
    );
  }
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('Fechar os ajustes'),
    barrierColor: Colors.transparent,
    transitionDuration: duracao,
    transitionBuilder: (context, animacao, _, child) => SlideTransition(
      position: animacao.drive(
        Tween(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
      ),
      child: child,
    ),
    pageBuilder: (context, _, _) => vestido(
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 340,
              height: double.infinity,
              child: Material(
                color: tema.colorScheme.surfaceContainer,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(color: tema.colorScheme.outlineVariant),
                ),
                child: painel(folha: false),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Tema do leitor lido de novo a cada mudança feita no painel.
class _Vestido extends StatefulWidget {
  const _Vestido({required this.temaAtual, required this.child});

  final ThemeData Function() temaAtual;
  final Widget child;

  static void refazer(BuildContext context) =>
      context.findAncestorStateOfType<_VestidoState>()?.refazer();

  @override
  State<_Vestido> createState() => _VestidoState();
}

class _VestidoState extends State<_Vestido> {
  void refazer() => setState(() {});

  @override
  Widget build(BuildContext context) =>
      Theme(data: widget.temaAtual(), child: widget.child);
}

class _Painel extends StatefulWidget {
  const _Painel({
    required this.folha,
    required this.ler,
    required this.dupla,
    required this.tamanho,
    required this.transicao,
    required this.ritmo,
    required this.verDeNovo,
    required this.corDaCapa,
    required this.direcao,
    required this.tom,
    required this.conforto,
  });

  final Conforto conforto;
  final TomDaLeitura tom;
  final void Function(Direcao?) direcao;
  final void Function(bool) corDaCapa;
  final bool folha;
  final Ajustes Function() ler;
  final void Function(bool) dupla;
  final void Function(Tamanho) tamanho;
  final void Function(Transicao) transicao;
  final void Function(Ritmo) ritmo;
  final VoidCallback verDeNovo;

  @override
  State<_Painel> createState() => _PainelState();
}

class _PainelState extends State<_Painel> {
  void _mudar(VoidCallback acao) {
    acao();
    setState(() {});
    _Vestido.refazer(context);
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final a = widget.ler();
    Widget grupo(String titulo, Widget opcoes, {Widget? ao}) => Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 32),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  titulo,
                  style: letra(13, 700).copyWith(color: cores.onSurface),
                ),
                ?ao,
              ],
            ),
          ),
          const SizedBox(height: 6),
          opcoes,
        ],
      ),
    );
    return Column(
      mainAxisSize: widget.folha ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.folha)
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                color: cores.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr('Ajustes de leitura'),
                  style: letra(
                    20,
                    800,
                    espaco: -.01,
                  ).copyWith(color: cores.onSurface),
                ),
              ),
              Material(
                color: repouso(cores),
                shape: const StadiumBorder(),
                child: BotaoDeTexto(
                  tr('Pronto'),
                  aoTocar: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Text(
            tr('A mudança vale na hora, na página aberta.'),
            style: letra(13, 450).copyWith(color: cores.onSurfaceVariant),
          ),
        ),
        Divider(height: 1, thickness: 1, color: cores.outlineVariant),
        Flexible(
          fit: widget.folha ? FlexFit.loose : FlexFit.tight,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                grupo(
                  tr('Páginas na tela'),
                  Segmentado<bool>(
                    opcoes: const [false, true],
                    atual: a.dupla,
                    nome: (o) => o ? tr('Duas') : tr('Uma'),
                    escolher: (o) => _mudar(() => widget.dupla(o)),
                  ),
                ),
                grupo(
                  tr('Sentido da leitura'),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Segmentado<Direcao?>(
                        opcoes: const [null, Direcao.ocidental, Direcao.manga],
                        atual: a.direcao,
                        nome: (o) => switch (o) {
                          null => tr('Automático'),
                          Direcao.ocidental => tr('HQ'),
                          Direcao.manga => tr('Mangá'),
                          // Ainda não é oferecido: lê como HQ.
                          Direcao.webtoon => tr('Webtoon'),
                        },
                        escolher: (o) => _mudar(() => widget.direcao(o)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (a.direcao ?? a.automatica) == Direcao.manga
                            ? tr('Da direita para a esquerda.')
                            : tr('Da esquerda para a direita.'),
                        style: letra(
                          13,
                          450,
                        ).copyWith(color: cores.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                grupo(
                  tr('Tamanho da página'),
                  Segmentado<Tamanho>(
                    opcoes: const [
                      Tamanho.inteira,
                      Tamanho.largura,
                      Tamanho.altura,
                      Tamanho.real,
                    ],
                    atual: a.tamanho,
                    nome: (o) => o.nome,
                    escolher: (o) => _mudar(() => widget.tamanho(o)),
                  ),
                ),
                grupo(tr('Conforto'), GrupoDoConforto(widget.conforto)),
                grupo(tr('Cor da página'), GrupoDoTom(widget.tom)),
                grupo(
                  tr('Virada de página'),
                  _viradas(a),
                  ao: Material(
                    type: MaterialType.transparency,
                    child: BotaoDeTexto(
                      tr('Ver de novo'),
                      aoTocar: widget.verDeNovo,
                    ),
                  ),
                ),
                grupo(
                  tr('Velocidade'),
                  Segmentado<Ritmo>(
                    opcoes: const [Ritmo.calmo, Ritmo.normal, Ritmo.rapido],
                    atual: a.ritmo,
                    nome: (o) => o.nome,
                    escolher: (o) => _mudar(() => widget.ritmo(o)),
                  ),
                ),
                grupo(
                  tr('Cor do leitor'),
                  Segmentado<bool>(
                    opcoes: const [false, true],
                    atual: a.corDaCapa,
                    nome: (o) => o ? tr('Tirada da capa') : tr('Do app'),
                    escolher: (o) => _mudar(() => widget.corDaCapa(o)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Os efeitos em duas colunas, como um grupo só: canto grande apenas por
  /// fora. Todos ficam na árvore.
  Widget _viradas(Ajustes a) {
    const opcoes = Transicao.values;
    final linhas = (opcoes.length + 1) ~/ 2;
    Widget opcao(int i) {
      final linha = i ~/ 2, direita = i.isOdd;
      Radius canto(bool fora) => fora ? Opcao.fora : Opcao.dentro;
      return Expanded(
        child: Opcao(
          opcoes[i].nome,
          escolhida: opcoes[i] == a.transicao,
          cantos: BorderRadius.only(
            topLeft: canto(linha == 0 && !direita),
            topRight: canto(linha == 0 && direita),
            bottomLeft: canto(linha == linhas - 1 && !direita),
            bottomRight: canto(linha == linhas - 1 && direita),
          ),
          aoTocar: () => _mudar(() => widget.transicao(opcoes[i])),
        ),
      );
    }

    return Column(
      children: [
        for (var l = 0; l < linhas; l++) ...[
          if (l > 0) const SizedBox(height: 2),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                opcao(2 * l),
                const SizedBox(width: 2),
                if (2 * l + 1 < opcoes.length)
                  opcao(2 * l + 1)
                else
                  const Spacer(),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
