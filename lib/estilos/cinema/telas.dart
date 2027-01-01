part of 'cinema.dart';

double _capa(BuildContext context, Controle c) =>
    c.aparencia.valor('capa') *
    (telaLarga(MediaQuery.sizeOf(context)) ? 1 : .74);

/// Título que dá o tom da tela.
Widget _letreiro(
  BuildContext context,
  String nome, {
  String? detalhe,
  List<Widget> acoes = const [],
}) {
  final cores = Theme.of(context).colorScheme;
  final largo = telaLarga(MediaQuery.sizeOf(context));
  final m = _margem(context);
  return Padding(
    padding: EdgeInsets.fromLTRB(m, largo ? 26 : 14, acoes.isEmpty ? m : 8, 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  nome,
                  style: letra(
                    largo ? 56 : 34,
                    700,
                    altura: 1,
                  ).copyWith(color: cores.onSurface),
                ),
              ),
              if (detalhe != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    detalhe,
                    style: letra(
                      15,
                      500,
                    ).copyWith(color: cores.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        ),
        ...acoes,
      ],
    ),
  );
}

Widget _nomeDaTira(
  BuildContext context,
  String nome, {
  String? detalhe,
  VoidCallback? aoTocar,
  void Function(Offset?)? aoMenu,
}) {
  final cores = Theme.of(context).colorScheme;
  Widget corpo(bool aceso) => Container(
    constraints: const BoxConstraints(minHeight: 48),
    padding: EdgeInsets.fromLTRB(_margem(context), 8, _margem(context), 8),
    alignment: Alignment.centerLeft,
    child: Wrap(
      spacing: 14,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          nome,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: letra(
            24,
            700,
            altura: 1.1,
          ).copyWith(color: aceso ? cores.primary : cores.onSurface),
        ),
        if (detalhe != null)
          Text(
            detalhe,
            style: letra(14, 500).copyWith(color: cores.onSurfaceVariant),
          ),
        if (aoTocar != null)
          Icon(
            Icons.arrow_forward_rounded,
            size: 20,
            color: aceso ? cores.primary : cores.onSurfaceVariant,
          ),
      ],
    ),
  );
  return aoTocar == null
      ? Semantics(header: true, child: corpo(false))
      : Tocavel(
          aoTocar: aoTocar,
          aoMenu: aoMenu,
          builder: (context, aceso) => corpo(aceso),
        );
}

Widget _palavrasDeBiblioteca(BuildContext context, Controle c) {
  if (c.acervo.bibliotecas.length < 2) return const SizedBox.shrink();
  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.symmetric(horizontal: _margem(context)),
    child: Row(
      children: [
        for (final b in [null, ...c.acervo.bibliotecas])
          Padding(
            padding: const EdgeInsets.only(right: 24),
            child: _Palavra(
              b?.nome ?? Textos.tudo,
              tamanho: 17,
              escolhida: c.acervo.atual?.id == b?.id,
              aoTocar: () => c.trocar(b?.id),
            ),
          ),
      ],
    ),
  );
}

Widget _filtros(BuildContext context, Controle c, {required bool naSerie}) {
  final cores = Theme.of(context).colorScheme;
  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.fromLTRB(_margem(context), 0, _margem(context), 10),
    child: Row(
      children: [
        for (final f in Filtro.values)
          Padding(
            padding: const EdgeInsets.only(right: 22),
            child: _Palavra(
              f.nome,
              escolhida: c.filtro == f,
              aoTocar: () => c.filtrar(f),
            ),
          ),
        Container(
          width: 1.5,
          height: 20,
          margin: const EdgeInsets.only(right: 10),
          color: cores.outline,
        ),
        Builder(
          builder: (botao) => TextButton.icon(
            onPressed: () => unawaited(
              menuNoPonto(
                botao,
                c.acoesDeOrdem(naSerie: naSerie),
                pontoDe(botao),
              ),
            ),
            icon: const IconeNovo(Glifo.ordenar, tamanho: 20),
            label: Text(naSerie ? c.ordem.naSerie : c.ordem.naBiblioteca),
          ),
        ),
      ],
    ),
  );
}

class _InicioCinema extends StatefulWidget {
  const _InicioCinema(this.c);

  final Controle c;

