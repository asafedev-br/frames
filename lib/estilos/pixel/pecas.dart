part of 'pixel.dart';

bool _temTrilho(BuildContext context) {
  final t = MediaQuery.sizeOf(context);
  return telaLarga(t) || (t.width >= 600 && t.width > t.height);
}

double _margemPixel(BuildContext context) =>
    telaLarga(MediaQuery.sizeOf(context)) ? 28 : 16;

double _capaPixel(Controle c, BuildContext context) =>
    c.aparencia.valor('capa') *
    (telaLarga(MediaQuery.sizeOf(context)) ? 1.05 : .72);

Color _fundoPixel(BuildContext context) =>
    Theme.of(context).colorScheme.surface;

Map<String, IconData> get _iconesPixel => {
  tr('Abrir um arquivo'): Icons.file_open_outlined,
  tr('Adicionar pasta'): Icons.create_new_folder_outlined,
  tr('Procurar de novo'): Icons.refresh_rounded,
  tr('Marcar como lida'): Icons.done_rounded,
  tr('Marcar como não lida'): Icons.remove_done_rounded,
  tr('Marcar todas como lidas'): Icons.done_all_rounded,
  tr('Marcar todas como não lidas'): Icons.remove_done_rounded,
  tr('Ver a série'): Icons.collections_bookmark_outlined,
  tr('Abrir a série'): Icons.collections_bookmark_outlined,
  tr('Ler'): Icons.auto_stories_outlined,
  tr('Continuar lendo'): Icons.auto_stories_outlined,
  tr('Editar nome, tipo e pastas'): Icons.edit_outlined,
  tr('Mover para cima'): Icons.arrow_upward_rounded,
  tr('Mover para baixo'): Icons.arrow_downward_rounded,
  tr('Pôr nas favoritas'): Icons.star_outline_rounded,
  tr('Tirar das favoritas'): Icons.star_rounded,
  tr('Pôr todas nas favoritas'): Icons.star_outline_rounded,
  tr('Tirar todas das favoritas'): Icons.star_rounded,
  tr('Pôr na tela de início'): Icons.add_to_home_screen_rounded,
  tr('Ler uma ao acaso'): Icons.casino_outlined,
  tr('Sua leitura'): Icons.calendar_month_outlined,
  tr('Organizar'): Icons.library_books_outlined,
  tr('Pôr numa coleção'): Icons.playlist_add_rounded,
  tr('Corrigir série e número'): Icons.edit_outlined,
  tr('Renomear ou juntar'): Icons.edit_outlined,
};

IconData _iconeDe(Acao a) => a.marcada
    ? Icons.check_rounded
    : a.perigo
    ? Icons.delete_outline_rounded
    : _iconesPixel[a.nome] ?? Icons.circle_outlined;

/// Folha que sobe com alça; no computador, um diálogo.
Future<void> _folhaPixel(
  BuildContext context,
  String titulo,
  List<Acao> acoes,
) async {
  Widget corpo(BuildContext folha) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
          child: Text(titulo, style: letra(22, 600)),
        ),
        for (final (i, a) in acoes.indexed)
          _Bloco(
            i: i,
            total: acoes.length,
            cor: a.marcada
                ? Theme.of(folha).colorScheme.secondaryContainer
                : null,
            antes: Icon(
              _iconeDe(a),
              color: a.perigo ? Theme.of(folha).colorScheme.error : null,
            ),
            titulo: a.nome,
            detalhe: a.detalhe,
            aoTocar: () => Navigator.pop(folha, a),
          ),
      ],
    ),
  );
  final Acao? escolhida;
  if (telaLarga(MediaQuery.sizeOf(context))) {
    escolhida = await showDialog<Acao>(
      context: context,
      builder: (folha) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.only(top: 20),
            child: corpo(folha),
          ),
        ),
      ),
    );
  } else {
    escolhida = await showModalBottomSheet<Acao>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (folha) => SafeArea(child: corpo(folha)),
    );
  }
  escolhida?.fazer();
}

