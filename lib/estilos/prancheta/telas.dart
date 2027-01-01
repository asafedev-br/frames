part of 'prancheta.dart';

class _Folha extends StatelessWidget {
  const _Folha({required this.chave, required this.slivers});

  final String chave;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    key: PageStorageKey('prancheta $chave'),
    slivers: [
      ...slivers,
      const SliverPadding(padding: EdgeInsets.only(bottom: 56)),
    ],
  );
}

Widget _cabecalho(
  BuildContext context,
  Controle c,
  String nome, {
  String? detalhe,
}) {
  final cores = Theme.of(context).colorScheme;
  final tela = MediaQuery.sizeOf(context);
  final largo = telaLarga(tela);
  // Na régua de pé, pastas e perfil já estão nela.
  final soltos = !largo;
  return SliverToBoxAdapter(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        _margem(context),
        largo ? 34 : 14,
        soltos ? 8 : _margem(context),
        10,
      ),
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
                      largo ? 44 : 30,
                      800,
                      altura: 1.1,
                    ).copyWith(color: cores.onSurface),
                  ),
                ),
                if (detalhe != null)
                  Text(
                    detalhe,
                    style: letra(
                      14.5,
                      500,
                      altura: 1.5,
                    ).copyWith(color: cores.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          if (soltos) ..._pastasEPerfil(context, c),
        ],
      ),
    ),
  );
}

Widget _secao(BuildContext context, String nome, {VoidCallback? aoTocar}) =>
    SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(_margem(context), 36, 8, 12),
        child: Row(
          children: [
            Flexible(child: _titulo(context, nome)),
            if (aoTocar != null)
              Padding(
                padding: const EdgeInsets.only(left: 10),
                child: TextButton(
                  onPressed: aoTocar,
                  child: Text(tr('Ver tudo')),
                ),
              ),
          ],
        ),
      ),
    );

Widget _bibliotecas(BuildContext context, Controle c) {
  if (c.acervo.bibliotecas.length < 2) return const SizedBox.shrink();
  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.symmetric(horizontal: _margem(context) - 12),
    child: Row(
      children: [
        for (final b in [null, ...c.acervo.bibliotecas])
          _Opcao(
            b?.nome ?? Textos.tudo,
            glifo: b?.direcao.glifo ?? Glifo.tudo,
            escolhida: c.acervo.atual?.id == b?.id,
            aoTocar: () => c.trocar(b?.id),
          ),
      ],
    ),
  );
}

Widget _ordem(Controle c, {required bool naSerie}) => Builder(
  builder: (botao) => TextButton.icon(
    onPressed: () => unawaited(
      menuNoPonto(botao, c.acoesDeOrdem(naSerie: naSerie), pontoDe(botao)),
    ),
    icon: const IconeNovo(Glifo.ordenar, tamanho: 20),
    label: Text(naSerie ? c.ordem.naSerie : c.ordem.naBiblioteca),
  ),
);

class _InicioPrancheta extends StatelessWidget {
  const _InicioPrancheta(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final destaque = c.destaque;
    final seguir = c.aSeguir().take(14).toList();
    final lendo = c.acervo
        .lendoDe(c.acervo.atual?.id)
        .where((o) => o.path != destaque.path)
        .toList();
    final series = c.series.entries.take(24).toList();
    final largo = telaLarga(MediaQuery.sizeOf(context));
    return _Folha(
      chave: 'inicio',
      slivers: [
        if (!largo) _cabecalho(context, c, Textos.inicio),
        SliverToBoxAdapter(child: Avisos(c, margem: _margem(context))),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: largo ? 22 : 0),
            child: _bibliotecas(context, c),
          ),
        ),
        SliverToBoxAdapter(child: _NaMesa(c, destaque)),
        if (lendo.isNotEmpty) ...[
          _secao(context, Textos.emAndamento),
          SliverToBoxAdapter(child: _Presas(c, lendo)),
        ],
        if (seguir.isNotEmpty) ...[
          _secao(context, Textos.aSeguir),
          SliverToBoxAdapter(child: _Presas(c, seguir)),
        ],
        _secao(
          context,
          Textos.suasSeries,
          aoTocar: () => c.ir(Secao.biblioteca),
        ),
        _gradeDeSeries(context, c, series),
      ],
    );
  }
}

/// A página em que se trabalha: a capa presa, a cota de quanto foi lido e o
/// nome escrito ao lado.
class _NaMesa extends StatelessWidget {
  const _NaMesa(this.c, this.obra);

