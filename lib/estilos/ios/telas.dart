part of 'ios.dart';

/// Atalhos da barra: biblioteca, pastas e, no telefone, o perfil.
List<Widget> _acoesDoTopo(BuildContext context, Controle c) {
  final largo = telaLarga(MediaQuery.sizeOf(context));
  return [
    if (!largo && c.acervo.bibliotecas.length > 1)
      Builder(
        builder: (botao) => CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          minimumSize: const Size(40, 40),
          onPressed: () => unawaited(
            _folhaDeAcoes(botao, Textos.bibliotecas, [
              for (final b in <Biblioteca?>[null, ...c.acervo.bibliotecas])
                Acao(
                  (b?.direcao ?? Direcao.ocidental).glifo,
                  b?.nome ?? Textos.tudo,
                  () => c.trocar(b?.id),
                  marcada: c.acervo.atual?.id == b?.id,
                ),
            ]),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 110),
                child: Text(
                  c.acervo.atual?.nome ?? Textos.tudo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: letra(15, 600),
                ),
              ),
              const Icon(CupertinoIcons.chevron_up_chevron_down, size: 14),
            ],
          ),
        ),
      ),
    _botaoDaBarra(
      Textos.pastasEArquivos,
      CupertinoIcons.folder_badge_plus,
      (botao) => _abrirAcoes(botao, Textos.pastasEArquivos, c.acoesDePastas()),
    ),
    if (!largo)
      PerfilFlutuante(
        aparencia: c.aparencia,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: AvatarDoPerfil(aparencia: c.aparencia, tamanho: 30),
        ),
      ),
  ];
}

class _InicioIos extends StatelessWidget {
  const _InicioIos(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final margem = _margemIos(context);
    final largura = _capaIos(c, context);
    final destaque = c.destaque;
    final seguir = c.aSeguir().take(12).toList();
    final lendo = c.acervo
        .lendoDe(c.acervo.atual?.id)
        .where((o) => o.path != destaque.path)
        .toList();
    final series = c.series.entries.toList();
    final novas = [...c.obras]
      ..sort((a, b) => b.modificado.compareTo(a.modificado));
    Widget fileira(List<Obra> obras) => SliverToBoxAdapter(
      child: Fileira(
        quantas: obras.length,
        largura: largura,
        margem: margem,
        rodape: 56,
        item: (context, i) => _edicaoIos(context, c, obras[i]),
      ),
    );
    return _PaginaIos(
      titulo: Textos.inicio,
      acoes: _acoesDoTopo(context, c),
      slivers: [
        SliverToBoxAdapter(child: Avisos(c, margem: margem)),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(margem, 8, margem, 0),
            child: _CartaoContinuar(c, destaque),
          ),
        ),
        if (seguir.isNotEmpty) ...[_Secao(Textos.naSequencia), fileira(seguir)],
        if (lendo.isNotEmpty) ...[_Secao(Textos.emAndamento), fileira(lendo)],
        _Secao(
          Textos.suasSeries,
          acao: tr('Ver tudo'),
          aoTocar: (_) => c.ir(Secao.biblioteca),
        ),
        SliverToBoxAdapter(
          child: Fileira(
            quantas: series.length,
            largura: largura,
            margem: margem,
            rodape: 56,
            item: (context, i) => _serieIos(c, series[i].key, series[i].value),
          ),
        ),
        _Secao(tr('Adicionadas por último')),
        fileira(novas.take(20).toList()),
      ],
    );
  }
}

/// O cartão grande do topo, na cor da capa.
class _CartaoContinuar extends StatelessWidget {
  const _CartaoContinuar(this.c, this.obra);

  final Controle c;
  final Obra obra;

