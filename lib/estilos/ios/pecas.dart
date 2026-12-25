part of 'ios.dart';

/// Tela com o título grande que encolhe na barra ao rolar.
class _PaginaIos extends StatelessWidget {
  const _PaginaIos({
    required this.titulo,
    required this.slivers,
    this.acoes = const [],
  });

  final String titulo;
  final List<Widget> slivers;
  final List<Widget> acoes;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final medidas = MediaQuery.of(context);
    return Material(
      color: cores.surface,
      child: CustomScrollView(
        key: PageStorageKey('ios $titulo'),
        slivers: [
          // A barra do Cupertino esconde o título grande em tela deitada. Na
          // janela do computador e no iPad ele fica.
          MediaQuery(
            data: medidas.size.height < 600
                ? medidas
                : medidas.copyWith(
                    size: Size(
                      medidas.size.width,
                      math.max(medidas.size.height, medidas.size.width + 1),
                    ),
                  ),
            child: CupertinoSliverNavigationBar(
              largeTitle: Text(titulo, maxLines: 1),
              transitionBetweenRoutes: false,
              border: null,
              // Opaca, a barra não desfoca o que passa por baixo.
              backgroundColor: _noToque(context)
                  ? cores.surface
                  : cores.surface.withValues(alpha: .82),
              trailing: acoes.isEmpty
                  ? null
                  : Material(
                      type: MaterialType.transparency,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: acoes,
                      ),
                    ),
            ),
          ),
          ...slivers,
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + 28,
            ),
          ),
        ],
      ),
    );
  }
}

double _margemIos(BuildContext context) =>
    telaLarga(MediaQuery.sizeOf(context)) ? 28 : 16;

double _capaIos(Controle c, BuildContext context) {
  final largo = telaLarga(MediaQuery.sizeOf(context));
  return c.aparencia.valor('capa') * (largo ? 1.05 : .72);
}

/// Botão redondo da barra de navegação.
Widget _botaoDaBarra(
  String dica,
  IconData icone,
  void Function(BuildContext botao) acao,
) => Builder(
  builder: (botao) => Tooltip(
    message: dica,
    child: CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      minimumSize: const Size(40, 40),
      onPressed: () => acao(botao),
      child: Icon(icone, size: 24),
    ),
  ),
);

/// No computador abre um menu ali; no telefone, a folha.
void _abrirAcoes(BuildContext botao, String titulo, List<Acao> acoes) {
  unawaited(
    telaLarga(MediaQuery.sizeOf(botao))
        ? menuNoPonto(botao, acoes, pontoDe(botao))
        : _folhaDeAcoes(botao, titulo, acoes),
  );
}

