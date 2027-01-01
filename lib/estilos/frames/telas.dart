part of '../../biblioteca/inicio.dart';

const _branco = Color(0xFFFFFFFF);

/// As telas: Lendo agora, Biblioteca, série, Estante, Recentes e a ficha.
extension _Telas on _InicioState {
  Widget _conteudo(BuildContext context, bool largo) {
    if (acervo.bibliotecas.isEmpty) {
      return TelaVazia(
        aparencia: _ap,
        aoAdicionar: (tipo) => unawaited(_primeiraPasta(tipo)),
        aoAbrir: _abrirArquivo,
        aoAparencia: _abrirAparencia,
      );
    }
    if (_obras.isEmpty) return _semNada(context, largo);
    return Column(
      children: [
        if (acervo.varrendo)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(tr('Procurando quadrinhos: {0}', [acervo.achados])),
            ),
          ),
        for (final pasta in acervo.sumidasDe(acervo.atual?.id))
          _sumida(context, pasta),
        if (_secao == Secao.biblioteca &&
            _serie == null &&
            _busca.text.isEmpty &&
            acervo.colecoes.isNotEmpty)
          FaixaDeColecoes(acervo, margem: _margem(largo), abrir: organizar),
        Expanded(
          child: switch (_secao) {
            Secao.lendo || Secao.ajustes => _lendo(context, largo),
            Secao.biblioteca => _biblioteca(context, largo),
            Secao.estante => _estante(context, largo),
            Secao.recentes => _recentes(context, largo),
          },
        ),
      ],
    );
  }

  /// A primeira pasta já nasce na biblioteca do tipo escolhido.
  Future<void> _primeiraPasta(Direcao tipo) async {
    final pasta = await getDirectoryPath();
    if (pasta == null) return;
    _ir(Secao.biblioteca);
    if (tipo != Direcao.ocidental) {
      final b = await acervo.criar(tipo.nome, tipo);
      await acervo.adicionarPasta(pasta, biblioteca: b.id);
    } else {
      await acervo.adicionarPasta(pasta);
    }
  }

  // Cabeçalho.

  double _margem(bool largo) =>
      largo ? 40 : (MediaQuery.sizeOf(context).width < 600 ? 18 : 24);

  bool get _baixa => MediaQuery.sizeOf(context).height < 500;

  Widget _botaoDeTopo(String dica, Widget icone, VoidCallback acao) {
    final cores = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: dica,
      onPressed: acao,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(48),
        backgroundColor: cores.surfaceContainer,
        foregroundColor: cores.onSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Raio.botao),
          side: BorderSide(color: cores.outlineVariant),
        ),
      ),
      icon: icone,
    );
  }

  /// Título da tela. No telefone leva os atalhos e a troca de biblioteca: no
  /// próprio título quando ele é a biblioteca, senão embaixo.
  Widget _cabecalho(
    BuildContext context,
    String titulo,
    bool largo, {
    String? legenda,
    bool daBiblioteca = false,
    Widget? fim,
  }) {
    final cores = Theme.of(context).colorScheme;
    final texto = Text(
      titulo,
      maxLines: largo ? null : 1,
      overflow: largo ? null : TextOverflow.ellipsis,
      style: letra(largo ? 34 : 28, 850, altura: 1.1, espaco: -.025),
    );
    final seletor = !largo && acervo.bibliotecas.isNotEmpty;
    final atual = acervo.atual;
    Widget troca(Widget filho) => Semantics(
      button: true,
      hint: tr('Trocar de biblioteca'),
      child: InkWell(
        borderRadius: BorderRadius.circular(Raio.botao),
        onTap: () => unawaited(_escolherBiblioteca()),
        onLongPress: atual == null
            ? null
            : () => _opcoesDaBiblioteca(atual, null),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: filho,
        ),
      ),
    );
    // Com fonte grande o título encolhe em vez de partir a palavra.
    final encolhe = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: seletor && daBiblioteca
          ? ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: texto,
            )
          : texto,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (seletor && daBiblioteca)
                troca(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: encolhe),
                      const SizedBox(width: 6),
                      const IconeNovo(Glifo.abrir, tamanho: 24),
                    ],
                  ),
                )
              else
                encolhe,
              if (legenda != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    legenda,
                    style: letra(
                      14,
                      500,
                    ).copyWith(color: cores.onSurfaceVariant),
                  ),
                ),
              if (seletor && !daBiblioteca)
                troca(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          atual?.nome ?? tr('Tudo'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: letra(14, 700),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const IconeNovo(Glifo.abrir, tamanho: 24),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (fim != null) ...[const SizedBox(width: 12), fim],
        if (!largo) ...[
          const SizedBox(width: 8),
          PerfilFlutuante(
            aparencia: _ap,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: AvatarDoPerfil(aparencia: _ap, tamanho: 38),
            ),
          ),
          const SizedBox(width: 8),
          _botaoDeTopo(
            tr('Recentes'),
            const IconeNovo(Glifo.recentes, tamanho: 24),
            () => _ir(Secao.recentes),
          ),
          const SizedBox(width: 8),
          _botaoDeTopo(
            tr('Pastas e arquivos'),
            const IconeNovo(Glifo.pasta, tamanho: 24),
            () => _abrirPastas(context),
          ),
        ],
      ],
    );
  }

  /// Chave Capas | Estante do protótipo.
  Widget _chaveDeVista({
    required bool estante,
    required void Function(bool estante) aoMudar,
  }) {
    final cores = Theme.of(context).colorScheme;
    Widget lado(String nome, Desenho icone, bool vale) {
      final ligado = estante == vale;
      return Semantics(
        button: true,
        selected: ligado,
        child: Material(
          color: ligado ? cores.surfaceContainer : Colors.transparent,
          elevation: ligado ? 1.5 : 0,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: ligado ? null : () => aoMudar(vale),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icone(icone, tamanho: 24, cor: cores.onSurface),
                    const SizedBox(width: 8),
                    Text(
                      nome,
                      style: letra(14, 700).copyWith(color: cores.onSurface),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: cores.outlineVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            lado(tr('Capas'), Desenho.pagina, false),
            const SizedBox(width: 3),
            lado(tr('Estante'), Desenho.estante, true),
          ],
        ),
      ),
    );
  }

  /// Filtros como linha de texto, a escolhida sublinhada.
  Widget _filtros() {
    final cores = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final f in Filtro.values)
            Semantics(
              button: true,
              selected: _filtro == f,
              child: InkWell(
                onTap: () => _refazer(() => _filtro = f),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(minHeight: 48),
                  margin: const EdgeInsets.only(right: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 3,
                        color: _filtro == f
                            ? cores.primary
                            : Colors.transparent,
                      ),
                    ),
                  ),
                  child: Text(
                    f.nome,
                    style: letra(14, _filtro == f ? 800 : 550).copyWith(
                      color: _filtro == f
                          ? cores.onSurface
                          : cores.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _botaoDeOrdem(BuildContext context, {required bool naSerie}) {
    String nome(Ordem o) => naSerie ? o.naSerie : o.naBiblioteca;
    final estreito = MediaQuery.sizeOf(context).width < 600;
    return Builder(
      builder: (botao) {
        Future<void> abrir() async {
          final caixa = botao.findRenderObject()! as RenderBox;
          final onde = caixa.localToGlobal(Offset(0, caixa.size.height + 4));
          await _menu(context, tr('Ordenar'), [
            for (final o in Ordem.values)
              Acao(
                o == _ordem ? Glifo.lida : Glifo.naoLida,
                nome(o),
                () => _ordenarPor(o),
              ),
          ], onde);
        }

        if (estreito) {
          return IconButton(
            tooltip: tr('Ordenar: {0}', [nome(_ordem)]),
            onPressed: abrir,
            icon: const IconeNovo(Glifo.ordenar, tamanho: 24),
          );
        }
        return TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            textStyle: letra(14, 650),
          ),
          onPressed: abrir,
          icon: const IconeNovo(Glifo.ordenar, tamanho: 24),
          label: Text(nome(_ordem)),
        );
      },
    );
  }

  Widget _controles(BuildContext context, {required bool naSerie}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(child: _filtros()),
            _botaoDeOrdem(context, naSerie: naSerie),
          ],
        ),
      );

  // Lendo agora.

  Obra get _destaqueAtual =>
      acervo.lendoDe(acervo.atual?.id).firstOrNull ??
      _obras.firstWhere((o) => !_lida(o), orElse: () => _obras.first);

  Widget _lendo(BuildContext context, bool largo) {
    final lendo = acervo.lendoDe(acervo.atual?.id);
    final margem = _margem(largo);
    // Sem nada começado, o destaque convida a começar pela primeira não lida.
    final destaque = _destaqueAtual;
    final seguir = _aSeguir(lendo).take(9).toList();
    final roda = [...lendo, ...seguir];
    return ListView(
      key: const PageStorageKey('lendo'),
      padding: const EdgeInsets.only(bottom: 40),
      children: [
        if (!largo)
          Padding(
            padding: EdgeInsets.fromLTRB(margem, _baixa ? 8 : 16, margem, 12),
            child: _cabecalho(context, tr('Lendo agora'), false),
          ),
        switch (_ap.texto('inicio')) {
          'carrossel' when roda.length > 1 => _carrossel(context, roda, largo),
          'lista' => _lista(
            context,
            [destaque, ...roda.where((o) => o.path != destaque.path)],
            margem,
            largo,
          ),
          _ => _destaque(context, destaque, largo),
        },
        if (_ap.texto('inicio') != 'lista') ...[
          if (lendo.length > 1)
            _fileira(
              context,
              tr('Também em andamento'),
              lendo.sublist(1),
              margem,
            ),
          if (seguir.isNotEmpty)
            _fileira(context, tr('A seguir'), seguir, margem),
        ],
      ],
    );
  }

  Widget _botaoBranco(String texto, VoidCallback acao) => FilledButton(
    onPressed: acao,
    style: FilledButton.styleFrom(
      backgroundColor: _branco,
      foregroundColor: const Color(0xFF141416),
    ),
    child: Text(texto),
  );

  /// O destaque de ponta a ponta, na cor da capa, com retícula.
  Widget _destaque(BuildContext context, Obra obra, bool largo) {
    final marca = acervo.progresso(obra.path);
    final comecada = marca != null && acervo.emAndamento(obra);
    const suave = Color(0xDCFFFFFF);
    final baixa = _baixa;
    final banner = _ap.texto('banner');
    final escala = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);

    Widget texto(bool centro) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centro
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          obra.nome.serie,
          textScaler: escala,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          textAlign: centro ? TextAlign.center : TextAlign.start,
          style: letra(
            largo ? 50 : (baixa ? 24 : 32),
            880,
            altura: 1.02,
            espaco: -.03,
          ).copyWith(color: _branco),
        ),
        if (obra.nome.numero != null)
          Text(
            '${obra.nome.numero}',
            textScaler: escala,
            style: numeral(largo ? 76 : (baixa ? 34 : 48))
                .copyWith(color: _branco, height: .95),
          ),
        SizedBox(height: baixa ? 6 : 14),
        Text(
          comecada
              ? tr('Você parou na página {0} de {1}', [
                  marca.pagina + 1,
                  marca.total,
                ])
              : tr('Ainda não começou'),
          textAlign: centro ? TextAlign.center : TextAlign.start,
          style: letra(16, 500).copyWith(color: suave),
        ),
        if (comecada) ...[
          SizedBox(height: baixa ? 8 : 14),
          ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SizedBox(
                width: double.infinity,
                height: 18,
                child: CustomPaint(painter: Tiques(marca.pagina, marca.total)),
              ),
            ),
          ),
        ],
        SizedBox(height: baixa ? 10 : 26),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: centro ? WrapAlignment.center : WrapAlignment.start,
          children: [
            _botaoBranco(
              comecada ? tr('Continuar lendo') : tr('Começar a ler'),
              () => _ler(obra.path),
            ),
            OutlinedButton(
              onPressed: () => _ir(Secao.biblioteca, serie: _nomeDaSerie(obra)),
              style: OutlinedButton.styleFrom(
                foregroundColor: _branco,
                side: const BorderSide(color: Color(0x80FFFFFF), width: 1.5),
              ),
              child: Text(tr('Ver a série')),
            ),
          ],
        ),
      ],
    );

    Widget capa(double largura) => SizedBox(
      width: largura,
      height: largura * 1.5,
      child: Semantics(
        button: true,
        label: tr('Ficha de {0}', [obra.nome.titulo]),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => _abrirFicha(obra),
            child: Capa(key: ValueKey(obra.path), acervo, obra),
          ),
        ),
      ),
    );

    return FutureBuilder(
      future: acervo.capa(obra),
      builder: (context, pronta) => AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: pronta.data?.cor ?? Acervo.corSemCapa,
          image: banner.isEmpty
              ? null
              : DecorationImage(
                  image: ResizeImage(
                    FileImage(File(banner)),
                    width:
                        (MediaQuery.sizeOf(context).width *
                                MediaQuery.devicePixelRatioOf(context))
                            .round(),
                  ),
                  fit: BoxFit.cover,
                  colorFilter: const ColorFilter.mode(
                    Color(0x99000000),
                    BlendMode.darken,
                  ),
                  onError: (_, _) {},
                ),
        ),
        child: LayoutBuilder(
          builder: (context, limites) {
            final emColuna = limites.maxWidth < 560;
            final conteudo = Padding(
              padding: emColuna
                  ? const EdgeInsets.fromLTRB(20, 24, 20, 28)
                  : EdgeInsets.fromLTRB(
                      baixa ? 24 : 56,
                      baixa ? 16 : 46,
                      baixa ? 24 : 56,
                      baixa ? 16 : 50,
                    ),
              child: emColuna
                  ? Column(
                      children: [
                        capa(baixa ? 120 : 190),
                        const SizedBox(height: 22),
                        texto(true),
                      ],
                    )
                  : Row(
                      children: [
                        Transform.rotate(
                          angle: -.042,
                          child: capa(
                            baixa ? 112 : (limites.maxWidth < 800 ? 190 : 248),
                          ),
                        ),
                        SizedBox(width: baixa ? 28 : 56),
                        Expanded(child: texto(false)),
                        if (comecada && limites.maxWidth >= 920) ...[
                          const SizedBox(width: 32),
                          QuadroDaPagina(
                            key: ValueKey('${obra.path}|${marca.pagina}'),
                            carregar: () => acervo.pagina(obra, marca.pagina),
                            pagina: marca.pagina,
                            aoTocar: () => _ler(obra.path),
                            torto: true,
                            redondo: false,
                          ),
                        ],
                      ],
                    ),
            );
            return CustomPaint(
              painter: Reticula(deCima: emColuna),
              child: conteudo,
            );
          },
        ),
      ),
    );
  }

  /// Uma capa do carrossel; [d] é a distância (com fração) até o centro.
  Widget _cartaDoCarrossel(
    double d,
    double largura,
    double w,
    double alto,
    Key chave,
    VoidCallback aoTocar,
    Widget capa,
  ) {
    final perto = d.clamp(-1.0, 1.0);
    final escala = 1 - .18 * perto.abs();
    final desvio = d.abs() <= 1
        ? d * w * .72
        : d.sign * (w * .72 + (d.abs() - 1) * w * .34);
    return Positioned(
      key: chave,
      top: 10,
      left: largura / 2 - w / 2 + desvio,
      width: w,
      height: alto,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 1 / 1200)
          ..rotateY(perto * .8)
          ..scaleByDouble(escala, escala, 1, 1),
        child: GestureDetector(onTap: aoTocar, child: capa),
      ),
    );
  }

  /// "Girando": a do centro de frente, as outras de lado.
  Widget _carrossel(BuildContext context, List<Obra> obras, bool largo) {
    // Só o carrossel se redesenha a cada passo, não a tela toda.
    return StatefulBuilder(
      builder: (context, refazer) {
        final meio = _noCarrossel.clamp(0, obras.length - 1);
        final obra = obras[meio];
        final marca = acervo.progresso(obra.path);
        final andando = acervo.emAndamento(obra);
        // Capas grandes: acompanham a altura da janela.
        final altura = MediaQuery.sizeOf(context).height;
        final alto = _baixa
            ? 200.0
            : (largo
                  ? (altura * .6).clamp(380.0, 640.0)
                  : (altura * .46).clamp(300.0, 440.0));
        final w = alto / 1.5;
        void ir(int i) =>
            refazer(() => _noCarrossel = i.clamp(0, obras.length - 1));
        return Column(
          children: [
            const SizedBox(height: 24),
            // A roda do mouse gira o carrossel em vez de rolar a tela.
            Listener(
              onPointerSignal: (e) {
                if (e is! PointerScrollEvent) return;
                final d = e.scrollDelta.dy != 0
                    ? e.scrollDelta.dy
                    : e.scrollDelta.dx;
                if (d == 0 || (d > 0 ? meio >= obras.length - 1 : meio <= 0)) {
                  return;
                }
                GestureBinding.instance.pointerSignalResolver.register(e, (_) {
                  // Um dente da roda é um passo; o touchpad soma até completar.
                  if (_roda.sign != d.sign) _roda = 0;
                  _roda += d;
                  final passos = (_roda / 40).truncate().clamp(-1, 1);
                  if (passos == 0) return;
                  _roda = 0;
                  ir(meio + passos);
                });
              },
              child: GestureDetector(
                onHorizontalDragEnd: (d) {
                  final v = d.primaryVelocity ?? 0;
                  if (v.abs() > 100) {
                    final passos = (v.abs() / 900).ceil().clamp(1, 4);
                    ir(meio + (v < 0 ? passos : -passos));
                  }
                },
                child: SizedBox(
                  height: alto + 30,
                  child: LayoutBuilder(
                    builder: (context, limites) {
                      // As capas são montadas uma vez; só a posição muda por quadro.
                      final capas = <int, Widget>{};
                      Widget capa(int i) => capas[i] ??= RepaintBoundary(
                        child: Capa(acervo, obras[i]),
                      );
                      return TweenAnimationBuilder<double>(
                        tween: Tween(end: meio.toDouble()),
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        builder: (context, centro, _) {
                          final ordem =
                              [
                                for (var i = 0; i < obras.length; i++)
                                  if ((i - centro).abs() <= 4.5) i,
                              ]..sort(
                                (a, b) => (b - centro).abs().compareTo(
                                  (a - centro).abs(),
                                ),
                              );
                          return Stack(
                            children: [
                              for (final i in ordem)
                                _cartaDoCarrossel(
                                  i - centro,
                                  limites.maxWidth,
                                  w,
                                  alto,
                                  ValueKey(obras[i].path),
                                  () =>
                                      i == meio ? _abrirFicha(obras[i]) : ir(i),
                                  capa(i),
                                ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _botaoDeTopo(
                  tr('Anterior'),
                  const Icone(Desenho.voltar, tamanho: 24),
                  () => ir(meio - 1),
                ),
                const SizedBox(width: 16),
                Flexible(
                  child: Text(
                    obra.nome.titulo,
                    textAlign: TextAlign.center,
                    style: letra(largo ? 32 : 24, 800),
                  ),
                ),
                const SizedBox(width: 16),
                _botaoDeTopo(
                  tr('Próxima'),
                  const RotatedBox(
                    quarterTurns: 2,
                    child: Icone(Desenho.voltar, tamanho: 24),
                  ),
                  () => ir(meio + 1),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              andando
                  ? tr('Página {0} de {1}', [marca!.pagina + 1, marca.total])
                  : tr('A seguir'),
              style: letra(
                14,
                500,
              ).copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => _ler(obra.path),
              child: Text(
                andando ? tr('Continuar lendo') : tr('Começar a ler'),
              ),
            ),
          ],
        );
      },
    );
  }

  /// "Lista": linhas com capa pequena e barra.
  Widget _lista(
    BuildContext context,
    List<Obra> obras,
    double margem,
    bool largo,
  ) {
    final cores = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(margem, largo ? 32 : 4, margem, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (largo) ...[
            Text(tr('Lendo agora'), style: letra(34, 850, espaco: -.025)),
            const SizedBox(height: 16),
          ],
          for (final obra in obras)
            () {
              final marca = acervo.progresso(obra.path);
              final andando = acervo.emAndamento(obra);
              return InkWell(
                onTap: () => _ler(obra.path),
                onLongPress: () => unawaited(
                  _menu(context, obra.nome.titulo, _acoesDaEdicao(obra), null),
                ),
                onSecondaryTapUp: (t) => unawaited(
                  _menu(
                    context,
                    obra.nome.titulo,
                    _acoesDaEdicao(obra),
                    t.globalPosition,
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: cores.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 52,
                        height: 78,
                        child: Capa(acervo, obra),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(obra.nome.titulo, style: letra(16, 750)),
                            const SizedBox(height: 4),
                            Text(
                              andando
                                  ? tr('Página {0} de {1}', [
                                      marca!.pagina + 1,
                                      marca.total,
                                    ])
                                  : tr('A seguir'),
                              style: letra(
                                13,
                                500,
                              ).copyWith(color: cores.onSurfaceVariant),
                            ),
                            if (andando) ...[
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: (marca!.pagina + 1) / marca.total,
                                minHeight: 4,
                                backgroundColor: cores.outlineVariant,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }(),
        ],
      ),
    );
  }

  Widget _titulo(String texto) =>
      Text(texto, style: letra(20, 750, espaco: -.012));

  /// Largura de capa escolhida na Aparência; menor no telefone.
  double _larguraDaCapa(BuildContext context) {
    final escala = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.35);
    final fino = MediaQuery.sizeOf(context).width < 600 || _baixa;
    return _ap.valor('capa') * (fino ? .72 : 1) * escala;
  }

  double _alturaDoNome(BuildContext context) =>
      _ap.ligado('nomes') ? MediaQuery.textScalerOf(context).scale(72) : 12;

  Widget _fileira(
    BuildContext context,
    String titulo,
    List<Obra> obras,
    double margem,
  ) {
    final largura = _larguraDaCapa(context) - 14;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(margem, 30, margem, 4),
          child: _titulo(titulo),
        ),
        SizedBox(
          height: largura * 1.5 + 30 + _alturaDoNome(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.fromLTRB(margem, 12, margem, 16),
            itemCount: obras.length,
            separatorBuilder: (_, _) => SizedBox(width: _ap.valor('vao')),
            itemBuilder: (context, i) => SizedBox(
              key: ValueKey(obras[i].path),
              width: largura,
              child: _edicao(context, obras[i]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _grade(
    bool largo,
    double margem,
    int quantas,
    IndexedWidgetBuilder item,
  ) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(margem, 24, margem, 40),
      sliver: SliverLayoutBuilder(
        builder: (context, limites) {
          final largura = limites.crossAxisExtent;
          final fino = largura < 500;
          final vao = fino
              ? math.min(_ap.valor('vao'), 22.0)
              : _ap.valor('vao');
          // Quantas cabem sem passar do tamanho escolhido.
          var colunas = ((largura + vao) / (_larguraDaCapa(context) + vao))
              .floor();
          colunas = math.max(2, colunas);
          final coluna = (largura - vao * (colunas - 1)) / colunas;
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: colunas,
              crossAxisSpacing: vao,
              mainAxisSpacing: vao + 6,
              mainAxisExtent: coluna * 1.5 + _alturaDoNome(context),
            ),
            itemCount: quantas,
            itemBuilder: item,
          );
        },
      ),
    );
  }

  Widget _pilha(BuildContext context, String serie, List<Obra> edicoes) {
    final lidas = edicoes.where(_lida).length;
    return _Peca(
      key: ValueKey('serie $serie'),
      capa: Capa(
        acervo,
        edicoes.first,
        pilha: true,
        lida: lidas == edicoes.length,
      ),
      nome: serie,
      comNome: _ap.ligado('nomes'),
      legenda: lidas == 0
          ? _InicioState._contar(edicoes.length, tr('edição'), tr('edições'))
          : tr('{0} de {1} lidas', [lidas, edicoes.length]),
      aoTocar: () => _ir(Secao.biblioteca, serie: serie),
      aoMenu: (onde) =>
          _menu(context, serie, _acoesDaSerie(serie, edicoes), onde),
    );
  }

  Widget _edicao(BuildContext context, Obra obra, {bool soNumero = false}) {
    final marca = acervo.progresso(obra.path);
    final andando = acervo.emAndamento(obra);
    final lida = marca?.lida ?? false;
    return _Peca(
      key: ValueKey(obra.path),
      capa: Capa(acervo, obra, lida: lida && !andando),
      nome: soNumero && obra.nome.numero != null
          ? tr('Número {0}', [obra.nome.numero])
          : obra.nome.titulo,
      comNome: _ap.ligado('nomes'),
      legenda: andando
          ? tr('Página {0} de {1}', [marca!.pagina + 1, marca.total])
          : (lida ? tr('Lida') : null),
      avanco: andando ? (marca!.pagina + 1) / marca.total : null,
      aoTocar: () => _abrirFicha(obra),
      aoMenu: (onde) =>
          _menu(context, obra.nome.titulo, _acoesDaEdicao(obra), onde),
    );
  }

  // Biblioteca.

  Widget _biblioteca(BuildContext context, bool largo) {
    final margem = _margem(largo);
    final series = _series;
    // A busca olha a biblioteca inteira, mesmo dentro de uma série.
    final edicoesDaSerie = _busca.text.trim().isEmpty ? series[_serie] : null;
    if (edicoesDaSerie != null) {
      return _telaDaSerie(context, _serie!, edicoesDaSerie, largo);
    }
    final Achados(series: achadas, :soltas, :semFiltro) = achar();
    var lidas = 0;
    for (final o in _obras) {
      if (_lida(o)) lidas++;
    }
    final atual = acervo.atual;
    final nome = atual?.nome ?? tr('Biblioteca');
    String contar(int n, String um, String varios) =>
        _InicioState._contar(n, um, varios);
    final resumo =
        // "Mangá, ..." embaixo do título "Mangá" seria repetir.
        '${atual == null || atual.nome == atual.direcao.nome ? '' : '${atual.direcao.nome}, '}'
        '${contar(series.length, tr('série'), tr('séries'))}, '
        '${contar(_obras.length, tr('edição'), tr('edições'))}, '
        '${contar(lidas, tr('lida'), tr('lidas'))}';
    final chave = _chaveDeVista(
      estante: false,
      aoMudar: (_) => _ir(Secao.estante),
    );
    return CustomScrollView(
      key: PageStorageKey('biblioteca ${_filtro.name} ${_ordem.name}'),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            margem,
            _baixa ? 8 : (largo ? 32 : 18),
            margem,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _cabecalho(
                  context,
                  nome,
                  largo,
                  legenda: resumo,
                  daBiblioteca: true,
                  fim: largo ? chave : null,
                ),
                if (!largo) ...[
                  const SizedBox(height: 12),
                  _campoDeBusca(context),
                ],
                const SizedBox(height: 12),
                _controles(context, naSerie: false),
              ],
            ),
          ),
        ),
        if (achadas.isEmpty && soltas.isEmpty)
          _nada(margem)
        else ...[
          if (achadas.isNotEmpty)
            _grade(largo, margem, achadas.length, (context, i) {
              final e = achadas[i];
              return e.value.length == 1
                  ? _edicao(context, e.value.single)
                  : _pilha(context, e.key, e.value);
            }),
          // Repetir a mesma grade quando cada série tem uma edição só não.
          if (soltas.isNotEmpty &&
              (!semFiltro || _obras.length != series.length)) ...[
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margem, 4, margem, 0),
              sliver: SliverToBoxAdapter(
                child: _titulo(
                  semFiltro ? tr('Todas as edições') : tr('Edições'),
                ),
              ),
            ),
            _grade(
              largo,
              margem,
              soltas.length,
              (context, i) => _edicao(context, soltas[i]),
            ),
          ],
        ],
      ],
    );
  }

  Widget _nada(double margem) {
    final termo = _busca.text.trim();
    final onde = _filtro == Filtro.todas ? '' : tr(' em {0}', [_filtro.nome]);
    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(margem, 40, margem, 40),
        child: _Recado(
          titulo: termo.isEmpty
              ? tr('Nada{0} por enquanto.', [onde])
              : tr('Nada com "{0}"{1}.', [termo, onde]),
          texto: termo.isEmpty
              ? tr('Troque o filtro para ver o resto.')
              : tr('Tente o nome da série ou o número.'),
          acoes: [
            if (termo.isNotEmpty)
              FilledButton(
                onPressed: () => _refazer(_busca.clear),
                child: Text(tr('Limpar busca')),
              ),
            if (_filtro != Filtro.todas)
              TextButton(
                onPressed: () => _refazer(() => _filtro = Filtro.todas),
                child: Text(tr('Ver todas')),
              ),
          ],
        ),
      ),
    );
  }

  /// Há bibliotecas, mas nada na escolhida.
  Widget _semNada(BuildContext context, bool largo) {
    final b = acervo.atual;
    final margem = _margem(largo);
    final semPasta = (b?.pastas ?? acervo.pastas).isEmpty;
    final titulo = acervo.varrendo
        ? tr('Procurando quadrinhos')
        : semPasta
        ? tr('Falta escolher uma pasta')
        : tr('Nenhum quadrinho nessas pastas');
    final texto = acervo.varrendo
        ? tr('{0} até agora.', [acervo.achados])
        : semPasta
        ? tr('Escolha onde estão os quadrinhos. Nada é copiado nem alterado.')
        : tr('Formatos aceitos: CBZ, CBR, CB7, CBT, PDF, EPUB e imagens.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(margem, 20, margem, 0),
          child: _cabecalho(
            context,
            b?.nome ?? tr('Biblioteca'),
            largo,
            daBiblioteca: true,
          ),
        ),
        for (final pasta in acervo.sumidasDe(b?.id)) _sumida(context, pasta),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: _Recado(
                centro: true,
                grande: !_baixa,
                titulo: titulo,
                texto: texto,
                acoes: [
                  FilledButton(
                    onPressed: _adicionarPasta,
                    child: Text(tr('Adicionar pasta')),
                  ),
                  if (b != null)
                    TextButton(
                      onPressed: () => unawaited(_editarBiblioteca(b)),
                      child: Text(tr('Editar biblioteca')),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Série.

  List<NaPrateleira> _naPrateleira(String serie, List<Obra> edicoes) {
    NaPrateleira item(Obra o) => NaPrateleira(
      serie: serie,
      numero: o.nome.numero?.toInt(),
      obra: o,
      lida: _lida(o) && !acervo.emAndamento(o),
      andando: acervo.emAndamento(o),
    );
    final saida = <NaPrateleira>[];
    int? antes;
    final porNumero = [...edicoes]
      ..sort((a, b) => (a.nome.numero ?? 0).compareTo(b.nome.numero ?? 0));
    for (final o in porNumero) {
      final n = o.nome.numero;
      // Só buracos pequenos: um salto enorme é outra numeração, não falta.
      if (n != null && antes != null && n.toInt() - antes <= 13) {
        for (var i = antes + 1; i < n.toInt(); i++) {
          saida.add(NaPrateleira(serie: serie, numero: i));
        }
      }
      saida.add(item(o));
      if (n != null) antes = n.toInt();
    }
    return saida;
  }

  Widget _prateleira(String serie, List<Obra> edicoes) => Prateleira(
    key: ValueKey('prateleira $serie'),
    acervo: acervo,
    itens: _naPrateleira(serie, edicoes),
    puxada: _puxada,
    aoPuxar: (o) => _refazer(() => _puxada = o.path),
    aoLer: (o, _) => unawaited(_ler(o.path)),
    material: _ap.texto('prat'),
  );

  String _andamentoDaSerie(List<Obra> edicoes, List<NaPrateleira> itens) {
    final lidas = edicoes.where(_lida).length;
    final faltam = itens.where((i) => i.obra == null).length;
    final base = tr('{0} de {1}', [
      lidas,
      _InicioState._contar(edicoes.length, tr('lida'), tr('lidas')),
    ]);
    return faltam == 0
        ? base
        : '$base, ${faltam == 1 ? tr('falta 1') : tr('faltam {0}', [faltam])} ${tr('no acervo')}';
  }

  Widget _telaDaSerie(
    BuildContext context,
    String nome,
    List<Obra> edicoes,
    bool largo,
  ) {
    final cores = Theme.of(context).colorScheme;
    final margem = _margem(largo);
    final estante = _ap.texto('serie') == 'prateleira';
    final itens = _naPrateleira(nome, edicoes);
    final visiveis = _ordenar([
      for (final o in edicoes)
        if (_passa([o])) o,
    ], (o) => [o]);
    final umNomeSo = edicoes.every(
      (o) => o.nome.serie == edicoes.first.nome.serie,
    );
    final alvo = _continuar(edicoes);
    final lidas = edicoes.where(_lida).length;
    final verbo = acervo.emAndamento(alvo)
        ? tr('Continuar')
        : lidas == edicoes.length
        ? tr('Ler de novo')
        : tr('Ler');
    final numero = alvo.nome.numero;
    final chave = _chaveDeVista(
      estante: estante,
      aoMudar: (v) => _ap.mudar('serie', v ? 'prateleira' : 'grade'),
    );
    final continuar = FilledButton(
      onPressed: () => _ler(alvo.path),
      child: Text(
        numero == null ? verbo : tr('{0} o número {1}', [verbo, numero]),
      ),
    );
    final opcoes = Builder(
      builder: (botao) => _botaoDeTopo(
        tr('Mais opções da série'),
        const IconeNovo(Glifo.mais, tamanho: 24),
        () {
          final caixa = botao.findRenderObject()! as RenderBox;
          unawaited(
            _menu(
              context,
              nome,
              _acoesDaSerie(nome, edicoes).sublist(1),
              largo ? caixa.localToGlobal(Offset(0, caixa.size.height)) : null,
            ),
          );
        },
      ),
    );
    // Faltantes também na grade de capas, na ordem dos números.
    final comVagas =
        !estante && _filtro == Filtro.todas && _ordem == Ordem.nome;
    final naGrade = comVagas
        ? itens
        : [for (final o in visiveis) NaPrateleira(serie: nome, obra: o)];
    return CustomScrollView(
      key: PageStorageKey('serie $nome ${_filtro.name} ${_ordem.name}'),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            margem,
            _baixa ? 8 : (largo ? 28 : 14),
            margem,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _botaoDeTopo(
                      tr('Voltar à biblioteca'),
                      const Icone(Desenho.voltar, tamanho: 24),
                      () => _ir(Secao.biblioteca),
                    ),
                    const Spacer(),
                    chave,
                    const SizedBox(width: 8),
                    opcoes,
                  ],
                ),
                const SizedBox(height: 18),
                _NomeNoMeio(
                  nome,
                  linhas: 3,
                  style: letra(
                    largo ? 34 : 28,
                    850,
                    altura: 1.08,
                    espaco: -.025,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _andamentoDaSerie(edicoes, itens),
                  style: letra(14, 500).copyWith(color: cores.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                if (estante) ...[
                  Text(
                    tr(
                      'Toque numa lombada para puxar, toque de novo para ler.',
                    ),
                    style: letra(
                      13,
                      500,
                    ).copyWith(color: cores.onSurfaceVariant),
                  ),
                ] else
                  _controles(context, naSerie: true),
                if (!largo) ...[const SizedBox(height: 14), continuar],
              ],
            ),
          ),
        ),
        if (estante)
          SliverPadding(
            padding: const EdgeInsets.only(top: 16),
            sliver: SliverToBoxAdapter(child: _prateleira(nome, edicoes)),
          )
        else if (naGrade.isEmpty)
          _nada(margem)
        else
          _grade(largo, margem, naGrade.length, (context, i) {
            final item = naGrade[i];
            return item.obra == null
                ? _Falta(item.numero!, comNome: _ap.ligado('nomes'))
                : _edicao(context, item.obra!, soNumero: umNomeSo);
          }),
        if (largo)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, estante ? 28 : 0, margem, 40),
            sliver: SliverToBoxAdapter(
              child: Align(alignment: Alignment.centerLeft, child: continuar),
            ),
          ),
      ],
    );
  }

  // Estante.

  Widget _estante(BuildContext context, bool largo) {
    final cores = Theme.of(context).colorScheme;
    final margem = _margem(largo);
    final series = _series.entries.toList();
    final chave = _chaveDeVista(
      estante: true,
      aoMudar: (_) => _ir(Secao.biblioteca),
    );
    return CustomScrollView(
      key: const PageStorageKey('estante'),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            margem,
            _baixa ? 8 : (largo ? 32 : 18),
            margem,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: _cabecalho(
              context,
              tr('Estante'),
              largo,
              legenda: tr(
                'Cada lombada é uma edição. Toque numa para puxar, toque de novo para ler.',
              ),
              fim: largo ? chave : null,
            ),
          ),
        ),
        SliverList.builder(
          itemCount: series.length,
          itemBuilder: (context, i) {
            final e = series[i];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(margem, 30, margem, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          e.key,
                          style: letra(20, 750, espaco: -.012),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _ir(Secao.biblioteca, serie: e.key),
                        style: TextButton.styleFrom(
                          foregroundColor: cores.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: Text(tr('Ver a série')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                _prateleira(e.key, e.value),
              ],
            );
          },
        ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
      ],
    );
  }

  // Recentes.

  Widget _recentes(BuildContext context, bool largo) {
    final margem = _margem(largo);
    final abertas = _obras.where((o) => _lidaEm(o) > 0).toList()
      ..sort((a, b) => _lidaEm(b) - _lidaEm(a));
    final novas = [..._obras]
      ..sort((a, b) => b.modificado.compareTo(a.modificado));
    if (novas.length > 60) novas.length = 60;
    return CustomScrollView(
      key: const PageStorageKey('recentes'),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            margem,
            _baixa ? 8 : (largo ? 32 : 18),
            margem,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: _cabecalho(
              context,
              tr('Recentes'),
              largo,
              legenda: tr('Últimos arquivos que entraram nas suas pastas.'),
            ),
          ),
        ),
        if (abertas.isNotEmpty)
          SliverToBoxAdapter(
            child: _fileira(
              context,
              tr('Lidas por último'),
              abertas.take(20).toList(),
              margem,
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(margem, 28, margem, 0),
          sliver: SliverToBoxAdapter(
            child: _titulo(tr('Adicionadas por último')),
          ),
        ),
        _grade(
          largo,
          margem,
          novas.length,
          (context, i) => _edicao(context, novas[i]),
        ),
      ],
    );
  }

  // Ficha.

  Widget _painelDaFicha(
    BuildContext context,
    Obra obra, {
    required bool folha,
  }) {
    final cores = Theme.of(context).colorScheme;
    final marca = acervo.progresso(obra.path);
    final andando = acervo.emAndamento(obra);
    final lida = _lida(obra);
    final nomeDoArquivo = p.basename(obra.path);
    final serie = _nomeDaSerie(obra);
    Widget dado(String rotulo, String valor) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              rotulo,
              style: letra(13, 500).copyWith(color: cores.onSurfaceVariant),
            ),
          ),
          Expanded(child: Text(valor, style: letra(13, 600))),
        ],
      ),
    );
    return Material(
      color: cores.surfaceContainer,
      elevation: folha ? 12 : 0,
      shape: folha
          ? const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            )
          : Border(left: BorderSide(color: cores.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: FutureBuilder(
        key: ValueKey(obra.path),
        future: acervo.capa(obra),
        builder: (context, pronta) => ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              color: pronta.data?.cor ?? Acervo.corSemCapa,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: tr('Fechar ficha'),
                      onPressed: () => _refazer(() => _ficha = null),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0x40000000),
                      ),
                      icon: const Icone(
                        Desenho.fechar,
                        cor: _branco,
                        tamanho: 24,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 172,
                    height: 258,
                    child: Capa(acervo, obra, lida: lida && !andando),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(obra.nome.titulo, style: letra(24, 850)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    andando
                        ? tr('Página {0} de {1}', [
                            marca!.pagina + 1,
                            marca.total,
                          ])
                        : lida
                        ? tr('Lida')
                        : tr('Ainda não começou'),
                    style: letra(
                      14,
                      500,
                    ).copyWith(color: cores.onSurfaceVariant),
                  ),
                  if (andando) ...[
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: (marca!.pagina + 1) / marca.total,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                      backgroundColor: cores.outlineVariant,
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () => _ler(obra.path),
                    child: Text(andando ? tr('Continuar lendo') : tr('Ler')),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => _marcar([obra], !lida),
                    child: Text(
                      lida
                          ? tr('Marcar como não lida')
                          : tr('Marcar como lida'),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _ir(Secao.biblioteca, serie: serie),
                    child: Text(tr('Ver a série')),
                  ),
                  const SizedBox(height: 16),
                  Divider(color: cores.outlineVariant),
                  const SizedBox(height: 12),
                  dado(tr('Série'), serie),
                  if (marca != null) dado(tr('Páginas'), '${marca.total}'),
                  dado(tr('Arquivo'), nomeDoArquivo),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Recado de tela sem resultado: título, frase e saídas.
class _Recado extends StatelessWidget {
  const _Recado({
    required this.titulo,
    required this.texto,
    required this.acoes,
    this.centro = false,
    this.grande = false,
  });

  final String titulo;
  final String texto;
  final List<Widget> acoes;
  final bool centro;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: centro
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (grande) ...[
          Image.asset(
            'assets/icone/marca-grande.png',
            width: 160,
            height: 160,
            excludeFromSemantics: true,
            filterQuality: FilterQuality.medium,
          ),
          const SizedBox(height: 20),
        ],
        Text(
          titulo,
          textAlign: centro ? TextAlign.center : TextAlign.start,
          style: letra(24, 800, espaco: -.02),
        ),
        const SizedBox(height: 8),
        Text(
          texto,
          textAlign: centro ? TextAlign.center : TextAlign.start,
          style: letra(15, 450).copyWith(color: cores.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: centro ? WrapAlignment.center : WrapAlignment.start,
          children: acoes,
        ),
      ],
    );
  }
}

/// A vaga de uma edição que não está no acervo.
class _Falta extends StatelessWidget {
  const _Falta(this.numero, {required this.comNome});

  final int numero;
  final bool comNome;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Semantics(
      label: tr('Falta o número {0}', [numero]),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AspectRatio(
                aspectRatio: 2 / 3,
                child: CustomPaint(
                  painter: _Tracejado(cores.outline),
                  child: Center(
                    child: Text(
                      '$numero',
                      style: numeral(40)
                          .copyWith(color: cores.onSurfaceVariant),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (comNome) ...[
            const SizedBox(height: 10),
            Text(tr('Número {0}', [numero]), style: letra(14, 700)),
            Text(
              tr('Falta no acervo'),
              style: letra(12, 500).copyWith(color: cores.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

class _Tracejado extends CustomPainter {
  _Tracejado(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final traco = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final forma = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(4),
        ),
      );
    for (final trecho in forma.computeMetrics()) {
      for (var d = 0.0; d < trecho.length; d += 11) {
        canvas.drawPath(trecho.extractPath(d, d + 6), traco);
      }
    }
  }

  @override
  bool shouldRepaint(_Tracejado a) => a.cor != cor;
}

/// Capa com nome embaixo; sobe e inclina sob o mouse.
class _Peca extends StatefulWidget {
  const _Peca({
    super.key,
    required this.capa,
    required this.nome,
    required this.aoTocar,
    required this.aoMenu,
    this.comNome = true,
    this.legenda,
    this.avanco,
  });

  final Widget capa;
  final String nome;
  final bool comNome;
  final String? legenda;
  final double? avanco;
  final VoidCallback aoTocar;

  /// Com posição: botão direito. Sem posição: toque longo.
  final void Function(Offset? onde) aoMenu;

  @override
  State<_Peca> createState() => _PecaState();
}

class _PecaState extends State<_Peca> {
  bool _sobre = false;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final parado = MediaQuery.disableAnimationsOf(context);
    return InkWell(
      onTap: widget.aoTocar,
      onLongPress: () => widget.aoMenu(null),
      onSecondaryTapUp: (toque) => widget.aoMenu(toque.globalPosition),
      onHover: (v) => setState(() => _sobre = v),
      onFocusChange: (v) => setState(() => _sobre = v),
      borderRadius: BorderRadius.circular(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: AnimatedSlide(
              offset: Offset(0, _sobre ? -.025 : 0),
              duration: Duration(milliseconds: parado ? 0 : 320),
              curve: const Cubic(.16, 1, .3, 1),
              child: AnimatedRotation(
                turns: _sobre && !parado ? -1.2 / 360 : 0,
                alignment: Alignment.bottomCenter,
                duration: Duration(milliseconds: parado ? 0 : 320),
                curve: const Cubic(.16, 1, .3, 1),
                child: SizedBox.expand(
                  child: widget.comNome
                      ? widget.capa
                      : Semantics(label: widget.nome, child: widget.capa),
                ),
              ),
            ),
          ),
          if (widget.comNome) ...[
            const SizedBox(height: 12),
            _NomeNoMeio(widget.nome, style: letra(14, 750, altura: 1.25)),
            if (widget.legenda != null)
              Text(
                widget.legenda!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: letra(12, 500).copyWith(color: cores.onSurfaceVariant),
              ),
          ],
          if (widget.avanco != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: LinearProgressIndicator(
                value: widget.avanco,
                minHeight: 4,
                borderRadius: BorderRadius.circular(2),
                backgroundColor: cores.outlineVariant,
              ),
            ),
        ],
      ),
    );
  }
}