  @override
  Widget build(BuildContext context) {
    final avanco = avancoDaObra(c, obra);
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final capa = largo ? 160.0 : 100.0;
    const suave = Color(0xE6FFFFFF);
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: CorDaCapa(
          c,
          obra,
          builder: (context, cor) => Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(const Color(0x33000000), cor),
                  Color.alphaBlend(const Color(0x8C000000), cor),
                ],
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: capa,
                  height: capa * 1.5,
                  child: GestureDetector(
                    onTap: () => unawaited(_folhaDaObra(context, c, obra)),
                    child: Capa(key: ValueKey(obra.path), c.acervo, obra),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        obra.nome.serie,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: letra(
                          largo ? 28 : 19,
                          800,
                          altura: 1.15,
                        ).copyWith(color: const Color(0xFFFFFFFF)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (obra.nome.numero != null)
                            tr('Edição {0}', [obra.nome.numero]),
                          situacaoDaObra(c, obra) ?? tr('Ainda não começou'),
                        ].join(', '),
                        style: letra(13.5, 500).copyWith(color: suave),
                      ),
                      if (avanco != null) ...[
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: avanco,
                          minHeight: 4,
                          borderRadius: BorderRadius.circular(2),
                          color: const Color(0xFFFFFFFF),
                          backgroundColor: const Color(0x4DFFFFFF),
                        ),
                      ],
                      const SizedBox(height: 14),
                      _pilulaBranca(
                        avanco != null ? Textos.continuar : tr('Ler'),
                        () => unawaited(c.ler(obra.path)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Controle segmentado com os quatro filtros.
Widget _filtrosIos(Controle c) => SizedBox(
  width: double.infinity,
  child: CupertinoSlidingSegmentedControl<Filtro>(
    groupValue: c.filtro,
    onValueChanged: (f) => c.filtrar(f!),
    children: {
      for (final f in Filtro.values)
        f: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            f.nome,
            maxLines: 1,
            softWrap: false,
            style: letra(13, c.filtro == f ? 700 : 500),
          ),
        ),
    },
  ),
);

class _BibliotecaIos extends StatelessWidget {
  const _BibliotecaIos(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final margem = _margemIos(context);
    final largura = _capaIos(c, context);
    final Achados(:series, :soltas, :semFiltro) = c.achar();
    final repete = semFiltro && c.obras.length == c.series.length;
    void ordenar(BuildContext botao) =>
        _abrirAcoes(botao, Textos.ordenar, c.acoesDeOrdem(naSerie: false));
    return _PaginaIos(
      titulo: c.acervo.atual?.nome ?? Textos.biblioteca,
      acoes: _acoesDoTopo(context, c),
      slivers: [
        SliverToBoxAdapter(child: Avisos(c, margem: margem)),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(margem, 4, margem, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CupertinoSearchTextField(
                      controller: c.busca,
                      focusNode: c.focoDaBusca,
                      placeholder: Textos.buscar,
                      style: letra(16, 500).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      onChanged: (_) => c.buscar(),
                      onSuffixTap: c.limparBusca,
                    ),
                    const SizedBox(height: 12),
                    _filtrosIos(c),
                  ],
                ),
              ),
            ),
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
                style: letra(17, 650),
              ),
            ),
          ),
        if (series.isNotEmpty) ...[
          _Secao(Textos.series, acao: Textos.ordenar, aoTocar: ordenar),
          GradeDeCapas(
            largura: largura,
            margem: margem,
            rodape: 52,
            quantas: series.length,
            item: (context, i) => _serieIos(c, series[i].key, series[i].value),
          ),
        ],
        if (soltas.isNotEmpty && !repete) ...[
          _Secao(
            semFiltro ? Textos.todasAsEdicoes : Textos.edicoes,
            acao: series.isEmpty ? Textos.ordenar : null,
            aoTocar: ordenar,
          ),
          GradeDeCapas(
            largura: largura,
            margem: margem,
            rodape: 56,
            quantas: soltas.length,
            item: (context, i) =>
                _edicaoIos(context, c, soltas[i], curto: false),
          ),
        ],
      ],
    );
  }
}

class _SerieIos extends StatelessWidget {
  const _SerieIos(this.c, this.nome);

  final Controle c;
  final String nome;