/// Folha de ações do iOS; no computador, uma lista agrupada num diálogo.
Future<void> _folhaDeAcoes(
  BuildContext context,
  String titulo,
  List<Acao> acoes,
) async {
  if (!telaLarga(MediaQuery.sizeOf(context))) {
    final escolhida = await showCupertinoModalPopup<Acao>(
      context: context,
      builder: (folha) => CupertinoActionSheet(
        title: Text(titulo),
        actions: [
          for (final a in acoes)
            CupertinoActionSheetAction(
              isDestructiveAction: a.perigo,
              isDefaultAction: a.marcada,
              onPressed: () => Navigator.pop(folha, a),
              child: Column(
                children: [
                  Text(a.nome, textAlign: TextAlign.center),
                  if (a.detalhe != null)
                    Text(
                      a.detalhe!,
                      textAlign: TextAlign.center,
                      style: letra(12, 450),
                    ),
                ],
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(folha),
          child: Text(Textos.cancelar),
        ),
      ),
    );
    escolhida?.fazer();
    return;
  }
  final escolhida = await showDialog<Acao>(
    context: context,
    builder: (dialogo) {
      final cores = Theme.of(dialogo).colorScheme;
      return Dialog(
        backgroundColor: cores.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    titulo,
                    textAlign: TextAlign.center,
                    style: letra(17, 750),
                  ),
                ),
                _Grupo(
                  margem: 0,
                  linhas: [
                    for (final a in acoes)
                      _Linha(
                        titulo: a.nome,
                        detalhe: a.detalhe,
                        cor: a.perigo ? cores.error : cores.primary,
                        aoTocar: () => Navigator.pop(dialogo, a),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  escolhida?.fazer();
}

/// Lista agrupada (inset grouped): cantos redondos e divisórias recuadas.
class _Grupo extends StatelessWidget {
  const _Grupo({
    required this.linhas,
    this.titulo,
    this.margem = 16,
    this.recuo = 16,
  });

  final List<Widget> linhas;
  final String? titulo;
  final double margem;

  /// Onde começa a divisória.
  final double recuo;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: margem),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (titulo != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
              child: Semantics(
                header: true,
                child: Text(
                  titulo!,
                  style: letra(
                    13.5,
                    700,
                  ).copyWith(color: cores.onSurfaceVariant),
                ),
              ),
            )
          else
            const SizedBox(height: 14),
          Material(
            color: cores.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, linha) in linhas.indexed) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: recuo,
                      color: cores.outlineVariant,
                    ),
                  linha,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Uma linha de lista agrupada.
class _Linha extends StatelessWidget {
  const _Linha({
    required this.titulo,
    this.detalhe,
    this.antes,
    this.fim,
    this.cor,
    this.aoTocar,
    this.aoMenu,
  });

  final String titulo;
  final String? detalhe;
  final Widget? antes;
  final Widget? fim;
  final Color? cor;
  final VoidCallback? aoTocar;

  /// Toque longo e botão direito.
  final VoidCallback? aoMenu;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final apoio = letra(13, 450).copyWith(color: cores.onSurfaceVariant);
    return InkWell(
      onTap: aoTocar,
      onLongPress: aoMenu,
      onSecondaryTap: aoMenu,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
          child: Row(
            children: [
              if (antes != null) ...[antes!, const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: letra(16, 500).copyWith(color: cor),
                    ),
                    if (detalhe != null) Text(detalhe!, style: apoio),
                  ],
                ),
              ),
              if (fim != null) ...[const SizedBox(width: 8), fim!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Quadradinho colorido com ícone, como nos Ajustes do iPhone.
class _Selo extends StatelessWidget {
  const _Selo(this.icone, this.cor);

  final IconData icone;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    decoration: BoxDecoration(
      color: cor,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Icon(icone, size: 19, color: const Color(0xFFFFFFFF)),
  );
}

/// Capa com nome embaixo, como nos Livros do iPhone.
class _PecaIos extends StatelessWidget {
  const _PecaIos({
    required this.c,
    required this.obra,
    required this.nome,
    required this.aoTocar,
    required this.acoes,
    this.legenda,
    this.avanco,
    this.pilha = false,
  });

  final Controle c;
  final Obra obra;
  final String nome;
  final String? legenda;
  final double? avanco;
  final bool pilha;
  final VoidCallback aoTocar;
  final List<Acao> acoes;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: aoTocar,
      onLongPress: () => unawaited(_folhaDeAcoes(context, nome, acoes)),
      onSecondaryTapUp: (t) =>
          unawaited(menuNoPonto(context, acoes, t.globalPosition)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SizedBox.expand(child: Capa(c.acervo, obra, pilha: pilha)),
          ),
          const SizedBox(height: 8),
          Text(
            nome,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: letra(13.5, 650),
          ),
          if (avanco != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 2),
              child: LinearProgressIndicator(
                value: avanco,
                minHeight: 3,
                borderRadius: BorderRadius.circular(2),
                backgroundColor: cores.outlineVariant,
              ),
            ),
          if (legenda != null)
            Text(
              legenda!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: letra(12, 450).copyWith(color: cores.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

_PecaIos _edicaoIos(
  BuildContext context,
  Controle c,
  Obra o, {
  bool curto = true,
}) => _PecaIos(
  c: c,
  obra: o,
  nome: rotuloDaObra(o, curto: curto),
  legenda: situacaoDaObra(c, o) ?? o.nome.serie,
  avanco: avancoDaObra(c, o),
  aoTocar: () => unawaited(_folhaDaObra(context, c, o)),
  acoes: c.acoesDaEdicao(o),
);

_PecaIos _serieIos(Controle c, String nome, List<Obra> edicoes) => _PecaIos(
  c: c,
  obra: edicoes.first,
  nome: nome,
  pilha: edicoes.length > 1,
  legenda: resumoDaSerie(c, edicoes),
  aoTocar: () => c.ir(Secao.biblioteca, serie: nome),
  acoes: c.acoesDaSerie(nome, edicoes),
);

/// Título de seção com a ação em texto azul à direita.
class _Secao extends StatelessWidget {
  const _Secao(this.titulo, {this.acao, this.aoTocar});

  final String titulo;
  final String? acao;
  final void Function(BuildContext botao)? aoTocar;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        _margemIos(context),
        18,
        _margemIos(context),
        4,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(titulo, style: letra(21, 800, espaco: -.015)),
            ),
          ),
          if (acao != null)
            Builder(
              builder: (botao) => CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 36),
                onPressed: () => aoTocar!(botao),
                child: Text(acao!, style: letra(15, 550)),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Botão em pílula sobre a cor da capa.
Widget _pilulaBranca(String texto, VoidCallback acao) => CupertinoButton(
  color: const Color(0xFFFFFFFF),
  borderRadius: BorderRadius.circular(100),
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
  minimumSize: const Size(44, 44),
  onPressed: acao,
  child: Text(
    texto,
    style: letra(15, 750).copyWith(color: const Color(0xFF141416)),
  ),
);

/// Folha com os dados de uma edição; sobe no telefone, centraliza no PC.
Future<void> _folhaDaObra(BuildContext context, Controle c, Obra obra) async {
  Widget corpo(BuildContext folha) {
    final cores = Theme.of(folha).colorScheme;
    void sair(VoidCallback depois) {
      Navigator.pop(folha);
      depois();
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 5,
            decoration: BoxDecoration(
              color: cores.outlineVariant,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(width: 140, height: 210, child: Capa(c.acervo, obra)),
          const SizedBox(height: 16),
          Text(
            obra.nome.titulo,
            textAlign: TextAlign.center,
            style: letra(20, 800),
          ),
          const SizedBox(height: 4),
          Text(
            situacaoDaObra(c, obra) ?? tr('Ainda não começou'),
            style: letra(14, 450).copyWith(color: cores.onSurfaceVariant),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              color: cores.primary,
              borderRadius: BorderRadius.circular(14),
              onPressed: () => sair(() => unawaited(c.ler(obra.path))),
              child: Text(
                c.acervo.emAndamento(obra) ? Textos.continuarLendo : tr('Ler'),
                style: letra(16, 750).copyWith(color: cores.onPrimary),
              ),
            ),
          ),
          _Grupo(
            margem: 0,
            linhas: [
              for (final a in c.acoesDaEdicao(obra).skip(1))
                _Linha(
                  titulo: a.nome,
                  cor: cores.primary,
                  aoTocar: () => sair(a.fazer),
                ),
            ],
          ),
        ],
      ),
    );
  }

  final fundo = Theme.of(context).colorScheme.surface;
  if (telaLarga(MediaQuery.sizeOf(context))) {
    await showDialog<void>(
      context: context,
      builder: (folha) => Dialog(
        backgroundColor: fundo,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: corpo(folha),
        ),
      ),
    );
  } else {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: fundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (folha) => SafeArea(child: corpo(folha)),
    );
  }
}