/// Item de lista em bloco: os blocos vizinhos se encostam, cantos grandes só
/// nas pontas do grupo.
class _Bloco extends StatelessWidget {
  const _Bloco({
    required this.i,
    required this.total,
    required this.titulo,
    this.detalhe,
    this.antes,
    this.fim,
    this.cor,
    this.embaixo,
    this.aoTocar,
    this.aoMenu,
  });

  final int i;
  final int total;
  final String titulo;
  final String? detalhe;
  final Widget? antes;
  final Widget? fim;
  final Color? cor;
  final Widget? embaixo;
  final VoidCallback? aoTocar;
  final VoidCallback? aoMenu;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    const fora = Radius.circular(22);
    const dentro = Radius.circular(5);
    final raio = BorderRadius.vertical(
      top: i == 0 ? fora : dentro,
      bottom: i == total - 1 ? fora : dentro,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: cor ?? cores.surfaceContainerHigh,
        borderRadius: raio,
        child: InkWell(
          borderRadius: raio,
          onTap: aoTocar,
          onLongPress: aoMenu,
          onSecondaryTap: aoMenu,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
              child: Row(
                children: [
                  if (antes != null) ...[antes!, const SizedBox(width: 16)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titulo, style: letra(15.5, 600)),
                        if (detalhe != null)
                          Text(
                            detalhe!,
                            style: letra(
                              13,
                              450,
                            ).copyWith(color: cores.onSurfaceVariant),
                          ),
                        if (embaixo != null) ...[
                          const SizedBox(height: 8),
                          embaixo!,
                        ],
                      ],
                    ),
                  ),
                  if (fim != null) ...[const SizedBox(width: 8), fim!],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra de progresso com a folga do Material 3.
Widget _progresso(BuildContext context, double valor, {Color? cor}) =>
    // ignore: deprecated_member_use
    LinearProgressIndicator(
      value: valor,
      minHeight: 6,
      color: cor,
      borderRadius: BorderRadius.circular(3),
      stopIndicatorColor: cor ?? Theme.of(context).colorScheme.primary,
      trackGap: 6,
    );

/// Capa de cantos grandes com o nome embaixo.
class _PecaPixel extends StatelessWidget {
  const _PecaPixel({
    required this.c,
    required this.obra,
    required this.nome,
    required this.aoTocar,
    required this.acoes,
    this.legenda,
    this.avanco,
    this.pilha = false,
    this.lida = false,
    this.selo,
  });

  final Controle c;
  final Obra obra;
  final String nome;
  final String? legenda;
  final double? avanco;
  final bool pilha;
  final bool lida;
  final String? selo;
  final VoidCallback aoTocar;
  final List<Acao> acoes;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: aoTocar,
      onLongPress: () => unawaited(_folhaPixel(context, nome, acoes)),
      onSecondaryTapUp: (t) =>
          unawaited(menuNoPonto(context, acoes, t.globalPosition)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: Capa(c.acervo, obra, pilha: pilha)),
                if (lida)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: CircleAvatar(
                      radius: 13,
                      backgroundColor: cores.primary,
                      child: Icon(
                        Icons.done_rounded,
                        size: 18,
                        color: cores.onPrimary,
                        semanticLabel: tr('Lida'),
                      ),
                    ),
                  ),
                if (selo != null)
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: cores.secondaryContainer,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: Text(
                          selo!,
                          style: letra(
                            12,
                            750,
                          ).copyWith(color: cores.onSecondaryContainer),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: letra(13.5, 600),
            ),
          ),
          if (legenda != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                legenda!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: letra(12, 450).copyWith(color: cores.onSurfaceVariant),
              ),
            ),
          if (avanco != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
              child: _progresso(context, avanco!),
            ),
        ],
      ),
    );
  }
}

