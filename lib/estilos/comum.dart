/// Peças sem cara própria, usadas pelo iOS e pelo Pixel Style.
library;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../acervo/acervo.dart';
import '../biblioteca/organizar.dart' show FaixaDeColecoes;
import '../biblioteca/enfeites.dart' show NaPrateleira;
import '../tema.dart';
import 'controle.dart';
import 'textos.dart';

/// Lateral só em janela larga e alta (telefone deitado não é).
bool telaLarga(Size tela) => tela.width >= 800 && tela.height >= 500;

String contar(int n, String um, String varios) => '$n ${n == 1 ? um : varios}';

String rotuloDaObra(Obra o, {bool curto = false}) =>
    curto && o.nome.numero != null
    ? tr('Edição {0}', [o.nome.numero])
    : o.nome.titulo;

/// "Página 3 de 29", "Lida" ou nada.
String? situacaoDaObra(Controle c, Obra o) {
  if (c.acervo.emAndamento(o)) {
    final m = c.acervo.progresso(o.path)!;
    return tr('Página {0} de {1}', [m.pagina + 1, m.total]);
  }
  return c.lida(o) ? tr('Lida') : null;
}

double? avancoDaObra(Controle c, Obra o) {
  if (!c.acervo.emAndamento(o)) return null;
  final m = c.acervo.progresso(o.path)!;
  return (m.pagina + 1) / m.total;
}

String resumoDaSerie(Controle c, List<Obra> edicoes) {
  final lidas = edicoes.where(c.lida).length;
  final total = contar(edicoes.length, tr('edição'), tr('edições'));
  return lidas == 0 ? total : tr('{0} de {1} lidas', [lidas, total]);
}

String resumoDaBiblioteca(Controle c) =>
    '${contar(c.series.length, tr('série'), tr('séries'))}, '
    '${contar(c.obras.length, tr('edição'), tr('edições'))}';

/// O que dizer quando há bibliotecas, mas nada na escolhida.
(String, String) semNada(Controle c) {
  final acervo = c.acervo;
  if (acervo.varrendo) {
    return (
      tr('Procurando quadrinhos'),
      tr('{0} até agora.', [acervo.achados]),
    );
  }
  return (acervo.atual?.pastas ?? acervo.pastas).isEmpty
      ? (
          tr('Falta escolher uma pasta'),
          tr('Escolha onde estão os quadrinhos. Nada é copiado nem alterado.'),
        )
      : (
          tr('Nenhum quadrinho nessas pastas'),
          tr('Formatos aceitos: CBZ, CBR, CB7, CBT, PDF, EPUB e imagens.'),
        );
}

/// Varredura em curso e pastas que sumiram, no alto das telas.
class Avisos extends StatelessWidget {
  const Avisos(this.c, {super.key, this.margem = 16});

  final Controle c;
  final double margem;

  @override
  Widget build(BuildContext context) {
    final acervo = c.acervo;
    final cores = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (acervo.varrendo)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: EdgeInsets.fromLTRB(margem, 8, margem, 0),
              child: Text(tr('Procurando quadrinhos: {0}', [acervo.achados])),
            ),
          ),
        for (final pasta in acervo.sumidasDe(acervo.atual?.id))
          Padding(
            padding: EdgeInsets.fromLTRB(margem, 8, margem, 0),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  tr(
                    'A pasta {0} não está acessível. O progresso está guardado.',
                    [p.basename(pasta)],
                  ),
                  style: TextStyle(color: cores.error),
                ),
                TextButton(
                  onPressed: acervo.varrer,
                  child: Text(tr('Tentar de novo')),
                ),
                TextButton(
                  onPressed: () =>
                      acervo.removerPasta(pasta, biblioteca: acervo.atual?.id),
                  child: Text(tr('Tirar do app')),
                ),
              ],
            ),
          ),
        if (c.secao == Secao.biblioteca &&
            c.serie == null &&
            c.busca.text.isEmpty &&
            acervo.colecoes.isNotEmpty)
          FaixaDeColecoes(acervo, margem: margem, abrir: c.organizar),
      ],
    );
  }
}

/// A cor tirada da capa, para cabeçalhos e destaques.
class CorDaCapa extends StatelessWidget {
  const CorDaCapa(this.c, this.obra, {super.key, required this.builder});

  final Controle c;
  final Obra obra;
  final Widget Function(BuildContext context, Color cor) builder;

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: c.acervo.capa(obra),
    builder: (context, pronta) =>
        builder(context, pronta.data?.cor ?? Acervo.corSemCapa),
  );
}

/// Grade de capas que cabe no espaço, com o nome embaixo.
class GradeDeCapas extends StatelessWidget {
  const GradeDeCapas({
    super.key,
    required this.quantas,
    required this.item,
    required this.largura,
    this.margem = 16,
    this.vao = 14,
    this.rodape = 48,
  });

  final int quantas;
  final IndexedWidgetBuilder item;

  /// Largura pretendida da capa; nunca menos de [_minimo] colunas.
  final double largura;
  final double margem;
  final double vao;

  /// Altura do nome e da legenda.
  final double rodape;

  static const _minimo = 3;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(margem, 8, margem, 16),
    sliver: SliverLayoutBuilder(
      builder: (context, limites) {
        final total = limites.crossAxisExtent;
        var colunas = ((total + vao) / (largura + vao)).floor();
        colunas = colunas < _minimo && total >= 300 ? _minimo : colunas;
        colunas = colunas < 2 ? 2 : colunas;
        final coluna = (total - vao * (colunas - 1)) / colunas;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: colunas,
            crossAxisSpacing: vao,
            mainAxisSpacing: vao + 4,
            mainAxisExtent:
                coluna * 1.5 + MediaQuery.textScalerOf(context).scale(rodape),
          ),
          itemCount: quantas,
          itemBuilder: item,
        );
      },
    ),
  );
}

