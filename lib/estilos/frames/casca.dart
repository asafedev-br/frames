part of '../../biblioteca/inicio.dart';

/// Menus do app: lateral no computador, trilho deitado, abas no telefone.
extension _Casca on _InicioState {
  Widget _cascaFrames(BuildContext context, Size tela) {
    final largo = _InicioState._ehLargo(tela);
    // Telefone deitado é largo, mas baixo: trilho em vez de lateral.
    final deitado = !largo && tela.width >= 600 && tela.width > tela.height;
    final ficha = _ficha;
    final Widget? lado = _aparenciaAberta
        ? PainelAparencia(
            aparencia: _ap,
            folha: !largo && !deitado,
            aoFechar: () => _refazer(() => _aparenciaAberta = false),
          )
        : ficha != null
        ? _painelDaFicha(context, ficha, folha: !largo && !deitado)
        : null;
    final emPe = !largo && !deitado;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: FundoDoApp(
              aparencia: _ap,
              tintas: _tintas,
              capas: _capasDoFundo,
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              child: Row(
                children: [
                  if (largo) _lateral(context),
                  if (deitado) _trilho(context),
                  Expanded(child: _conteudo(context, largo)),
                  if (lado != null && !emPe)
                    SizedBox(width: largo ? 344 : 320, child: lado),
                ],
              ),
            ),
          ),
          if (lado != null && emPe) ...[
            // A de cima do app fica à vista: é a prévia.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: tela.height * (_aparenciaAberta ? .58 : .86),
              child: lado,
            ),
          ],
        ],
      ),
      // Sem nenhuma biblioteca não há entre o que trocar.
      bottomNavigationBar: emPe && acervo.bibliotecas.isNotEmpty
          ? _abas(context)
          : null,
    );
  }

  Widget _campoDeBusca(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final borda = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Raio.botao),
      borderSide: BorderSide(color: cores.outlineVariant),
    );
    return TextField(
      controller: _busca,
      focusNode: _focoDaBusca,
      onTap: _secao == Secao.biblioteca ? null : _buscar,
      onChanged: (_) => _buscar(),
      textInputAction: TextInputAction.search,
      style: letra(14, 500),
      decoration: InputDecoration(
        hintText: tr('Buscar'),
        hintStyle: letra(14, 450).copyWith(color: cores.onSurfaceVariant),
        isDense: true,
        filled: true,
        fillColor: cores.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 12, right: 10),
          child: Icone(Desenho.busca, cor: cores.onSurfaceVariant),
        ),
        prefixIconConstraints: const BoxConstraints(),
        suffixIcon: _busca.text.isEmpty
            ? null
            : IconButton(
                tooltip: tr('Limpar busca'),
                onPressed: () => _refazer(_busca.clear),
                icon: const IconeNovo(Glifo.limpar, tamanho: 24),
              ),
        border: borda,
        enabledBorder: borda,
        focusedBorder: borda.copyWith(
          borderSide: BorderSide(color: cores.primary, width: 2),
        ),
      ),
    );
  }

  /// Uma linha do menu.
  Widget _itemDoMenu(
    BuildContext context,
    Widget icone,
    String nome,
    VoidCallback acao, {
    bool ativo = false,
    String? contagem,
  }) {
    final cores = Theme.of(context).colorScheme;
    final raio = BorderRadius.circular(Raio.botao);
    return Semantics(
      selected: ativo,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Material(
          color: ativo
              ? cores.primary.withValues(alpha: .14)
              : Colors.transparent,
          borderRadius: raio,
          child: InkWell(
            onTap: acao,
            borderRadius: raio,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    IconTheme(
                      data: IconThemeData(
                        color: ativo ? cores.primary : cores.onSurface,
                      ),
                      child: icone,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        nome,
                        style: letra(
                          14.5,
                          ativo ? 750 : 550,
                        ).copyWith(color: cores.onSurface),
                      ),
                    ),
                    if (contagem != null)
                      Text(
                        contagem,
                        style: numeral(15)
                            .copyWith(color: cores.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rotuloDeGrupo(BuildContext context, String texto) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 20, 10, 6),
    child: Text(
      texto,
      style: letra(
        13,
        650,
      ).copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );

  Widget _lateral(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final series = _series;
    final nomes = series.keys.toList();
    // Com pouca altura para a letra, até as telas entram na rolagem.
    final fixas =
        MediaQuery.sizeOf(context).height /
            MediaQuery.textScalerOf(context).scale(1) >=
        520;
    return Container(
      width: 232 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.4),
      decoration: BoxDecoration(
        color: cores.surfaceContainer.withValues(alpha: .94),
        border: Border(right: BorderSide(color: cores.outlineVariant)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
      // Sem este Material, o realce de toque e teclado some sob o fundo.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 18),
              child: Row(
                children: [
                  const Marca(tamanho: 32),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Frames',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: letra(22, 850, espaco: -.03),
                    ),
                  ),
                ],
              ),
            ),
            if (_obras.isNotEmpty) ...[
              _campoDeBusca(context),
              const SizedBox(height: 12),
            ],
            if (fixas) ..._telasNaLateral(context),
            // O resto rola junto: com muitas bibliotecas, as séries não somem.
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverList.list(
                    children: [
                      if (!fixas) ..._telasNaLateral(context),
                      _rotuloDeGrupo(context, tr('Bibliotecas')),
                      if (acervo.bibliotecas.isNotEmpty)
                        _itemDeBiblioteca(context, null),
                      for (final b in acervo.bibliotecas)
                        _itemDeBiblioteca(context, b),
                      _novaNaLateral(context),
                      if (series.isNotEmpty)
                        _rotuloDeGrupo(context, tr('Séries')),
                    ],
                  ),
                  SliverList.builder(
                    itemCount: nomes.length,
                    itemBuilder: (context, i) => _itemDeSerie(
                      context,
                      nomes[i],
                      series[nomes[i]]!.length,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _itemDoMenu(
              context,
              IconeNovo(Glifo.pasta, ativo: _aparenciaAberta),
              tr('Pastas e arquivos'),
              () => _abrirPastas(context),
            ),
            _itemDoMenu(
              context,
              const IconeNovo(Glifo.aparencia),
              Textos.configuracoes,
              _abrirAparencia,
              ativo: _aparenciaAberta,
            ),
            _perfil(context),
          ],
        ),
      ),
    );
  }

  Widget _perfil(BuildContext context) {
    final nome = _ap.texto('apelido').trim();
    return PerfilFlutuante(
      aparencia: _ap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
        child: Row(
          children: [
            AvatarDoPerfil(aparencia: _ap, tamanho: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: letra(14, 650),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _telasNaLateral(BuildContext context) => [
    _itemDoMenu(
      context,
      const Icone(Desenho.lendo),
      tr('Lendo agora'),
      () => _ir(Secao.lendo),
      ativo: _secao == Secao.lendo,
    ),
    _itemDoMenu(
      context,
      Icone(
        Desenho.biblioteca,
        ativo: _secao == Secao.biblioteca && _serie == null,
      ),
      tr('Biblioteca'),
      () => _ir(Secao.biblioteca),
      ativo: _secao == Secao.biblioteca && _serie == null,
      contagem: _obras.isEmpty ? null : '${_obras.length}',
    ),
    _itemDoMenu(
      context,
      Icone(Desenho.estante, ativo: _secao == Secao.estante),
      tr('Estante'),
      () => _ir(Secao.estante),
      ativo: _secao == Secao.estante,
    ),
    _itemDoMenu(
      context,
      IconeNovo(Glifo.recentes, ativo: _secao == Secao.recentes),
      tr('Recentes'),
      () => _ir(Secao.recentes),
      ativo: _secao == Secao.recentes,
    ),
  ];

  Widget _itemDeSerie(BuildContext context, String nome, int quantas) {
    final cores = Theme.of(context).colorScheme;
    final ativo = _serie == nome;
    final raio = BorderRadius.circular(Raio.botao);
    return Semantics(
      selected: ativo,
      child: Material(
        color: ativo
            ? cores.primary.withValues(alpha: .14)
            : Colors.transparent,
        borderRadius: raio,
        child: Tooltip(
          message: nome,
          waitDuration: const Duration(milliseconds: 600),
          child: InkWell(
            borderRadius: raio,
            onTap: () => _ir(Secao.biblioteca, serie: nome),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _NomeNoMeio(
                        nome,
                        style: letra(13.5, ativo ? 750 : 500, altura: 1.25),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$quantas',
                      style: numeral(15)
                          .copyWith(color: cores.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static List<(Widget, String)> get _telas => [
    (Icone(Desenho.lendo, tamanho: 24), tr('Lendo')),
    (Icone(Desenho.biblioteca, tamanho: 24), tr('Biblioteca')),
    (Icone(Desenho.estante, tamanho: 24), tr('Estante')),
    (IconeNovo(Glifo.aparencia, tamanho: 24), Textos.configuracoes),
  ];

  /// Recentes não tem aba: chega-se pela Biblioteca.
  int get _abaAtual => _aparenciaAberta
      ? 3
      : switch (_secao) {
          Secao.lendo || Secao.ajustes => 0,
          Secao.biblioteca || Secao.recentes => 1,
          Secao.estante => 2,
        };

  void _tocarNaAba(int i) => i == 3 ? _abrirAparencia() : _ir(Secao.values[i]);

  Widget _abas(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return NavigationBar(
      backgroundColor: cores.surfaceContainer,
      selectedIndex: _abaAtual,
      onDestinationSelected: _tocarNaAba,
      destinations: [
        for (final (icone, nome) in _telas)
          NavigationDestination(icon: icone, label: nome),
      ],
    );
  }

  Widget _trilho(BuildContext context) => NavigationRail(
    selectedIndex: _abaAtual,
    onDestinationSelected: _tocarNaAba,
    labelType: NavigationRailLabelType.all,
    groupAlignment: 0,
    scrollable: true,
    destinations: [
      for (final (icone, nome) in _telas)
        NavigationRailDestination(icon: icone, label: Text(nome)),
    ],
  );
}

/// O Frames visto pelo contrato dos estilos. Só aceita o estado de [Inicio].
class EstiloFrames extends EstiloDoApp {
  const EstiloFrames();

  static bool _largo(BuildContext context) =>
      _InicioState._ehLargo(MediaQuery.sizeOf(context));

  @override
  bool get ajustesEmTela => false;

  @override
  Widget casca(BuildContext context, Controle c, Size tela) =>
      (c as _InicioState)._cascaFrames(context, tela);

  @override
  Widget inicio(BuildContext context, Controle c) =>
      (c as _InicioState)._lendo(context, _largo(context));

  @override
  Widget biblioteca(BuildContext context, Controle c) =>
      (c as _InicioState)._biblioteca(context, _largo(context));

  @override
  Widget serie(BuildContext context, Controle c, String nome) =>
      (c as _InicioState)._telaDaSerie(
        context,
        nome,
        c.series[nome] ?? const [],
        _largo(context),
      );

  @override
  Widget ajustes(BuildContext context, Controle c) => PainelAparencia(
    aparencia: c.aparencia,
    aoFechar: (c as _InicioState)._abrirAparencia,
  );

  @override
  Widget vazio(BuildContext context, Controle c) => TelaVazia(
    aparencia: c.aparencia,
    aoAdicionar: (tipo) => unawaited(c.primeiraPasta(tipo)),
    aoAbrir: c.abrirArquivo,
    aoAparencia: (c as _InicioState)._abrirAparencia,
  );

  @override
  Future<void> folha(BuildContext context, String titulo, List<Acao> acoes) =>
      context.findAncestorStateOfType<_InicioState>()?._abrirFolha(
        context,
        titulo,
        acoes,
      ) ??
      ((context as StatefulElement).state as _InicioState)._abrirFolha(
        context,
        titulo,
        acoes,
      );
}