_PecaPixel _edicaoPixel(
  BuildContext context,
  Controle c,
  Obra o, {
  bool curto = true,
}) => _PecaPixel(
  c: c,
  obra: o,
  nome: rotuloDaObra(o, curto: curto),
  legenda: situacaoDaObra(c, o) ?? o.nome.serie,
  avanco: avancoDaObra(c, o),
  lida: c.lida(o) && !c.acervo.emAndamento(o),
  aoTocar: () => unawaited(_folhaDaObraPixel(context, c, o)),
  acoes: c.acoesDaEdicao(o),
);

_PecaPixel _seriePixel(Controle c, String nome, List<Obra> edicoes) =>
    _PecaPixel(
      c: c,
      obra: edicoes.first,
      nome: nome,
      pilha: edicoes.length > 1,
      legenda: resumoDaSerie(c, edicoes),
      aoTocar: () => c.ir(Secao.biblioteca, serie: nome),
      acoes: c.acoesDaSerie(nome, edicoes),
    );

/// Título de seção com a seta redonda à direita.
class _Titulo extends StatelessWidget {
  const _Titulo(this.texto, {this.aoTocar});

  final String texto;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        _margemPixel(context),
        20,
        _margemPixel(context),
        6,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(texto, style: letra(20, 600)),
            ),
          ),
          if (aoTocar != null)
            IconButton.filledTonal(
              tooltip: tr('Ver tudo'),
              onPressed: aoTocar,
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
        ],
      ),
    ),
  );
}

/// Chips para trocar de biblioteca (só quando há mais de uma).
class _ChipsDeBiblioteca extends StatelessWidget {
  const _ChipsDeBiblioteca(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    if (c.acervo.bibliotecas.length < 2) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: _margemPixel(context)),
      child: Row(
        children: [
          for (final b in <Biblioteca?>[null, ...c.acervo.bibliotecas])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(
                  b == null ? Icons.apps_rounded : Icons.folder_outlined,
                  size: 18,
                ),
                showCheckmark: false,
                label: Text(b?.nome ?? Textos.tudo),
                selected: c.acervo.atual?.id == b?.id,
                onSelected: (_) => c.trocar(b?.id),
              ),
            ),
        ],
      ),
    );
  }
}

/// Folha com os dados de uma edição.
Future<void> _folhaDaObraPixel(
  BuildContext context,
  Controle c,
  Obra obra,
) async {
  Widget corpo(BuildContext folha) {
    final cores = Theme.of(folha).colorScheme;
    void sair(VoidCallback depois) {
      Navigator.pop(folha);
      depois();
    }

    final avanco = avancoDaObra(c, obra);
    final acoes = c.acoesDaEdicao(obra).skip(1).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 110, height: 165, child: Capa(c.acervo, obra)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(obra.nome.titulo, style: letra(22, 600)),
                    const SizedBox(height: 6),
                    Text(
                      situacaoDaObra(c, obra) ?? tr('Ainda não começou'),
                      style: letra(
                        14,
                        450,
                      ).copyWith(color: cores.onSurfaceVariant),
                    ),
                    if (avanco != null) ...[
                      const SizedBox(height: 10),
                      _progresso(folha, avanco),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => sair(() => unawaited(c.ler(obra.path))),
            icon: const Icon(Icons.auto_stories_rounded),
            label: Text(avanco != null ? Textos.continuarLendo : tr('Ler')),
          ),
          const SizedBox(height: 14),
          for (final (i, a) in acoes.indexed)
            _Bloco(
              i: i,
              total: acoes.length,
              antes: Icon(_iconeDe(a)),
              titulo: a.nome,
              aoTocar: () => sair(a.fazer),
            ),
        ],
      ),
    );
  }

  if (telaLarga(MediaQuery.sizeOf(context))) {
    await showDialog<void>(
      context: context,
      builder: (folha) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.only(top: 20),
            child: corpo(folha),
          ),
        ),
      ),
    );
  } else {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (folha) => SafeArea(child: corpo(folha)),
    );
  }
}