  @override
  State<_InicioCinema> createState() => _InicioCinemaState();
}

class _InicioCinemaState extends State<_InicioCinema> {
  final _rolagem = ScrollController();

  /// A edição escolhida para a tela; nula é a que está em leitura.
  Obra? _escolhida;

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  void _projetar(Obra o) {
    setState(() => _escolhida = o);
    if (_rolagem.hasClients && _rolagem.offset > 0) {
      unawaited(
        _rolagem.animateTo(
          0,
          duration: breve(context, 360) + const Duration(milliseconds: 1),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final fixa = _escolhida;
    final obra = fixa != null && c.obras.any((o) => o.path == fixa.path)
        ? fixa
        : c.destaque;
    final lendo = c.acervo.lendoDe(c.acervo.atual?.id);
    final seguir = c.aSeguir().take(16).toList();
    final series = c.series.entries.take(24).toList();
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final w = _capa(context, c) * (largo ? 1.5 : 1.55);
    Widget tira(List<Obra> obras) => _tira(
      context,
      largura: w,
      altura: (w - 6) * .58,
      quantas: obras.length,
      item: (context, i) => _Fotograma(
        c: c,
        obra: obras[i],
        rotulo: obras[i].nome.titulo,
        altura: (w - 6) * .58,
        alinhar: const Alignment(0, -.45),
        projetado: obras[i].path == obra.path,
        aoTocar: () => _projetar(obras[i]),
      ),
    );
    final tiras = [
      if (lendo.isNotEmpty) (Textos.continuarLendo, tira(lendo)),
      if (seguir.isNotEmpty) (Textos.aSeguir, tira(seguir)),
    ];
    return _Sala(
      c,
      projetada: obra,
      child: LayoutBuilder(
        builder: (context, caixa) {
          // A cena ocupa o que sobra acima da primeira tira.
          final tiraAlta =
              56 + _Pelicula.topo + (w - 6) * .58 + _Pelicula.pe(context);
          final cena = math.max(
            largo ? 380.0 : 330.0,
            caixa.maxHeight - tiraAlta - (largo ? 20 : 8),
          );
          return CustomScrollView(
            key: const PageStorageKey('cinema inicio'),
            controller: _rolagem,
            slivers: [
              SliverToBoxAdapter(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: cena),
                  child: _CorDaCena(
                    c,
                    obra,
                    child: _Cena(c, obra, altura: cena),
                  ),
                ),
              ),
              for (final (nome, t) in tiras) ...[
                SliverToBoxAdapter(child: _nomeDaTira(context, nome)),
                SliverToBoxAdapter(child: t),
                const SliverPadding(padding: EdgeInsets.only(bottom: 20)),
              ],
              SliverToBoxAdapter(
                child: _nomeDaTira(
                  context,
                  Textos.suasSeries,
                  aoTocar: () => c.ir(Secao.biblioteca),
                ),
              ),
              _Contato(
                largura: _capa(context, c),
                quantas: series.length,
                item: (context, i, altura) => _Fotograma(
                  c: c,
                  obra: c.continuar(series[i].value),
                  rotulo: series[i].key,
                  altura: altura,
                  aoTocar: () => c.ir(Secao.biblioteca, serie: series[i].key),
                ),
              ),
              const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
            ],
          );
        },
      ),
    );
  }
}

/// O que está na tela: título, situação e os dois botões.
class _Cena extends StatelessWidget {
  const _Cena(this.c, this.obra, {required this.altura});

