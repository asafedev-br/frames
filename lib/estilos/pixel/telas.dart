part of 'pixel.dart';

/// Busca em pílula com o perfil dentro, como nos apps do Pixel.
class _BuscaPixel extends StatelessWidget {
  const _BuscaPixel(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Material(
        color: cores.surfaceContainerHigh,
        shape: const StadiumBorder(),
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              const SizedBox(width: 18),
              Icon(Icons.search_rounded, color: cores.onSurfaceVariant),
              const SizedBox(width: 14),
              Expanded(
                child: TextField(
                  controller: c.busca,
                  focusNode: c.focoDaBusca,
                  onTap: c.secao == Secao.biblioteca ? null : c.buscar,
                  onChanged: (_) => c.buscar(),
                  textInputAction: TextInputAction.search,
                  style: letra(16, 500),
                  decoration: InputDecoration(
                    hintText: tr('Buscar no acervo'),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              if (c.busca.text.isNotEmpty)
                IconButton(
                  tooltip: tr('Limpar busca'),
                  onPressed: c.limparBusca,
                  icon: const Icon(Icons.close_rounded),
                ),
              PerfilFlutuante(
                aparencia: c.aparencia,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: AvatarDoPerfil(aparencia: c.aparencia),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

/// Estrutura comum: rolagem com barra superior e botão flutuante.
class _TelaPixel extends StatelessWidget {
  const _TelaPixel({required this.chave, required this.slivers, this.botao});

  final String chave;
  final List<Widget> slivers;
  final Widget? botao;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _fundoPixel(context),
    // Com trilho o botão principal já está nele.
    floatingActionButton: _temTrilho(context) ? null : botao,
    body: CustomScrollView(
      key: PageStorageKey('pixel $chave'),
      slivers: [
        ...slivers,
        const SliverPadding(padding: EdgeInsets.only(bottom: 96)),
      ],
    ),
  );
}

/// Barra superior grande, com o título à esquerda, que encolhe ao rolar.
Widget _barraGrande(
  BuildContext context,
  String titulo, {
  List<Widget> acoes = const [],
}) => SliverAppBar.large(
  backgroundColor: _fundoPixel(context),
  automaticallyImplyLeading: false,
  title: Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
  actions: [...acoes, const SizedBox(width: 8)],
);

/// Pastas e perfil, quando não há trilho.
List<Widget> _acoesPixel(BuildContext context, Controle c) => [
  if (!_temTrilho(context)) ...[
    IconButton(
      tooltip: Textos.pastasEArquivos,
      icon: const Icon(Icons.folder_open_rounded),
      onPressed: () => unawaited(
        _folhaPixel(context, Textos.pastasEArquivos, c.acoesDePastas()),
      ),
    ),
    PerfilFlutuante(
      aparencia: c.aparencia,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: AvatarDoPerfil(aparencia: c.aparencia, tamanho: 32),
      ),
    ),
  ],
];

class _InicioPixel extends StatelessWidget {
  const _InicioPixel(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final margem = _margemPixel(context);
    final largura = _capaPixel(c, context);
    final destaque = c.destaque;
    final seguir = c.aSeguir().take(12).toList();
    final lendo = c.acervo
        .lendoDe(c.acervo.atual?.id)
        .where((o) => o.path != destaque.path)
        .toList();
    final series = c.series.entries.toList();
    Widget fileira(List<Obra> obras) => SliverToBoxAdapter(
      child: Fileira(
        quantas: obras.length,
        largura: largura,
        margem: margem,
        vao: 10,
        rodape: 56,
        item: (context, i) {
          final o = obras[i];
          return _PecaPixel(
            c: c,
            obra: o,
            nome: o.nome.serie,
            legenda: situacaoDaObra(c, o),
            avanco: avancoDaObra(c, o),
            selo: o.nome.numero == null ? null : '${o.nome.numero}',
            aoTocar: () => unawaited(_folhaDaObraPixel(context, c, o)),
            acoes: c.acoesDaEdicao(o),
          );
        },
      ),
    );
    return _TelaPixel(
      chave: 'inicio',
      botao: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => unawaited(c.ler(destaque.path)),
        icon: const Icon(Icons.auto_stories_rounded),
        label: Text(Textos.continuar),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(margem, 10, margem, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: _BuscaPixel(c),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(child: Avisos(c, margem: margem)),
        const SliverPadding(padding: EdgeInsets.only(top: 4)),
        SliverToBoxAdapter(child: _ChipsDeBiblioteca(c)),
        _Titulo(Textos.continuarLendo),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: margem),
            child: _CartaoPixel(c, destaque),
          ),
        ),
        if (seguir.isNotEmpty) ...[_Titulo(Textos.aSeguir), fileira(seguir)],
        if (lendo.isNotEmpty) ...[_Titulo(Textos.emAndamento), fileira(lendo)],
        _Titulo(Textos.suasSeries, aoTocar: () => c.ir(Secao.biblioteca)),
        SliverToBoxAdapter(
          child: Fileira(
            quantas: series.length,
            largura: largura,
            margem: margem,
            vao: 10,
            rodape: 56,
            item: (context, i) =>
                _seriePixel(c, series[i].key, series[i].value),
          ),
        ),
      ],
    );
  }
}

/// O cartão tonal com o número enorme.
class _CartaoPixel extends StatelessWidget {
  const _CartaoPixel(this.c, this.obra);

  final Controle c;
  final Obra obra;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final frente = cores.onPrimaryContainer;
    final avanco = avancoDaObra(c, obra);
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final capa = largo ? 180.0 : 112.0;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: Material(
          color: cores.primaryContainer,
          borderRadius: BorderRadius.circular(32),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => unawaited(c.ler(obra.path)),
            onLongPress: () => unawaited(
              _folhaPixel(context, obra.nome.titulo, c.acoesDaEdicao(obra)),
            ),
            child: Padding(
              padding: EdgeInsets.all(largo ? 22 : 16),
              child: Row(
                children: [
                  SizedBox(
                    width: capa,
                    height: capa * 1.5,
                    child: Capa(key: ValueKey(obra.path), c.acervo, obra),
                  ),
                  SizedBox(width: largo ? 28 : 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          obra.nome.serie,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: letra(
                            largo ? 30 : 20,
                            600,
                            altura: 1.15,
                          ).copyWith(color: frente),
                        ),
                        if (obra.nome.numero != null)
                          FittedBox(
                            child: Text(
                              '${obra.nome.numero}',
                              style: letra(
                                largo ? 72 : 46,
                                800,
                                altura: 1.05,
                                espaco: -.03,
                              ).copyWith(color: frente),
                            ),
                          ),
                        const SizedBox(height: 6),
                        Text(
                          situacaoDaObra(c, obra) ?? tr('Ainda não começou'),
                          style: letra(13.5, 500).copyWith(color: frente),
                        ),
                        if (avanco != null) ...[
                          const SizedBox(height: 10),
                          _progresso(context, avanco),
                        ],
                        if (largo) ...[
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () => unawaited(c.ler(obra.path)),
                                icon: const Icon(Icons.auto_stories_rounded),
                                label: Text(
                                  avanco != null ? Textos.continuar : tr('Ler'),
                                ),
                              ),
                              FilledButton.tonal(
                                onPressed: () => c.ir(
                                  Secao.biblioteca,
                                  serie: c.nomeDaSerie(obra),
                                ),
                                child: Text(tr('Ver a série')),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip de ordenação e chips de filtro.
class _ChipsPixel extends StatelessWidget {
  const _ChipsPixel(this.c, {required this.naSerie});

  final Controle c;
  final bool naSerie;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        Builder(
          builder: (botao) => ActionChip(
            avatar: const Icon(Icons.swap_vert_rounded, size: 18),
            label: Text(naSerie ? c.ordem.naSerie : c.ordem.naBiblioteca),
            onPressed: () => unawaited(
              menuNoPonto(
                botao,
                c.acoesDeOrdem(naSerie: naSerie),
                pontoDe(botao),
              ),
            ),
          ),
        ),
        for (final f in Filtro.values)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: FilterChip(
              label: Text(f.nome),
              selected: c.filtro == f,
              onSelected: (_) => c.filtrar(f),
            ),
          ),
      ],
    ),
  );
}

class _BibliotecaPixel extends StatelessWidget {
  const _BibliotecaPixel(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final margem = _margemPixel(context);
    final largura = _capaPixel(c, context);
    final Achados(:series, :soltas, :semFiltro) = c.achar();
    final repete = semFiltro && c.obras.length == c.series.length;
    return _TelaPixel(
      chave: 'biblioteca',
      botao: FloatingActionButton(
        heroTag: null,
        tooltip: Textos.adicionarPasta,
        onPressed: () => unawaited(c.adicionarPasta()),
        child: const Icon(Icons.add_rounded),
      ),
      slivers: [
        _barraGrande(
          context,
          c.acervo.atual?.nome ?? Textos.biblioteca,
          acoes: _acoesPixel(context, c),
        ),
        SliverToBoxAdapter(child: Avisos(c, margem: margem)),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(margem, 0, margem, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resumoDaBiblioteca(c),
                  style: letra(14, 450).copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                _BuscaPixel(c),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(child: _ChipsDeBiblioteca(c)),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(margem, 6, margem, 0),
            child: _ChipsPixel(c, naSerie: false),
          ),
        ),
        if (series.isEmpty && soltas.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Text(
                c.busca.text.trim().isEmpty
                    ? tr('Nada em {0} por enquanto.', [c.filtro.nome])
                    : tr('Nada com "{0}".', [c.busca.text.trim()]),
                textAlign: TextAlign.center,
                style: letra(17, 600),
              ),
            ),
          ),
        if (series.isNotEmpty) ...[
          _Titulo(Textos.series),
          GradeDeCapas(
            largura: largura,
            margem: margem,
            vao: 10,
            rodape: 52,
            quantas: series.length,
            item: (context, i) =>
                _seriePixel(c, series[i].key, series[i].value),
          ),
        ],
        if (soltas.isNotEmpty && !repete) ...[
          _Titulo(semFiltro ? Textos.todasAsEdicoes : Textos.edicoes),
          GradeDeCapas(
            largura: largura,
            margem: margem,
            vao: 10,
            rodape: 62,
            quantas: soltas.length,
            item: (context, i) =>
                _edicaoPixel(context, c, soltas[i], curto: false),
          ),
        ],
      ],
    );
  }
}

class _RecentesPixel extends StatelessWidget {
  const _RecentesPixel(this.c);

  final Controle c;

  int _lidaEm(Obra o) =>
      c.acervo.progresso(o.path)?.quando.millisecondsSinceEpoch ?? 0;

  @override
  Widget build(BuildContext context) {
    final margem = _margemPixel(context);
    final abertas = c.obras.where((o) => _lidaEm(o) > 0).toList()
      ..sort((a, b) => _lidaEm(b) - _lidaEm(a));
    final novas = [...c.obras]
      ..sort((a, b) => b.modificado.compareTo(a.modificado));
    Widget grade(List<Obra> obras) => GradeDeCapas(
      largura: _capaPixel(c, context),
      margem: margem,
      vao: 10,
      rodape: 62,
      quantas: obras.length,
      item: (context, i) => _edicaoPixel(context, c, obras[i], curto: false),
    );
    return _TelaPixel(
      chave: 'recentes',
      slivers: [
        _barraGrande(context, tr('Recentes'), acoes: _acoesPixel(context, c)),
        if (abertas.isNotEmpty) ...[
          _Titulo(tr('Lidas por último')),
          grade(abertas.take(12).toList()),
        ],
        _Titulo(tr('Adicionadas por último')),
        grade(novas.take(60).toList()),
      ],
    );
  }
}

/// A série. Sem cor escolhida, a tela se tinge com a cor da capa.
class _SeriePixel extends StatelessWidget {
  const _SeriePixel(this.c, this.nome);

  final Controle c;
  final String nome;

  @override
  Widget build(BuildContext context) {
    final edicoes = c.series[nome];
    if (edicoes == null) return ColoredBox(color: _fundoPixel(context));
    if (!c.aparencia.corDoFrames && c.aparencia.corEscolhida != null) {
      return _corpo(context, edicoes);
    }
    final alvo = c.continuar(edicoes);
    return CorDaCapa(
      c,
      alvo,
      builder: (context, cor) {
        final tema = Theme.of(context);
        final cores = coresPixel(
          cor == Acervo.corSemCapa ? tema.colorScheme.primary : cor,
          tema.brightness,
        );
        return AnimatedTheme(
          data: temaPixelDe(cores, Estilo.de(context)),
          child: Builder(builder: (context) => _corpo(context, edicoes)),
        );
      },
    );
  }

  Widget _cabeca(BuildContext context, List<Obra> edicoes, bool largo) {
    final cores = Theme.of(context).colorScheme;
    final alvo = c.continuar(edicoes);
    final verbo = c.acervo.emAndamento(alvo)
        ? Textos.continuar
        : edicoes.every(c.lida)
        ? tr('Ler de novo')
        : tr('Ler');
    final capa = SizedBox(
      width: largo ? 210 : 128,
      height: largo ? 315 : 192,
      child: Capa(key: ValueKey(alvo.path), c.acervo, alvo),
    );
    final nomes = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(nome, style: letra(largo ? 36 : 26, 700, altura: 1.1)),
        const SizedBox(height: 6),
        Text(
          resumoDaSerie(c, edicoes),
          style: letra(14, 500).copyWith(color: cores.onSurfaceVariant),
        ),
      ],
    );
    final botoes = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilledButton.icon(
          onPressed: () => unawaited(c.ler(alvo.path)),
          icon: const Icon(Icons.auto_stories_rounded),
          label: Text(
            alvo.nome.numero == null ? verbo : '$verbo ${alvo.nome.numero}',
          ),
        ),
        IconButton.filledTonal(
          iconSize: 24,
          tooltip: tr('Marcar todas como lidas'),
          onPressed: () => c.marcar(edicoes, true),
          icon: const Icon(Icons.done_all_rounded),
        ),
      ],
    );
    return largo
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              capa,
              const SizedBox(height: 20),
              nomes,
              const SizedBox(height: 18),
              botoes,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  capa,
                  const SizedBox(width: 16),
                  Expanded(child: nomes),
                ],
              ),
              const SizedBox(height: 16),
              botoes,
            ],
          );
  }

  Widget _item(BuildContext context, List<NaPrateleira> itens, int i) {
    final cores = Theme.of(context).colorScheme;
    final item = itens[i];
    final o = item.obra;
    if (o == null) {
      return _Bloco(
        i: i,
        total: itens.length,
        cor: cores.surfaceContainerLowest,
        antes: SizedBox(
          width: 46,
          height: 66,
          child: Center(child: Text('${item.numero}', style: numeral(18))),
        ),
        titulo: tr('Edição {0}', [item.numero]),
        detalhe: tr('Falta no acervo'),
      );
    }
    final andando = c.acervo.emAndamento(o);
    final avanco = avancoDaObra(c, o);
    final acoes = c.acoesDaEdicao(o);
    return _Bloco(
      i: i,
      total: itens.length,
      cor: andando ? cores.primaryContainer : null,
      antes: SizedBox(width: 46, height: 66, child: Capa(c.acervo, o)),
      titulo: rotuloDaObra(o, curto: true),
      detalhe: situacaoDaObra(c, o),
      embaixo: avanco == null ? null : _progresso(context, avanco),
      aoTocar: () => unawaited(c.ler(o.path)),
      aoMenu: () => unawaited(_folhaPixel(context, o.nome.titulo, acoes)),
      fim: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (c.lida(o) && !andando)
            Icon(Icons.done_rounded, semanticLabel: tr('Lida')),
          IconButton(
            tooltip: Textos.maisOpcoes,
            icon: const Icon(Icons.more_vert_rounded),
            onPressed: () =>
                unawaited(_folhaPixel(context, o.nome.titulo, acoes)),
          ),
        ],
      ),
    );
  }

  Widget _corpo(BuildContext context, List<Obra> edicoes) {
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final margem = _margemPixel(context);
    final itens = itensDaSerie(c, nome, edicoes);
    final barra = SliverAppBar(
      pinned: true,
      backgroundColor: _fundoPixel(context),
      leading: IconButton(
        tooltip: tr('Voltar à biblioteca'),
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => c.ir(Secao.biblioteca),
      ),
      actions: [
        Builder(
          builder: (botao) => IconButton(
            tooltip: Textos.maisOpcoes,
            icon: const Icon(Icons.more_vert_rounded),
            onPressed: () => unawaited(
              menuNoPonto(
                botao,
                c.acoesDaSerie(nome, edicoes).sublist(1),
                pontoDe(botao),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
    List<Widget> lista(double lados) => [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(lados, 8, lados, 12),
        sliver: SliverToBoxAdapter(child: _ChipsPixel(c, naSerie: true)),
      ),
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: lados),
        sliver: SliverList.builder(
          itemCount: itens.length,
          itemBuilder: (context, i) => _item(context, itens, i),
        ),
      ),
      if (itens.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              tr('Nada em {0} por enquanto.', [c.filtro.nome]),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
    ];
    return Material(
      color: _fundoPixel(context),
      child: largo
          ? Column(
              children: [
                SizedBox(
                  height: kToolbarHeight + MediaQuery.paddingOf(context).top,
                  child: CustomScrollView(slivers: [barra]),
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 320,
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(margem, 8, 0, 24),
                          child: _cabeca(context, edicoes, true),
                        ),
                      ),
                      Expanded(
                        child: CustomScrollView(
                          key: PageStorageKey('pixel serie $nome'),
                          slivers: lista(margem),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : CustomScrollView(
              key: PageStorageKey('pixel serie $nome'),
              slivers: [
                barra,
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(margem, 4, margem, 12),
                  sliver: SliverToBoxAdapter(
                    child: _cabeca(context, edicoes, false),
                  ),
                ),
                ...lista(margem),
              ],
            ),
    );
  }
}

class _SemNadaPixel extends StatelessWidget {
  const _SemNadaPixel(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final (titulo, texto) = semNada(c);
    final b = c.acervo.atual;
    return _TelaPixel(
      chave: tr('sem nada'),
      slivers: [
        _barraGrande(
          context,
          b?.nome ?? Textos.biblioteca,
          acoes: _acoesPixel(context, c),
        ),
        SliverToBoxAdapter(child: Avisos(c)),
        SliverToBoxAdapter(child: _ChipsDeBiblioteca(c)),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.folder_off_outlined, size: 64),
                const SizedBox(height: 16),
                Text(
                  titulo,
                  textAlign: TextAlign.center,
                  style: letra(22, 600),
                ),
                const SizedBox(height: 8),
                Text(texto, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => unawaited(c.adicionarPasta()),
                  icon: const Icon(Icons.create_new_folder_outlined),
                  label: Text(Textos.adicionarPasta),
                ),
                if (b != null)
                  TextButton(
                    onPressed: () => unawaited(c.editarBiblioteca(b)),
                    child: Text(tr('Editar biblioteca')),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _VazioPixel extends StatefulWidget {
  const _VazioPixel(this.c);

  final Controle c;

  @override
  State<_VazioPixel> createState() => _VazioPixelState();
}

class _VazioPixelState extends State<_VazioPixel> {
  Direcao _tipo = Direcao.ocidental;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final c = widget.c;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => unawaited(c.primeiraPasta(_tipo)),
        icon: const Icon(Icons.create_new_folder_rounded),
        label: Text(Textos.adicionarPasta),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 100),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      color: cores.primaryContainer,
                      borderRadius: BorderRadius.circular(36),
                    ),
                    child: Icon(
                      Icons.collections_bookmark_rounded,
                      size: 56,
                      color: cores.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    Textos.semQuadrinhos,
                    style: letra(36, 500, altura: 1.12),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    Textos.semQuadrinhosFrase,
                    style: letra(
                      16,
                      450,
                      altura: 1.45,
                    ).copyWith(color: cores.onSurfaceVariant),
                  ),
                  const SizedBox(height: 28),
                  Text(Textos.oQueGuardar, style: letra(14, 700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final d in Direcao.values)
                        ChoiceChip(
                          label: Text(d.nome),
                          selected: _tipo == d,
                          onSelected: (_) => setState(() => _tipo = d),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => unawaited(c.abrirArquivo()),
                        icon: const Icon(Icons.file_open_outlined),
                        label: Text(Textos.abrirArquivo),
                      ),
                      TextButton.icon(
                        onPressed: () => c.ir(Secao.ajustes),
                        icon: const Icon(Icons.settings_outlined),
                        label: Text(Textos.configuracoes),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