  Widget _cabeca(BuildContext context, List<Obra> edicoes, bool largo) {
    final alvo = c.continuar(edicoes);
    final verbo = c.acervo.emAndamento(alvo)
        ? Textos.continuar
        : edicoes.every(c.lida)
        ? tr('Ler de novo')
        : tr('Ler');
    final capa = largo ? 220.0 : 160.0;
    return CorDaCapa(
      c,
      alvo,
      builder: (context, cor) => Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          20,
          largo ? 28 : MediaQuery.paddingOf(context).top + 60,
          20,
          26,
        ),
        decoration: BoxDecoration(
          borderRadius: largo ? BorderRadius.circular(24) : null,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(const Color(0x40000000), cor),
              Color.alphaBlend(const Color(0x8C000000), cor),
            ],
          ),
        ),
        child: Column(
          children: [
            SizedBox(
              width: capa,
              height: capa * 1.5,
              child: Capa(key: ValueKey(alvo.path), c.acervo, alvo),
            ),
            const SizedBox(height: 18),
            Text(
              nome,
              textAlign: TextAlign.center,
              style: letra(
                26,
                850,
                altura: 1.1,
              ).copyWith(color: const Color(0xFFFFFFFF)),
            ),
            const SizedBox(height: 4),
            Text(
              resumoDaSerie(c, edicoes),
              style: letra(14, 500).copyWith(color: const Color(0xD9FFFFFF)),
            ),
            const SizedBox(height: 16),
            _pilulaBranca(
              alvo.nome.numero == null ? verbo : '$verbo ${alvo.nome.numero}',
              () => unawaited(c.ler(alvo.path)),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _lista(BuildContext context, List<Obra> edicoes, double margem) {
    final cores = Theme.of(context).colorScheme;
    final itens = itensDaSerie(c, nome, edicoes);
    return [
      _Secao(
        Textos.edicoes,
        acao: Textos.ordenar,
        aoTocar: (botao) =>
            _abrirAcoes(botao, Textos.ordenar, c.acoesDeOrdem(naSerie: true)),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(margem, 4, margem, 10),
          child: _filtrosIos(c),
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: margem),
        sliver: SliverList.builder(
          itemCount: itens.length,
          itemBuilder: (context, i) => Material(
            color: cores.surfaceContainer,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(i == 0 ? 16 : 0),
              bottom: Radius.circular(i == itens.length - 1 ? 16 : 0),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 76,
                    color: cores.outlineVariant,
                  ),
                _linha(context, itens[i]),
              ],
            ),
          ),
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
    ];
  }

  Widget _linha(BuildContext context, NaPrateleira item) {
    final cores = Theme.of(context).colorScheme;
    final o = item.obra;
    if (o == null) {
      return _Linha(
        antes: SizedBox(
          width: 44,
          height: 66,
          child: Center(
            child: Text(
              '${item.numero}',
              style: numeral(18).copyWith(color: cores.onSurfaceVariant),
            ),
          ),
        ),
        titulo: tr('Edição {0}', [item.numero]),
        detalhe: tr('Falta no acervo'),
        cor: cores.onSurfaceVariant,
      );
    }
    final acoes = c.acoesDaEdicao(o);
    final lida = c.lida(o) && !c.acervo.emAndamento(o);
    return _Linha(
      antes: SizedBox(width: 44, height: 66, child: Capa(c.acervo, o)),
      titulo: rotuloDaObra(o, curto: true),
      detalhe: situacaoDaObra(c, o),
      aoTocar: () => unawaited(c.ler(o.path)),
      aoMenu: () => unawaited(_folhaDeAcoes(context, o.nome.titulo, acoes)),
      fim: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (lida)
            Icon(
              CupertinoIcons.checkmark,
              size: 18,
              color: cores.onSurfaceVariant,
              semanticLabel: tr('Lida'),
            ),
          _botaoDaBarra(
            Textos.maisOpcoes,
            CupertinoIcons.ellipsis,
            (botao) => _abrirAcoes(botao, o.nome.titulo, acoes),
          ),
          Icon(CupertinoIcons.chevron_forward, size: 16, color: cores.outline),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final edicoes = c.series[nome];
    if (edicoes == null) return ColoredBox(color: cores.surface);
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final baixo = MediaQuery.paddingOf(context).bottom + 28;
    final voltar = _Vidro(
      child: CupertinoNavigationBarBackButton(
        color: cores.onSurface,
        previousPageTitle: largo ? Textos.biblioteca : '',
        onPressed: () => c.ir(Secao.biblioteca),
      ),
    );
    final mais = _Vidro(
      child: _botaoDaBarra(
        Textos.maisOpcoes,
        CupertinoIcons.ellipsis,
        (botao) =>
            _abrirAcoes(botao, nome, c.acoesDaSerie(nome, edicoes).sublist(1)),
      ),
    );
    return Material(
      color: cores.surface,
      child: Stack(
        children: [
          if (largo)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 340,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 72, 0, 20),
                    child: _cabeca(context, edicoes, true),
                  ),
                ),
                Expanded(
                  child: CustomScrollView(
                    key: PageStorageKey('ios serie $nome'),
                    slivers: [
                      const SliverPadding(padding: EdgeInsets.only(top: 56)),
                      ..._lista(context, edicoes, 24),
                      SliverPadding(padding: EdgeInsets.only(bottom: baixo)),
                    ],
                  ),
                ),
              ],
            )
          else
            CustomScrollView(
              key: PageStorageKey('ios serie $nome'),
              slivers: [
                SliverToBoxAdapter(child: _cabeca(context, edicoes, false)),
                ..._lista(context, edicoes, 16),
                SliverPadding(padding: EdgeInsets.only(bottom: baixo)),
              ],
            ),
          Positioned(
            left: 16,
            right: 16,
            top: MediaQuery.paddingOf(context).top + 10,
            child: Row(children: [voltar, const Spacer(), mais]),
          ),
        ],
      ),
    );
  }
}

