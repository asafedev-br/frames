part of 'inicio.dart';

/// O que o editor devolve. [remover] ignora o resto.
typedef _Edicao = ({
  String nome,
  Direcao direcao,
  List<String> pastas,
  bool remover,
});

/// Lista, troca e edição de bibliotecas.
extension _Bibliotecas on _InicioState {
  /// Linha da lateral. A escolhida ganha o botão de opções, que também serve
  /// ao teclado; o botão direito vale em qualquer uma.
  Widget _itemDeBiblioteca(BuildContext context, Biblioteca? b) {
    final cores = Theme.of(context).colorScheme;
    final ativo = acervo.atual?.id == b?.id;
    final raio = BorderRadius.circular(24);
    return Semantics(
      selected: ativo,
      child: Material(
        color: ativo ? cores.primaryContainer : Colors.transparent,
        borderRadius: raio,
        child: InkWell(
          borderRadius: raio,
          onTap: () => _trocar(b?.id),
          onSecondaryTapUp: b == null
              ? null
              : (toque) => _opcoesDaBiblioteca(b, toque.globalPosition),
          onLongPress: b == null ? null : () => _opcoesDaBiblioteca(b, null),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.only(left: 12, right: 6),
              child: Row(
                children: [
                  IconeNovo(
                    b?.direcao.glifo ?? Glifo.tudo,
                    tamanho: 24,
                    cor: ativo ? cores.onSurface : cores.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      b?.nome ?? tr('Tudo'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      semanticsLabel: b == null
                          ? tr('Tudo')
                          : '${b.nome}, ${b.direcao.nome}',
                      style: letra(13.5, ativo ? 750 : 500),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      '${acervo.obrasDe(b?.id).length}',
                      style: numeral(15)
                          .copyWith(color: cores.onSurfaceVariant),
                    ),
                  ),
                  if (b != null && ativo)
                    Builder(
                      builder: (botao) => IconButton(
                        tooltip: tr('Opções de {0}', [b.nome]),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          final caixa = botao.findRenderObject()! as RenderBox;
                          _opcoesDaBiblioteca(
                            b,
                            caixa.localToGlobal(Offset(0, caixa.size.height)),
                          );
                        },
                        icon: const IconeNovo(Glifo.mais, tamanho: 24),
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

  Widget _novaNaLateral(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final raio = BorderRadius.circular(24);
    return InkWell(
      borderRadius: raio,
      onTap: () => unawaited(_editarBiblioteca(null)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              IconeNovo(Glifo.adicionar, tamanho: 24, cor: cores.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('Nova biblioteca'),
                  style: letra(13.5, 650).copyWith(color: cores.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// No telefone, o título da tela abre a mesma lista, numa folha.
  Future<void> _escolherBiblioteca() async {
    final cores = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: cores.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (folha) {
        final lista = <Biblioteca?>[null, ...acervo.bibliotecas];
        final total = lista.length + 1;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
                  child: Text(
                    tr('Bibliotecas'),
                    style: letra(22, 800, espaco: -.02),
                  ),
                ),
                for (final (i, b) in lista.indexed) ...[
                  _linhaDeBiblioteca(folha, b, _cantosDoGrupo(i, total)),
                  const SizedBox(height: 2),
                ],
                _linha(
                  folha,
                  Acao(
                    Glifo.adicionar,
                    tr('Nova biblioteca'),
                    () => unawaited(_editarBiblioteca(null)),
                    matiz: 265,
                  ),
                  _cantosDoGrupo(total - 1, total),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _linhaDeBiblioteca(
    BuildContext folha,
    Biblioteca? b,
    BorderRadius cantos,
  ) {
    final cores = Theme.of(folha).colorScheme;
    final ativo = acervo.atual?.id == b?.id;
    final raio = ativo ? BorderRadius.circular(32) : cantos;
    final edicoes = _InicioState._contar(
      acervo.obrasDe(b?.id).length,
      tr('edição'),
      tr('edições'),
    );
    void opcoes() {
      Navigator.pop(folha);
      _opcoesDaBiblioteca(b!, null);
    }

    return Semantics(
      selected: ativo,
      child: Material(
        color: ativo ? cores.primaryContainer : _fundoDeGrupo(folha),
        borderRadius: raio,
        child: InkWell(
          borderRadius: raio,
          onTap: () {
            Navigator.pop(folha);
            _trocar(b?.id);
          },
          onLongPress: b == null ? null : opcoes,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              child: Row(
                children: [
                  _Bolinha(
                    b?.direcao.matiz ?? 35,
                    IconeNovo(b?.direcao.glifo ?? Glifo.tudo),
                    tamanho: 40,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b?.nome ?? tr('Tudo'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: letra(15.5, ativo ? 750 : 650),
                        ),
                        Text(
                          b == null ? edicoes : '${b.direcao.nome}, $edicoes',
                          style: letra(
                            12.5,
                            450,
                          ).copyWith(color: cores.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  if (b != null)
                    IconButton(
                      tooltip: tr('Opções de {0}', [b.nome]),
                      onPressed: opcoes,
                      icon: const IconeNovo(Glifo.mais),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _opcoesDaBiblioteca(Biblioteca b, Offset? onde) =>
      unawaited(_menu(context, b.nome, _acoesDaBiblioteca(b), onde));

  List<Acao> _acoesDaBiblioteca(Biblioteca b) {
    final i = acervo.bibliotecas.indexOf(b);
    return [
      Acao(
        Glifo.editar,
        tr('Editar nome, tipo e pastas'),
        () => unawaited(_editarBiblioteca(b)),
        matiz: 212,
      ),
      if (i > 0)
        Acao(
          Glifo.subir,
          tr('Mover para cima'),
          () => unawaited(acervo.reordenar(b.id, -1)),
          matiz: 265,
        ),
      if (i < acervo.bibliotecas.length - 1)
        Acao(
          Glifo.descer,
          tr('Mover para baixo'),
          () => unawaited(acervo.reordenar(b.id, 1)),
          matiz: 265,
        ),
      Acao(
        Glifo.tirar,
        tr('Remover biblioteca'),
        () => unawaited(_removerBiblioteca(b)),
        matiz: 8,
        perigo: true,
      ),
    ];
  }

  Future<bool> _confirmarRemocao(Biblioteca b) async {
    final sim = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.all(16),
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          tr('Remover {0}?', [b.nome]),
          style: letra(22, 800, espaco: -.02),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Text(
            tr(
              'A biblioteca sai do Frames. As pastas e os arquivos continuam onde estão, e o progresso de leitura fica guardado.',
            ),
            style: letra(15, 450, altura: 1.4),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: Text(tr('Cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogo, true),
            child: Text(tr('Remover biblioteca')),
          ),
        ],
      ),
    );
    return sim ?? false;
  }

  Future<void> _removerBiblioteca(Biblioteca b) async {
    if (!await _confirmarRemocao(b) || !mounted) return;
    if (acervo.atual?.id == b.id) _trocar(null);
    await acervo.remover(b.id);
  }

  /// Diálogo no computador, folha no telefone. Nada muda antes de salvar.
  Future<void> _editarBiblioteca(Biblioteca? b) async {
    final largo = _InicioState._ehLargo(MediaQuery.sizeOf(context));
    final fundo = Theme.of(context).colorScheme.surface;
    final editor = _Editor(b, largo: largo);
    final feito = largo
        ? await showDialog<_Edicao>(
            context: context,
            builder: (_) => Dialog(
              backgroundColor: fundo,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(32),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: editor,
              ),
            ),
          )
        : await showModalBottomSheet<_Edicao>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            showDragHandle: true,
            backgroundColor: fundo,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            // O teclado não cobre os botões.
            builder: (folha) => Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(folha).bottom,
              ),
              child: SafeArea(child: editor),
            ),
          );
    if (feito == null || !mounted) return;
    if (b == null) {
      _ir(Secao.biblioteca);
      final nova = await acervo.criar(feito.nome, feito.direcao);
      await acervo.escolher(nova.id);
      // Depois de escolhida, para a varredura já aparecer nela.
      await acervo.editar(nova.id, pastas: feito.pastas);
    } else if (feito.remover) {
      await _removerBiblioteca(b);
    } else {
      await acervo.editar(
        b.id,
        nome: feito.nome,
        direcao: feito.direcao,
        pastas: feito.pastas,
      );
    }
  }
}

class _Editor extends StatefulWidget {
  const _Editor(this.biblioteca, {required this.largo});

  /// Nula ao criar.
  final Biblioteca? biblioteca;
  final bool largo;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final _nome = TextEditingController(text: widget.biblioteca?.nome);
  late Direcao _direcao = widget.biblioteca?.direcao ?? Direcao.ocidental;
  late final _pastas = [...?widget.biblioteca?.pastas];

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  /// O nome de quem não digitou nenhum: o da primeira pasta, senão o do tipo.
  String get _sugerido {
    final pasta = _pastas.firstOrNull;
    return pasta == null ? _direcao.nome : _InicioState._nomeDaPasta(pasta);
  }

  Future<void> _adicionar() async {
    final pasta = await getDirectoryPath();
    if (pasta == null || !mounted || _pastas.contains(pasta)) return;
    setState(() => _pastas.add(pasta));
  }

  void _fechar({bool remover = false}) {
    final digitado = _nome.text.trim();
    Navigator.pop<_Edicao>(context, (
      nome: digitado.isNotEmpty
          ? digitado
          : widget.biblioteca?.nome ?? _sugerido,
      direcao: _direcao,
      pastas: _pastas,
      remover: remover,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final nova = widget.biblioteca == null;
    final apagado = letra(13.5, 450).copyWith(color: cores.onSurfaceVariant);
    const borda = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(20)),
      borderSide: BorderSide.none,
    );
    Widget rotulo(String texto, [String? valor]) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 10),
      child: Row(
        children: [
          Text(texto, style: letra(15, 700)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(valor ?? '', textAlign: TextAlign.end, style: apagado),
          ),
        ],
      ),
    );
    final linhas = _pastas.length + 1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(24, widget.largo ? 24 : 0, 24, 0),
          child: Text(
            nova ? tr('Nova biblioteca') : tr('Editar biblioteca'),
            style: letra(22, 800, espaco: -.02),
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                rotulo(tr('Nome')),
                TextField(
                  controller: _nome,
                  autofocus: nova && widget.largo,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _fechar(),
                  style: letra(15, 550),
                  decoration: InputDecoration(
                    hintText: _sugerido,
                    hintStyle: letra(
                      15,
                      450,
                    ).copyWith(color: cores.onSurfaceVariant),
                    filled: true,
                    fillColor: _fundoDeGrupo(context),
                    contentPadding: const EdgeInsets.all(18),
                    border: borda,
                    enabledBorder: borda,
                    focusedBorder: borda.copyWith(
                      borderSide: BorderSide(color: cores.primary, width: 2),
                    ),
                  ),
                ),
                rotulo(tr('Tipo'), _direcao.sentido),
                Segmentado<Direcao>(
                  opcoes: Direcao.values,
                  atual: _direcao,
                  nome: (d) => d.nome,
                  glifo: (d) => d.glifo,
                  escolher: (d) => setState(() => _direcao = d),
                ),
                rotulo(tr('Pastas')),
                for (final (i, pasta) in _pastas.indexed) ...[
                  Material(
                    color: _fundoDeGrupo(context),
                    borderRadius: _cantosDoGrupo(i, linhas),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 6, 8),
                      child: Row(
                        children: [
                          const IconeNovo(Glifo.pasta),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _InicioState._nomeDaPasta(pasta),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: letra(14.5, 650),
                                ),
                                _NomeNoMeio(
                                  pasta,
                                  linhas: 1,
                                  style: apagado.copyWith(fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: tr('Tirar {0}', [
                              _InicioState._nomeDaPasta(pasta),
                            ]),
                            onPressed: () =>
                                setState(() => _pastas.removeAt(i)),
                            icon: const IconeNovo(Glifo.limpar, tamanho: 24),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Material(
                  color: _fundoDeGrupo(context),
                  borderRadius: _cantosDoGrupo(linhas - 1, linhas),
                  child: InkWell(
                    onTap: _adicionar,
                    borderRadius: _cantosDoGrupo(linhas - 1, linhas),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          IconeNovo(Glifo.adicionar, cor: cores.primary),
                          const SizedBox(width: 14),
                          Text(
                            tr('Adicionar pasta'),
                            style: letra(
                              14.5,
                              650,
                            ).copyWith(color: cores.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
                  child: Text(
                    tr(
                      'O Frames só lê as pastas: nada é copiado, movido ou apagado.',
                    ),
                    style: apagado,
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          // Com fonte grande os botões empilham em vez de estourar.
          child: Row(
            children: [
              if (!nova)
                TextButton(
                  onPressed: () => _fechar(remover: true),
                  style: TextButton.styleFrom(
                    foregroundColor: cores.error,
                    minimumSize: const Size(48, 48),
                    textStyle: letra(14, 650),
                  ),
                  child: Text(tr('Remover')),
                ),
              Expanded(
                child: OverflowBar(
                  alignment: MainAxisAlignment.end,
                  overflowAlignment: OverflowBarAlignment.end,
                  spacing: 8,
                  overflowSpacing: 4,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        textStyle: letra(14, 650),
                      ),
                      child: Text(tr('Cancelar')),
                    ),
                    FilledButton(
                      onPressed: _fechar,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        textStyle: letra(14.5, 700),
                      ),
                      child: Text(nova ? tr('Criar biblioteca') : tr('Salvar')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
