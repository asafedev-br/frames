part of 'quadrinhos.dart';

// A ficha da edição e as folhas de ações.

/// Abre por cima, como um quadro que salta da página.
Future<T?> _porCima<T>(BuildContext context, WidgetBuilder builder) {
  final parado = _parado(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('Fechar'),
    barrierColor: const Color(0xD0120E16),
    transitionDuration: Duration(milliseconds: parado ? 0 : 360),
    pageBuilder: (context, _, _) => _ComEsc(
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Material(
              type: MaterialType.transparency,
              child: Builder(builder: builder),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (context, a, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: a, curve: const Interval(0, .4)),
      child: ScaleTransition(
        scale: Tween(
          begin: .82,
          end: 1.0,
        ).animate(CurvedAnimation(parent: a, curve: _pula)),
        child: child,
      ),
    ),
  );
}

/// Esc fecha o que está por cima. O foco é pedido depois de montar: o campo
/// ou o botão de baixo não podem ficar com ele.
class _ComEsc extends StatefulWidget {
  const _ComEsc({required this.child});

  final Widget child;

  @override
  State<_ComEsc> createState() => _ComEscState();
}

class _ComEscState extends State<_ComEsc> {
  final _foco = FocusNode(debugLabel: tr('por cima'));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _foco.requestFocus();
    });
  }

  @override
  void dispose() {
    _foco.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          Navigator.of(context).maybePop(),
    },
    child: Focus(focusNode: _foco, child: widget.child),
  );
}

Future<void> _folhaGibi(
  BuildContext context,
  String titulo,
  List<Acao> acoes,
) async {
  // A ação roda depois de a folha sair, para poder abrir outra.
  final escolhida = await _porCima<Acao>(
    context,
    (folha) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: _Quadro(
        cantos: _Cantos.torto(titulo.length, 8),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                titulo,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: _titulo(24),
              ),
              const SizedBox(height: 12),
              for (final a in acoes)
                _Linha(a, () => Navigator.of(folha).pop(a)),
            ],
          ),
        ),
      ),
    ),
  );
  escolhida?.fazer();
}

class _Linha extends StatelessWidget {
  const _Linha(this.a, this.aoTocar);

  final Acao a;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final fundo = a.marcada ? cores.tertiary : cores.surface;
    final letraCor = a.marcada
        ? cores.onTertiary
        : a.perigo
        ? cores.error
        : cores.onSurface;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, right: 4),
      child: _Toque(
        aoTocar: aoTocar,
        marcado: a.marcada,
        cresce: 1.02,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: fundo,
            border: Border.all(color: cores.outline, width: 2.5),
            boxShadow: [
              BoxShadow(color: cores.outline, offset: const Offset(3, 4)),
            ],
          ),
          child: Row(
            children: [
              IconeNovo(a.glifo, cor: letraCor, tamanho: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.nome, style: _fala(17, cor: letraCor)),
                    if (a.detalhe != null)
                      Text(a.detalhe!, style: _corpo(12, cor: letraCor)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A ficha: a capa num quadro, os dados em legendas e as ações em balões.
Future<void> _abrirFichaGibi(
  BuildContext context,
  Controle c,
  Obra obra,
) async {
  final sobre = Overlay.of(context, rootOverlay: true);
  final feito = await _porCima<Acao>(
    context,
    (ficha) => _Ficha(c, obra, (a) => Navigator.of(ficha).pop(a)),
  );
  if (feito == null) return;
  if (feito.glifo == Glifo.ler && sobre.mounted) {
    await _abrirEdicao(sobre.context, c, obra, null, camada: sobre);
  } else {
    feito.fazer();
  }
}

class _Ficha extends StatelessWidget {
  const _Ficha(this.c, this.obra, this.escolher);

  final Controle c;
  final Obra obra;
  final ValueChanged<Acao> escolher;

  @override
  Widget build(BuildContext context) {
    final m = c.acervo.progresso(obra.path);
    final andando = c.acervo.emAndamento(obra);
    final situacao = andando
        ? tr('Você parou na página {0} de {1}.', [m!.pagina + 1, m.total])
        : c.lida(obra)
        ? tr('Lida até o FIM.')
        : tr('Ainda por ler...');
    final acoes = c.acoesDaEdicao(obra);
    final extensao = p.extension(obra.path).replaceFirst('.', '').toUpperCase();
    final capa = _Quadro(
      cor: Gibi.azul,
      foco: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: _CapaGibi(
        c,
        obra,
        giro: -.035,
        alinha: Alignment.center,
        aoTocar: () => escolher(acoes.first),
        aoSegurar: () {},
      ),
    );
    final dados = _Quadro(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(obra.nome.serie, style: _titulo(30))),
                const SizedBox(width: 8),
                _Selo(
                  Glifo.limpar,
                  tr('Fechar'),
                  () => Navigator.of(context).pop(),
                  lado: 36,
                ),
              ],
            ),
            if (obra.nome.numero != null)
              Text(
                '${obra.nome.numero}',
                style: _titulo(56).copyWith(
                  shadows: _relevo(Theme.of(context).colorScheme.tertiary, 5),
                ),
              ),
            const SizedBox(height: 8),
            _Legenda(situacao),
            const SizedBox(height: 14),
            Text(
              '${extensao.isEmpty ? tr('Pasta de imagens') : extensao}'
              '${m != null && m.total > 0 ? ', ${contar(m.total, tr('página'), tr('páginas'))}' : ''}',
              style: _corpo(13, peso: 700),
            ),
            Text(
              obra.path,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: _corpo(
                12,
                cor: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            for (final a in acoes) _Linha(a, () => escolher(a)),
          ],
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, limites) {
        final largo = limites.maxWidth >= 640;
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820, maxHeight: 620),
          child: largo
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 4, child: capa),
                    const SizedBox(width: 14),
                    Expanded(flex: 5, child: dados),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 3, child: capa),
                    const SizedBox(height: 14),
                    Expanded(flex: 7, child: dados),
                  ],
                ),
        );
      },
    );
  }
}