  final Controle c;
  final Obra obra;
  final double altura;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final baixa = altura < 420;
    final avanco = avancoDaObra(c, obra);
    final m = _margem(context);
    final textos = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!largo && c.acervo.bibliotecas.length > 1 || largo)
          Transform.translate(
            offset: Offset(-m, 0),
            child: _palavrasDeBiblioteca(context, c),
          ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: breve(context, 260),
          layoutBuilder: (atual, antes) => Stack(
            alignment: Alignment.bottomLeft,
            children: [...antes, ?atual],
          ),
          child: Text(
            obra.nome.serie,
            key: ValueKey(obra.path),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: letra(
              largo ? (baixa ? 56 : 84) : 42,
              700,
              altura: .95,
            ).copyWith(color: cores.onSurface),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (obra.nome.numero != null)
              Text(
                '${obra.nome.numero}',
                style: numeral(largo ? 40 : 30).copyWith(color: cores.primary),
              ),
            Text(
              situacaoDaObra(c, obra) ?? tr('Ainda não começou'),
              style: letra(
                largo ? 18 : 16,
                550,
              ).copyWith(color: cores.onSurface),
            ),
          ],
        ),
        if (avanco != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: SizedBox(
              width: 340,
              child: LinearProgressIndicator(
                value: avanco,
                minHeight: 4,
                color: cores.primary,
                backgroundColor: cores.outline.withValues(alpha: .5),
              ),
            ),
          ),
        SizedBox(height: baixa ? 18 : 26),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _BotaoCinema(
              avanco != null ? Textos.continuar : tr('Ler'),
              forte: true,
              glifo: Glifo.ler,
              aoTocar: () => unawaited(c.ler(obra.path)),
            ),
            _BotaoCinema(
              tr('Ver a série'),
              aoTocar: () => c.ir(Secao.biblioteca, serie: c.nomeDaSerie(obra)),
            ),
          ],
        ),
      ],
    );
    final cartaz = altura * .84;
    return Padding(
      padding: EdgeInsets.fromLTRB(m, 8, m, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Avisos(c, margem: 0),
          if (!largo && _menuEmbaixo(context))
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: _pastasEPerfil(context, c),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: altura - (_menuEmbaixo(context) ? 72 : 24),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: textos),
                if (largo) ...[
                  const SizedBox(width: 48),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 10, 10, 10),
                    child: Tocavel(
                      rotulo: tr('Ler {0}', [obra.nome.titulo]),
                      aoTocar: () => unawaited(c.ler(obra.path)),
                      aoMenu: (onde) => abrirMenu(
                        context,
                        c,
                        obra.nome.titulo,
                        c.acoesDaEdicao(obra),
                        onde,
                      ),
                      builder: (context, aceso) => CustomPaint(
                        foregroundPainter: _Visor(
                          aceso ? cores.primary : cores.onSurface,
                          folga: aceso ? 6 : 10,
                          braco: 26,
                        ),
                        child: SizedBox(
                          height: cartaz,
                          width: cartaz / 1.5,
                          child: CapaCheia(
                            key: ValueKey(obra.path),
                            c.acervo,
                            obra,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BibliotecaCinema extends StatelessWidget {
  const _BibliotecaCinema(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final Achados(:series, :soltas, :semFiltro) = c.achar();
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final w = _capa(context, c) * .88;
    final alta = (w - 6) * 1.45;
    return _Sala(
      c,
      child: CustomScrollView(
        key: const PageStorageKey('cinema biblioteca'),
        slivers: [
          SliverToBoxAdapter(
            child: _letreiro(
              context,
              c.acervo.atual?.nome ?? Textos.biblioteca,
              detalhe: resumoDaBiblioteca(c),
              acoes: [if (_menuEmbaixo(context)) ..._pastasEPerfil(context, c)],
            ),
          ),
          SliverToBoxAdapter(child: Avisos(c, margem: _margem(context))),
          if (!largo)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: _margem(context)),
                child: _BuscaCinema(c),
              ),
            ),
          SliverToBoxAdapter(child: _palavrasDeBiblioteca(context, c)),
          SliverToBoxAdapter(child: _filtros(context, c, naSerie: false)),
          if (series.isEmpty && soltas.isEmpty) _nada(context, nadaAqui(c)),
          // Uma tira por série, começando onde a leitura parou.
          SliverList.builder(
            itemCount: series.length,
            itemBuilder: (context, i) {
              final MapEntry(key: nome, value: todas) = series[i];
              final edicoes = c.daSerie(todas);
              final alvo = c.continuar(todas);
              final onde = edicoes.indexWhere((o) => o.path == alvo.path);
              return Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _nomeDaTira(
                      context,
                      nome,
                      detalhe: resumoDaSerie(c, todas),
                      aoTocar: () => c.ir(Secao.biblioteca, serie: nome),
                      aoMenu: (onde) => abrirMenu(
                        context,
                        c,
                        nome,
                        c.acoesDaSerie(nome, todas),
                        onde,
                      ),
                    ),
                    _tira(
                      context,
                      largura: w,
                      altura: alta,
                      quantas: edicoes.length,
                      comeca: onde < 2 ? 0 : onde - 1,
                      item: (context, k) => _Fotograma(
                        c: c,
                        obra: edicoes[k],
                        rotulo:
                            '${edicoes[k].nome.numero ?? edicoes[k].nome.titulo}',
                        altura: alta,
                        aoTocar: () =>
                            unawaited(_fichaDaObra(context, c, edicoes[k])),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          // Sem busca, as tiras já mostram todas.
          if (soltas.isNotEmpty && !semFiltro) ...[
            SliverToBoxAdapter(child: _nomeDaTira(context, Textos.edicoes)),
            _contatoDe(context, c, soltas),
          ],
          const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
        ],
      ),
    );
  }
}

Widget _contatoDe(BuildContext context, Controle c, List<Obra> obras) =>
    _Contato(
      largura: _capa(context, c),
      quantas: obras.length,
      item: (context, i, altura) => _Fotograma(
        c: c,
        obra: obras[i],
        rotulo: obras[i].nome.titulo,
        altura: altura,
        aoTocar: () => unawaited(_fichaDaObra(context, c, obras[i])),
      ),
    );

Widget _nada(BuildContext context, String texto) => SliverToBoxAdapter(
  child: Padding(
    padding: EdgeInsets.fromLTRB(_margem(context), 40, _margem(context), 40),
    child: Text(
      texto,
      style: letra(
        24,
        700,
      ).copyWith(color: Theme.of(context).colorScheme.onSurface),
    ),
  ),
);

class _RecentesCinema extends StatelessWidget {
  const _RecentesCinema(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final (abertas, novas) = recentes(c);
    return _Sala(
      c,
      projetada: abertas.firstOrNull,
      child: CustomScrollView(
        key: const PageStorageKey('cinema recentes'),
        slivers: [
          SliverToBoxAdapter(
            child: _letreiro(
              context,
              tr('Recentes'),
              acoes: [if (_menuEmbaixo(context)) ..._pastasEPerfil(context, c)],
            ),
          ),
          if (abertas.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _nomeDaTira(context, tr('Lidas por último')),
            ),
            _contatoDe(context, c, abertas.take(18).toList()),
          ],
          SliverToBoxAdapter(
            child: _nomeDaTira(context, tr('Adicionadas por último')),
          ),
          _contatoDe(context, c, novas.take(60).toList()),
          const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
        ],
      ),
    );
  }
}

class _SerieCinema extends StatelessWidget {
  const _SerieCinema(this.c, this.nome);

  final Controle c;
  final String nome;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final edicoes = c.series[nome];
    if (edicoes == null) return ColoredBox(color: cores.surface);
    final alvo = c.continuar(edicoes);
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final List<NaPrateleira> itens = itensDaSerie(c, nome, edicoes);
    final m = _margem(context);
    return _Sala(
      c,
      projetada: alvo,
      child: CustomScrollView(
        key: PageStorageKey('cinema serie $nome'),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(m - 10, 4, m - 10, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: tr('Voltar à biblioteca'),
                    onPressed: () => c.ir(Secao.biblioteca),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const Spacer(),
                  Builder(
                    builder: (botao) => IconButton(
                      tooltip: Textos.maisOpcoes,
                      icon: const IconeNovo(Glifo.mais),
                      onPressed: () => unawaited(
                        menuNoPonto(
                          botao,
                          c.acoesDaSerie(nome, edicoes).sublist(1),
                          pontoDe(botao),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _CorDaCena(
              c,
              alvo,
              child: Builder(
                builder: (context) => Padding(
                  padding: EdgeInsets.fromLTRB(
                    m,
                    largo ? 90 : 60,
                    m,
                    largo ? 34 : 22,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nome,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: letra(
                          largo ? 88 : 44,
                          700,
                          altura: .95,
                        ).copyWith(color: cores.onSurface),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        resumoDaSerie(c, edicoes),
                        style: letra(17, 550).copyWith(color: cores.onSurface),
                      ),
                      const SizedBox(height: 24),
                      _BotaoCinema(
                        verboDaSerie(c, edicoes, alvo),
                        forte: true,
                        glifo: Glifo.ler,
                        aoTocar: () => unawaited(c.ler(alvo.path)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(child: _filtros(context, c, naSerie: true)),
          if (itens.isEmpty) _nada(context, nadaAqui(c)),
          _Contato(
            largura: _capa(context, c),
            quantas: itens.length,
            item: (context, i, altura) {
              final o = itens[i].obra;
              return _Fotograma(
                c: c,
                obra: o,
                rotulo:
                    '${o?.nome.numero ?? itens[i].numero ?? o?.nome.titulo}',
                altura: altura,
                aoTocar: o == null ? null : () => unawaited(c.ler(o.path)),
              );
            },
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
        ],
      ),
    );
  }
}

class _AjustesCinema extends StatefulWidget {
  const _AjustesCinema(this.c);

  final Controle c;

  @override
  State<_AjustesCinema> createState() => _AjustesCinemaState();
}

class _AjustesCinemaState extends State<_AjustesCinema> {
  int _parte = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    const pecas = _PecasCinema();
    final partes = partesDosAjustes(context, c, pecas);
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final m = _margem(context);
    final letreiro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (c.acervo.bibliotecas.isEmpty)
          Padding(
            padding: EdgeInsets.only(left: m - 20, top: 8),
            child: TextButton.icon(
              onPressed: () => c.ir(Secao.lendo),
              icon: const Icon(Icons.arrow_back_rounded),
              label: Text(tr('Voltar')),
            ),
          ),
        _letreiro(context, Textos.configuracoes),
      ],
    );
    Widget coluna(int i) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pecas.titulo(context, partes[i].$1),
        const SizedBox(height: 14),
        ...partes[i].$2,
      ],
    );
    return _Sala(
      c,
      child: largo
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                letreiro,
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 300,
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(m, 12, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final (i, p) in partes.indexed)
                                _Palavra(
                                  p.$1,
                                  tamanho: 18,
                                  escolhida: i == _parte,
                                  aoTocar: () => setState(() => _parte = i),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          key: ValueKey(_parte),
                          padding: EdgeInsets.fromLTRB(32, 18, m, 48),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 780),
                              child: Chegada(
                                key: ValueKey(_parte),
                                de: const Offset(18, 0),
                                child: coluna(_parte),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : SingleChildScrollView(
              key: const PageStorageKey('cinema ajustes'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  letreiro,
                  for (var i = 0; i < partes.length; i++)
                    Padding(
                      padding: EdgeInsets.fromLTRB(m, 20, m, 14),
                      child: coluna(i),
                    ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }
}

/// Um trecho de filme virgem.
Widget _filmeVirgem(BuildContext context) => SizedBox(
  height: 150,
  width: double.infinity,
  child: CustomPaint(
    painter: _Pelicula.de(context),
    child: LayoutBuilder(
      builder: (context, caixa) {
        final n = math.max(2, (caixa.maxWidth / 190).round());
        return Row(
          children: [
            for (var i = 0; i < n; i++)
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(3, 18, 3, 20),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xFF1B1F2B),
                      borderRadius: BorderRadius.all(Radius.circular(3)),
                    ),
                    child: SizedBox.expand(),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  ),
);

class _SemNadaCinema extends StatelessWidget {
  const _SemNadaCinema(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) => _Sala(
    c,
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _letreiro(
            context,
            c.acervo.atual?.nome ?? Textos.biblioteca,
            acoes: [if (_menuEmbaixo(context)) ..._pastasEPerfil(context, c)],
          ),
          Avisos(c, margem: _margem(context)),
          _palavrasDeBiblioteca(context, c),
          Padding(
            padding: EdgeInsets.fromLTRB(
              _margem(context),
              36,
              _margem(context),
              44,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: CorpoSemNada(c, const _PecasCinema()),
              ),
            ),
          ),
          _filmeVirgem(context),
        ],
      ),
    ),
  );
}

class _VazioCinema extends StatelessWidget {
  const _VazioCinema(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) => _Sala(
    c,
    child: LayoutBuilder(
      builder: (context, caixa) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: caixa.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  _margem(context),
                  caixa.maxWidth >= 800 ? 72 : 32,
                  _margem(context),
                  36,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: CorpoDoVazio(
                      c,
                      const _PecasCinema(),
                      tamanho: caixa.maxWidth >= 800 ? 66 : 38,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: _filmeVirgem(context),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