  final Controle c;
  final Obra obra;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final w = largo ? 290.0 : 148.0;
    final h = w * 1.5;
    final lido = fracaoLida(c, obra);
    final avanco = avancoDaObra(c, obra);
    final m = _margem(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(m, largo ? 30 : 20, m, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tocavel(
            rotulo: tr('Ler {0}', [obra.nome.titulo]),
            aoTocar: () => unawaited(c.ler(obra.path)),
            aoMenu: (onde) => abrirMenu(
              context,
              c,
              obra.nome.titulo,
              c.acoesDaEdicao(obra),
              onde,
            ),
            builder: (context, aceso) => SizedBox(
              width: w,
              height: h,
              child: CustomPaint(
                painter: _Corte(cores.outline, folga: 7, braco: 14),
                child: _Presa(
                  fita: largo ? 92 : 56,
                  giro: -.03,
                  child: _Arte(c, obra, pintada: lido, acesa: aceso),
                ),
              ),
            ),
          ),
          SizedBox(
            width: largo ? 56 : 24,
            height: h,
            child: avanco == null
                ? null
                : CustomPaint(painter: _Cota(_vermelho(context), avanco)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: largo ? 12 : 0),
                Text(
                  obra.nome.serie,
                  maxLines: largo ? 3 : 4,
                  overflow: TextOverflow.ellipsis,
                  style: letra(
                    largo ? 60 : 25,
                    800,
                    altura: 1.02,
                  ).copyWith(color: cores.onSurface),
                ),
                if (obra.nome.numero != null)
                  Text(
                    tr('Edição {0}', [obra.nome.numero]),
                    style: letra(
                      largo ? 26 : 18,
                      700,
                      altura: 1.5,
                    ).copyWith(color: cores.primary),
                  ),
                SizedBox(height: largo ? 10 : 4),
                Text(
                  situacaoDaObra(c, obra) ?? tr('Ainda não começou'),
                  style: letra(largo ? 17 : 14.5, 550).copyWith(
                    color: avanco == null
                        ? cores.onSurfaceVariant
                        : _vermelho(context),
                  ),
                ),
                SizedBox(height: largo ? 28 : 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _BotaoPrancheta(
                      avanco != null ? Textos.continuar : tr('Ler'),
                      forte: true,
                      glifo: Glifo.ler,
                      aoTocar: () => unawaited(c.ler(obra.path)),
                    ),
                    if (largo)
                      _BotaoPrancheta(
                        tr('Ver a série'),
                        aoTocar: () =>
                            c.ir(Secao.biblioteca, serie: c.nomeDaSerie(obra)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A cota de desenho técnico: do topo da capa até onde a leitura chegou.
class _Cota extends CustomPainter {
  _Cota(this.cor, this.quanto);

  final Color cor;
  final double quanto;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = cor
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final x = s.width * .42, fim = math.max(10.0, s.height * quanto);
    canvas
      ..drawLine(Offset(x, 0), Offset(x, fim), p)
      ..drawLine(Offset(3, 0), Offset(x + 6, 0), p)
      ..drawLine(Offset(3, fim), Offset(x + 6, fim), p);
    for (final (y, d) in [(0.0, 1), (fim, -1)]) {
      canvas
        ..drawLine(Offset(x, y), Offset(x - 4, y + 8.0 * d), p)
        ..drawLine(Offset(x, y), Offset(x + 4, y + 8.0 * d), p);
    }
  }

  @override
  bool shouldRepaint(_Cota a) => a.cor != cor || a.quanto != quanto;
}

/// Folhas presas lado a lado, cada uma torta do seu jeito.
class _Presas extends StatelessWidget {
  const _Presas(this.c, this.obras);

  final Controle c;
  final List<Obra> obras;

  static const _tortas = [-.018, .013, -.008, .02, -.014, .007];

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final w = _capa(context, c);
    final texto = MediaQuery.textScalerOf(context).scale(58);
    return Fita(
      altura: 20 + w * 1.5 + 16 + texto,
      passo: w + 26,
      margem: _margem(context) - 13,
      quantas: obras.length,
      ponta: (_) => const SizedBox.shrink(),
      item: (context, i) {
        final o = obras[i];
        return Padding(
          padding: const EdgeInsets.fromLTRB(13, 20, 13, 0),
          child: Tocavel(
            rotulo: o.nome.titulo,
            aoTocar: () => unawaited(_vegetalDaObra(context, c, o)),
            aoMenu: (onde) =>
                abrirMenu(context, c, o.nome.titulo, c.acoesDaEdicao(o), onde),
            builder: (context, aceso) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedRotation(
                  turns: aceso
                      ? 0
                      : _tortas[i % _tortas.length] / (2 * math.pi) * 1.6,
                  alignment: Alignment.topCenter,
                  duration: breve(context, 260),
                  curve: Curves.easeOutCubic,
                  child: SizedBox(
                    width: w,
                    height: w * 1.5,
                    child: _Presa(
                      giro: _tortas[(i + 2) % _tortas.length] * 4,
                      child: _Arte(
                        c,
                        o,
                        pintada: fracaoLida(c, o),
                        acesa: aceso,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: texto,
                  child: _Legenda(
                    nome: o.nome.titulo,
                    detalhe: situacaoDaObra(c, o) ?? tr('Não lida'),
                    corDoDetalhe: c.acervo.emAndamento(o)
                        ? _vermelho(context)
                        : cores.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Nome e situação escritos à mão embaixo da arte.
class _Legenda extends StatelessWidget {
  const _Legenda({required this.nome, this.detalhe, this.corDoDetalhe});

  final String nome;
  final String? detalhe;
  final Color? corDoDetalhe;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Text(
            nome,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Comic',
              fontWeight: FontWeight.w700,
              fontSize: 15,
              height: 1.12,
              color: cores.onSurface,
            ),
          ),
        ),
        if (detalhe != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              detalhe!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: letra(
                13,
                500,
              ).copyWith(color: corDoDetalhe ?? cores.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}

/// Uma miniatura da folha de provas, entre marcas de corte.
class _Prova extends StatelessWidget {
  const _Prova({
    required this.c,
    required this.obra,
    required this.nome,
    required this.aoTocar,
    required this.pintada,
    this.detalhe,
    this.corDoDetalhe,
    this.aoMenu,
  });

  final Controle c;

  /// Nula: ainda não desenhada, falta no acervo.
  final Obra? obra;
  final String nome;
  final String? detalhe;
  final Color? corDoDetalhe;
  final double pintada;
  final VoidCallback? aoTocar;
  final void Function(Offset?)? aoMenu;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final o = obra;
    Widget corpo(bool aceso) => Padding(
      padding: const EdgeInsets.fromLTRB(9, 12, 9, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 2 / 3,
            child: CustomPaint(
              painter: _Corte(aceso ? cores.primary : cores.outline, folga: 4),
              child: o == null
                  ? CustomPaint(
                      painter: _Falta(cores.outline),
                      child: Center(
                        child: FittedBox(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              tr('Falta no acervo'),
                              textAlign: TextAlign.center,
                              style: letra(
                                13,
                                550,
                              ).copyWith(color: cores.onSurfaceVariant),
                            ),
                          ),
                        ),
                      ),
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        _Arte(c, o, pintada: pintada, acesa: aceso),
                        if (c.acervo.favorita(o))
                          Align(
                            alignment: Alignment.topRight,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: cores.surface,
                                  shape: BoxShape.circle,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(3),
                                  child: Icon(
                                    Icons.star_rounded,
                                    size: 18,
                                    color: _vermelho(context),
                                    semanticLabel: tr('Favorita'),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 15),
          Flexible(
            child: _Legenda(
              nome: nome,
              detalhe: detalhe,
              corDoDetalhe: corDoDetalhe,
            ),
          ),
        ],
      ),
    );
    return aoTocar == null
        ? MergeSemantics(child: corpo(false))
        : Tocavel(
            aoTocar: aoTocar,
            aoMenu: aoMenu,
            builder: (context, aceso) => corpo(aceso),
          );
  }
}

class _Falta extends CustomPainter {
  _Falta(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size s) => tracejar(
    canvas,
    Path()..addRect((Offset.zero & s).deflate(1)),
    Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5,
  );

  @override
  bool shouldRepaint(_Falta a) => a.cor != cor;
}

/// A grade de provas.
Widget _provas(
  BuildContext context, {
  required double largura,
  required int quantas,
  required IndexedWidgetBuilder item,
  double? margem,
}) => SliverPadding(
  padding: EdgeInsets.symmetric(horizontal: (margem ?? _margem(context)) - 9),
  sliver: SliverLayoutBuilder(
    builder: (context, limites) {
      final total = limites.crossAxisExtent;
      var n = (total / (largura + 18)).floor();
      if (n < 3 && total >= 300 && margem == null) n = 3;
      if (n < 2) n = 2;
      final w = total / n;
      return SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: n,
          mainAxisExtent:
              12 +
              (w - 18) * 1.5 +
              15 +
              MediaQuery.textScalerOf(context).scale(56) +
              14,
        ),
        itemCount: quantas,
        itemBuilder: item,
      );
    },
  ),
);

Widget _gradeDeSeries(
  BuildContext context,
  Controle c,
  List<MapEntry<String, List<Obra>>> series,
) => _provas(
  context,
  largura: _capa(context, c),
  quantas: series.length,
  item: (context, i) {
    final MapEntry(key: nome, value: edicoes) = series[i];
    return _Prova(
      c: c,
      obra: c.continuar(edicoes),
      nome: nome,
      detalhe: contar(edicoes.length, tr('edição'), tr('edições')),
      // Nas séries a cor serve para reconhecer: sempre pintada.
      pintada: 1,
      aoTocar: () => c.ir(Secao.biblioteca, serie: nome),
      aoMenu: (onde) =>
          abrirMenu(context, c, nome, c.acoesDaSerie(nome, edicoes), onde),
    );
  },
);

Widget _provaDaEdicao(
  BuildContext context,
  Controle c,
  Obra o, {
  bool naSerie = false,
}) => _Prova(
  c: c,
  obra: o,
  nome: rotuloDaObra(o, curto: naSerie),
  detalhe: naSerie
      ? (c.acervo.emAndamento(o) ? situacaoDaObra(c, o) : null)
      : situacaoDaObra(c, o) ?? tr('Não lida'),
  corDoDetalhe: c.acervo.emAndamento(o) ? _vermelho(context) : null,
  pintada: fracaoLida(c, o),
  aoTocar: () =>
      unawaited(naSerie ? c.ler(o.path) : _vegetalDaObra(context, c, o)),
  aoMenu: (onde) =>
      abrirMenu(context, c, o.nome.titulo, c.acoesDaEdicao(o), onde),
);

Widget _nada(BuildContext context, String texto) => SliverToBoxAdapter(
  child: Padding(
    padding: EdgeInsets.fromLTRB(_margem(context), 40, _margem(context), 40),
    child: Text(
      texto,
      style: letra(
        20,
        700,
      ).copyWith(color: Theme.of(context).colorScheme.onSurface),
    ),
  ),
);

class _BibliotecaPrancheta extends StatelessWidget {
  const _BibliotecaPrancheta(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final Achados(:series, :soltas, :semFiltro) = c.achar();
    final repete = semFiltro && c.obras.length == c.series.length;
    final m = _margem(context);
    return _Folha(
      chave: 'biblioteca',
      slivers: [
        _cabecalho(
          context,
          c,
          c.acervo.atual?.nome ?? Textos.biblioteca,
          detalhe: resumoDaBiblioteca(c),
        ),
        SliverToBoxAdapter(child: Avisos(c, margem: m)),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(m, 6, m, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _BuscaPrancheta(c),
            ),
          ),
        ),
        SliverToBoxAdapter(child: _bibliotecas(context, c)),
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.fromLTRB(m - 12, 0, m, 8),
            child: Row(
              children: [
                for (final f in Filtro.values)
                  _Opcao(
                    f.nome,
                    escolhida: c.filtro == f,
                    aoTocar: () => c.filtrar(f),
                  ),
                _ordem(c, naSerie: false),
              ],
            ),
          ),
        ),
        if (series.isEmpty && soltas.isEmpty) _nada(context, nadaAqui(c)),
        if (series.isNotEmpty) _gradeDeSeries(context, c, series),
        if (soltas.isNotEmpty && !repete) ...[
          _secao(context, semFiltro ? Textos.todasAsEdicoes : Textos.edicoes),
          _provas(
            context,
            largura: _capa(context, c),
            quantas: soltas.length,
            item: (context, i) => _provaDaEdicao(context, c, soltas[i]),
          ),
        ],
      ],
    );
  }
}

class _RecentesPrancheta extends StatelessWidget {
  const _RecentesPrancheta(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final (abertas, novas) = recentes(c);
    Widget grade(List<Obra> obras) => _provas(
      context,
      largura: _capa(context, c),
      quantas: obras.length,
      item: (context, i) => _provaDaEdicao(context, c, obras[i]),
    );
    return _Folha(
      chave: 'recentes',
      slivers: [
        _cabecalho(context, c, tr('Recentes')),
        if (abertas.isNotEmpty) ...[
          _secao(context, tr('Lidas por último')),
          grade(abertas.take(18).toList()),
        ],
        _secao(context, tr('Adicionadas por último')),
        grade(novas.take(60).toList()),
      ],
    );
  }
}

/// O quadro de produção: a ler, lendo e lidas.
class _SeriePrancheta extends StatelessWidget {
  const _SeriePrancheta(this.c, this.nome);

  final Controle c;
  final String nome;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final edicoes = c.series[nome];
    if (edicoes == null) return ColoredBox(color: cores.surface);
    final tela = MediaQuery.sizeOf(context);
    final largo = telaLarga(tela);
    final m = _margem(context);
    final alvo = c.continuar(edicoes);
    final etapas = <(String, List<(Obra?, num?)>)>[
      (tr('A ler'), []),
      (tr('Lendo'), []),
      (Filtro.lidas.nome, []),
    ];
    for (final i in itensDaSerie(c, nome, edicoes)) {
      final o = i.obra;
      final onde = o == null
          ? 0
          : c.acervo.emAndamento(o)
          ? 1
          : c.lida(o)
          ? 2
          : 0;
      etapas[onde].$2.add((o, i.numero));
    }
    final topo = Padding(
      padding: EdgeInsets.fromLTRB(m - 12, largo ? 20 : 8, m - 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: tr('Voltar à biblioteca'),
                onPressed: () => c.ir(Secao.biblioteca),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const Spacer(),
              _ordem(c, naSerie: true),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 8, 14),
            child: Wrap(
              spacing: 28,
              runSpacing: 14,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nome,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: letra(
                          largo ? 48 : 30,
                          800,
                          altura: 1.08,
                        ).copyWith(color: cores.onSurface),
                      ),
                      Text(
                        resumoDaSerie(c, edicoes),
                        style: letra(
                          15,
                          500,
                          altura: 1.5,
                        ).copyWith(color: cores.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                _BotaoPrancheta(
                  verboDaSerie(c, edicoes, alvo),
                  forte: true,
                  glifo: Glifo.ler,
                  aoTocar: () => unawaited(c.ler(alvo.path)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    Widget nomeDaEtapa(int i) => Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(child: _titulo(context, etapas[i].$1, tamanho: 22)),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Text(
            '${etapas[i].$2.length}',
            style: numeral(18).copyWith(color: cores.onSurfaceVariant),
          ),
        ),
      ],
    );
    Widget etapa(int i, double margem) {
      final itens = etapas[i].$2;
      return itens.isEmpty
          ? SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(margem, 10, margem, 10),
                child: Text(
                  tr('Nada aqui por enquanto.'),
                  style: letra(15, 500).copyWith(color: cores.onSurfaceVariant),
                ),
              ),
            )
          : _provas(
              context,
              margem: largo ? margem : null,
              largura: largo ? _capa(context, c) * .74 : _capa(context, c),
              quantas: itens.length,
              item: (context, k) {
                final (o, numero) = itens[k];
                return o == null
                    ? _Prova(
                        c: c,
                        obra: null,
                        nome: tr('Edição {0}', [numero]),
                        pintada: 0,
                        aoTocar: null,
                      )
                    : _provaDaEdicao(context, c, o, naSerie: true);
              },
            );
    }

    return _Papel(
      child: SafeArea(
        bottom: false,
        child: largo
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  topo,
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < 3; i++)
                          Expanded(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: cores.surface.withValues(alpha: .7),
                                border: Border(
                                  top: BorderSide(
                                    color: cores.outline,
                                    width: 1.5,
                                  ),
                                  right: i < 2
                                      ? BorderSide(
                                          color: cores.outline,
                                          width: 1.5,
                                        )
                                      : BorderSide.none,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      i == 0 ? m : 26,
                                      16,
                                      16,
                                      6,
                                    ),
                                    child: nomeDaEtapa(i),
                                  ),
                                  Expanded(
                                    child: CustomScrollView(
                                      key: PageStorageKey('prancheta $nome $i'),
                                      primary: false,
                                      slivers: [
                                        etapa(i, i == 0 ? m : 26),
                                        const SliverPadding(
                                          padding: EdgeInsets.only(bottom: 40),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              )
            : CustomScrollView(
                key: PageStorageKey('prancheta serie $nome'),
                slivers: [
                  SliverToBoxAdapter(child: topo),
                  // No telefone, o que está em leitura vem primeiro.
                  for (final i in const [1, 0, 2])
                    if (etapas[i].$2.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(m, 20, m, 8),
                          child: nomeDaEtapa(i),
                        ),
                      ),
                      etapa(i, m),
                    ],
                  const SliverPadding(padding: EdgeInsets.only(bottom: 48)),
                ],
              ),
      ),
    );
  }
}

class _AjustesPrancheta extends StatelessWidget {
  const _AjustesPrancheta(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    const pecas = _PecasPrancheta();
    final cores = Theme.of(context).colorScheme;
    final m = _margem(context);
    final largo = telaLarga(MediaQuery.sizeOf(context));
    return _Folha(
      chave: 'ajustes',
      slivers: [
        if (c.acervo.bibliotecas.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(m - 12, 10, m, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => c.ir(Secao.lendo),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(tr('Voltar')),
                ),
              ),
            ),
          ),
        _cabecalho(context, c, Textos.configuracoes),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: largo ? m : 8),
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                // Uma folha por cima do quadriculado, para ler sem ruído.
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: cores.surface,
                    border: Border.all(color: cores.outlineVariant),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      largo ? 34 : 12,
                      8,
                      largo ? 34 : 12,
                      34,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (nome, filhos) in partesDosAjustes(
                          context,
                          c,
                          pecas,
                        )) ...[
                          const SizedBox(height: 24),
                          pecas.titulo(context, nome),
                          const SizedBox(height: 12),
                          ...filhos,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Três folhas em branco presas na mesa.
class _EmBranco extends StatelessWidget {
  const _EmBranco();

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (giro, n) in const [(-.03, 0), (.015, 1), (.04, 2)])
          Padding(
            padding: const EdgeInsets.only(right: 20, top: 14),
            child: Transform.rotate(
              angle: giro,
              child: SizedBox(
                width: 78,
                height: 117,
                child: _Presa(
                  fita: 38,
                  giro: -giro * 2,
                  child: ColoredBox(
                    color: cores.surface,
                    child: CustomPaint(painter: _Esboco(_lapis(context), n)),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Os quadros de uma página ainda só riscada.
class _Esboco extends CustomPainter {
  _Esboco(this.cor, this.qual);

  final Color cor;
  final int qual;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final quadros = const [
      [
        Rect.fromLTWH(.1, .08, .8, .4),
        Rect.fromLTWH(.1, .54, .36, .38),
        Rect.fromLTWH(.52, .54, .38, .38),
      ],
      [
        Rect.fromLTWH(.1, .08, .36, .26),
        Rect.fromLTWH(.52, .08, .38, .26),
        Rect.fromLTWH(.1, .4, .8, .52),
      ],
      [
        Rect.fromLTWH(.1, .08, .8, .24),
        Rect.fromLTWH(.1, .38, .8, .24),
        Rect.fromLTWH(.1, .68, .8, .24),
      ],
    ][qual];
    for (final q in quadros) {
      canvas.drawRect(
        Rect.fromLTWH(
          q.left * s.width,
          q.top * s.height,
          q.width * s.width,
          q.height * s.height,
        ),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Esboco a) => a.cor != cor;
}

class _SemNadaPrancheta extends StatelessWidget {
  const _SemNadaPrancheta(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) => _Folha(
    chave: 'sem nada',
    slivers: [
      _cabecalho(context, c, c.acervo.atual?.nome ?? Textos.biblioteca),
      SliverToBoxAdapter(child: Avisos(c, margem: _margem(context))),
      SliverToBoxAdapter(child: _bibliotecas(context, c)),
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            _margem(context),
            34,
            _margem(context),
            0,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _EmBranco(),
                  const SizedBox(height: 34),
                  CorpoSemNada(c, const _PecasPrancheta()),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _VazioPrancheta extends StatelessWidget {
  const _VazioPrancheta(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caixa) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        caixa.maxWidth >= 800 ? 96 : 24,
        caixa.maxWidth >= 800 ? 72 : 28,
        24,
        48,
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _EmBranco(),
              const SizedBox(height: 38),
              CorpoDoVazio(
                c,
                const _PecasPrancheta(),
                tamanho: caixa.maxWidth >= 800 ? 50 : 32,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