class _SemNadaIos extends StatelessWidget {
  const _SemNadaIos(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final (titulo, texto) = semNada(c);
    final cores = Theme.of(context).colorScheme;
    final b = c.acervo.atual;
    return _PaginaIos(
      titulo: b?.nome ?? Textos.biblioteca,
      acoes: _acoesDoTopo(context, c),
      slivers: [
        SliverToBoxAdapter(child: Avisos(c)),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  CupertinoIcons.folder,
                  size: 64,
                  color: cores.onSurfaceVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  titulo,
                  textAlign: TextAlign.center,
                  style: letra(22, 800),
                ),
                const SizedBox(height: 8),
                Text(texto, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                CupertinoButton(
                  color: cores.primary,
                  borderRadius: BorderRadius.circular(100),
                  onPressed: () => unawaited(c.adicionarPasta()),
                  child: Text(
                    Textos.adicionarPasta,
                    style: letra(16, 700).copyWith(color: cores.onPrimary),
                  ),
                ),
                if (b != null)
                  CupertinoButton(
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

class _VazioIos extends StatefulWidget {
  const _VazioIos(this.c);

  final Controle c;

  @override
  State<_VazioIos> createState() => _VazioIosState();
}

class _VazioIosState extends State<_VazioIos> {
  Direcao _tipo = Direcao.ocidental;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final c = widget.c;
    return Material(
      color: cores.surface,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  Icon(
                    CupertinoIcons.square_stack_3d_up_fill,
                    size: 84,
                    color: cores.primary,
                  ),
                  const SizedBox(height: 22),
                  Text(
                    Textos.semQuadrinhos,
                    textAlign: TextAlign.center,
                    style: letra(30, 850, altura: 1.1, espaco: -.02),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    Textos.semQuadrinhosFrase,
                    textAlign: TextAlign.center,
                    style: letra(
                      15,
                      450,
                      altura: 1.4,
                    ).copyWith(color: cores.onSurfaceVariant),
                  ),
                  const SizedBox(height: 26),
                  Text(Textos.oQueGuardar, style: letra(13.5, 700)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoSlidingSegmentedControl<Direcao>(
                      groupValue: _tipo,
                      onValueChanged: (d) => setState(() => _tipo = d!),
                      children: {
                        for (final d in Direcao.values)
                          d: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Text(d.nome),
                          ),
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      color: cores.primary,
                      borderRadius: BorderRadius.circular(14),
                      onPressed: () => unawaited(c.primeiraPasta(_tipo)),
                      child: Text(
                        Textos.adicionarPasta,
                        style: letra(16, 750).copyWith(color: cores.onPrimary),
                      ),
                    ),
                  ),
                  CupertinoButton(
                    onPressed: () => unawaited(c.abrirArquivo()),
                    child: Text(Textos.abrirArquivo),
                  ),
                  CupertinoButton(
                    onPressed: () => c.ir(Secao.ajustes),
                    child: Text(Textos.configuracoes),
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