/// A roda do mouse numa fileira deitada: anda a fileira e, na ponta, volta a
/// rolar a tela.
class RodaDaFileira {
  /// Para onde a roda está levando; soma os dentes dados em sequência.
  double? _alvo;

  void girar(
    BuildContext context,
    ScrollController rolagem,
    PointerSignalEvent e,
  ) {
    if (e is! PointerScrollEvent || !rolagem.hasClients) return;
    final d = e.scrollDelta.dy != 0 ? e.scrollDelta.dy : e.scrollDelta.dx;
    final p = rolagem.position;
    final alvo = ((_alvo ?? p.pixels) + d).clamp(
      p.minScrollExtent,
      p.maxScrollExtent,
    );
    if (alvo == p.pixels) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (_) {
      _alvo = alvo;
      if (MediaQuery.disableAnimationsOf(context)) {
        rolagem.jumpTo(alvo);
        _alvo = null;
        return;
      }
      rolagem
          .animateTo(
            alvo,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
            if (_alvo == alvo) _alvo = null;
          });
    });
  }
}

/// Fileira horizontal de capas. O mouse arrasta e a roda gira.
class Fileira extends StatefulWidget {
  const Fileira({
    super.key,
    required this.quantas,
    required this.item,
    required this.largura,
    this.margem = 16,
    this.vao = 14,
    this.rodape = 48,
  });

  final int quantas;
  final IndexedWidgetBuilder item;
  final double largura;
  final double margem;
  final double vao;
  final double rodape;

  @override
  State<Fileira> createState() => _FileiraState();
}

class _FileiraState extends State<Fileira> {
  final _rolagem = ScrollController();

  final _roda = RodaDaFileira();

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height:
        widget.largura * 1.5 +
        MediaQuery.textScalerOf(context).scale(widget.rodape) +
        20,
    child: ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
        scrollbars: false,
      ),
      child: ListView.separated(
        controller: _rolagem,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(widget.margem, 6, widget.margem, 14),
        itemCount: widget.quantas,
        separatorBuilder: (_, _) => SizedBox(width: widget.vao),
        // A roda é ouvida em cada capa: assim ganha da rolagem da tela.
        itemBuilder: (context, i) => Listener(
          onPointerSignal: (e) => _roda.girar(context, _rolagem, e),
          child: RepaintBoundary(
            child: SizedBox(
              width: widget.largura,
              child: widget.item(context, i),
            ),
          ),
        ),
      ),
    ),
  );
}

/// As telas de um tema numa pilha de verdade: a série entra por cima da aba,
/// com a transição e o gesto de voltar da plataforma imitada.
class Pilha extends StatelessWidget {
  const Pilha({
    super.key,
    required this.c,
    required this.raiz,
    required this.serie,
    required this.pagina,
  });

  final Controle c;

  /// A aba atual; a troca entre abas é animada por quem monta.
  final Widget raiz;

  /// Tela da série aberta, se houver.
  final Widget Function(String nome)? serie;

  final Page<void> Function(LocalKey chave, Widget tela) pagina;

  @override
  Widget build(BuildContext context) {
    final aberta = c.busca.text.trim().isEmpty ? c.serie : null;
    final temSerie = aberta != null && c.series.containsKey(aberta);
    return Navigator(
      pages: [
        pagina(const ValueKey('raiz'), raiz),
        if (temSerie && serie != null)
          pagina(ValueKey('serie $aberta'), serie!(aberta)),
      ],
      onDidRemovePage: (page) {
        // Voltou arrastando: o app acompanha.
        if (page.key == ValueKey('serie ${c.serie}')) c.ir(Secao.biblioteca);
      },
    );
  }
}

/// Menu no ponto do clique (botão direito e botões de opções no computador).
Future<void> menuNoPonto(
  BuildContext context,
  List<Acao> acoes,
  Offset onde,
) async {
  final tela = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final cores = Theme.of(context).colorScheme;
  final escolhida = await showMenu<Acao>(
    context: context,
    useRootNavigator: true,
    position: RelativeRect.fromRect(
      tela.globalToLocal(onde) & Size.zero,
      Offset.zero & tela.size,
    ),
    items: [
      for (final a in acoes)
        PopupMenuItem(
          value: a,
          child: Text(
            a.nome,
            style: letra(
              14,
              a.marcada ? 750 : 500,
            ).copyWith(color: a.perigo ? cores.error : cores.onSurface),
          ),
        ),
    ],
  );
  escolhida?.fazer();
}

/// O canto de baixo de um botão, para abrir um menu ali.
Offset pontoDe(BuildContext botao) {
  final caixa = botao.findRenderObject()! as RenderBox;
  return caixa.localToGlobal(Offset(0, caixa.size.height));
}

/// As vagas do que falta só aparecem com tudo à vista e em ordem de número.
List<NaPrateleira> itensDaSerie(Controle c, String nome, List<Obra> edicoes) =>
    c.filtro == Filtro.todas && c.ordem == Ordem.nome
    ? c.comFaltas(nome, edicoes)
    : [for (final o in c.daSerie(edicoes)) NaPrateleira(serie: nome, obra: o)];
