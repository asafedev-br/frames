part of 'banca.dart';

double _margem(BuildContext context) =>
    telaLarga(MediaQuery.sizeOf(context)) ? 32 : 16;

double _larguraDaCapa(BuildContext context, Controle c) =>
    c.aparencia.valor('capa') *
    (telaLarga(MediaQuery.sizeOf(context)) ? 1 : .7);

class _TelaBanca extends StatelessWidget {
  const _TelaBanca({required this.chave, required this.slivers});

  final String chave;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    key: PageStorageKey('banca $chave'),
    slivers: [
      ...slivers,
      const SliverPadding(padding: EdgeInsets.only(bottom: 56)),
    ],
  );
}

/// O nome da tela; no telefone, com pastas e perfil ao lado.
class _NomeDaTela extends StatelessWidget {
  const _NomeDaTela(this.c, this.nome, {this.detalhe});

  final Controle c;
  final String nome;
  final String? detalhe;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final m = _margem(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(m, 14, _noTelefone(context) ? 8 : m, 6),
      child: Row(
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
                      telaLarga(MediaQuery.sizeOf(context)) ? 36 : 28,
                      800,
                      altura: 1.1,
                      espaco: -.02,
                    ).copyWith(color: cores.onSurface),
                  ),
                ),
                if (detalhe != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      detalhe!,
                      style: letra(
                        14.5,
                        500,
                      ).copyWith(color: cores.onSurfaceVariant),
                    ),
                  ),
              ],
            ),
          ),
          if (_noTelefone(context)) ...[
            IconButton(
              tooltip: Textos.pastasEArquivos,
              icon: const IconeNovo(Glifo.pasta),
              onPressed: () => unawaited(
                _recibo(context, Textos.pastasEArquivos, c.acoesDePastas()),
              ),
            ),
            PerfilFlutuante(
              aparencia: c.aparencia,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: AvatarDoPerfil(aparencia: c.aparencia),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Widget _secao(BuildContext context, String nome, {VoidCallback? aoTocar}) =>
    SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(_margem(context), 34, 8, 10),
        child: Row(
          children: [
            Flexible(child: const _PecasBanca().titulo(context, nome)),
            if (aoTocar != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: TextButton(
                  onPressed: aoTocar,
                  child: Text(tr('Ver tudo')),
                ),
              ),
          ],
        ),
      ),
    );

Widget _etiquetasDeBiblioteca(BuildContext context, Controle c) {
  if (c.acervo.bibliotecas.length < 2) return const SizedBox.shrink();
  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.fromLTRB(_margem(context), 6, _margem(context), 0),
    child: Row(
      children: [
        for (final b in [null, ...c.acervo.bibliotecas])
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _Etiqueta(
              b?.nome ?? Textos.tudo,
              glifo: b?.direcao.glifo ?? Glifo.tudo,
              escolhida: c.acervo.atual?.id == b?.id,
              aoTocar: () => c.trocar(b?.id),
            ),
          ),
      ],
    ),
  );
}

Widget _filtros(BuildContext context, Controle c, {required bool naSerie}) =>
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(_margem(context), 2, _margem(context), 10),
      child: Row(
        children: [
          Builder(
            builder: (botao) => _Etiqueta(
              naSerie ? c.ordem.naSerie : c.ordem.naBiblioteca,
              glifo: Glifo.ordenar,
              escolhida: false,
              aoTocar: () => unawaited(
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
              child: _Etiqueta(
                f.nome,
                escolhida: c.filtro == f,
                aoTocar: () => c.filtrar(f),
              ),
            ),
        ],
      ),
    );

class _InicioBanca extends StatelessWidget {
  const _InicioBanca(this.c);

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
    return _TelaBanca(
      chave: 'inicio',
      slivers: [
        if (_noTelefone(context))
          SliverToBoxAdapter(child: _NomeDaTela(c, Textos.inicio)),
        SliverToBoxAdapter(child: Avisos(c, margem: _margem(context))),
        SliverToBoxAdapter(child: _etiquetasDeBiblioteca(context, c)),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              _margem(context),
              14,
              _margem(context),
              0,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _Cavalete(c, destaque),
            ),
          ),
        ),
        if (seguir.isNotEmpty) ...[
          _secao(context, Textos.aSeguir),
          SliverToBoxAdapter(child: _Varal(c, seguir)),
        ],
        if (lendo.isNotEmpty) ...[
          _secao(context, Textos.emAndamento),
          SliverToBoxAdapter(child: _Varal(c, lendo)),
        ],
        _secao(
          context,
          Textos.suasSeries,
          aoTocar: () => c.ir(Secao.biblioteca),
        ),
        _Prateleiras(
          largura: _larguraDaCapa(context, c),
          quantas: series.length,
          item: (i) => _daSerie(c, series[i].key, series[i].value),
        ),
      ],
    );
  }
}

/// O cartaz da edição em leitura, num cavalete de calçada.
class _Cavalete extends StatelessWidget {
  const _Cavalete(this.c, this.obra);

  final Controle c;
  final Obra obra;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final esmalte = _esmalte(context);
    final avanco = avancoDaObra(c, obra);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 900),
      child: LayoutBuilder(
        builder: (context, caixa) {
          final largo = caixa.maxWidth >= 620;
          final capa = largo ? 214.0 : math.min(132.0, caixa.maxWidth * .36);
          final numero = obra.nome.numero;
          return CustomPaint(
            painter: _Pernas(esmalte),
            child: Padding(
              padding: EdgeInsets.only(bottom: largo ? 34 : 22),
              child: Container(
                decoration: BoxDecoration(
                  color: cores.surfaceContainer,
                  border: Border.all(color: esmalte, width: largo ? 9 : 6),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      offset: Offset(0, 8),
                      blurRadius: 16,
                      spreadRadius: -8,
                    ),
                  ],
                ),
                padding: EdgeInsets.all(largo ? 26 : 14),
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
                      builder: (context, aceso) => Stack(
                        clipBehavior: Clip.none,
                        children: [
                          SizedBox(
                            width: capa,
                            height: capa * 1.5,
                            child: Capa(
                              key: ValueKey(obra.path),
                              c.acervo,
                              obra,
                            ),
                          ),
                          if (numero != null)
                            Positioned(
                              right: largo ? -24 : -12,
                              top: largo ? -18 : -10,
                              child: AnimatedRotation(
                                turns: aceso ? .03 : 0,
                                duration: breve(context),
                                child: _Preco(
                                  '$numero',
                                  tamanho: largo ? 82 : 52,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(width: largo ? 44 : 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            obra.nome.serie,
                            maxLines: largo ? 3 : 4,
                            overflow: TextOverflow.ellipsis,
                            style: letra(
                              largo ? 42 : 22,
                              800,
                              altura: 1.05,
                              espaco: -.02,
                            ).copyWith(color: cores.onSurface),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            situacaoDaObra(c, obra) ?? tr('Ainda não começou'),
                            style: letra(
                              largo ? 16 : 14,
                              500,
                            ).copyWith(color: cores.onSurfaceVariant),
                          ),
                          if (avanco != null) ...[
                            const SizedBox(height: 12),
                            _Barra(avanco),
                          ],
                          SizedBox(height: largo ? 26 : 16),
                          Wrap(
                            spacing: 10,
                            runSpacing: 12,
                            children: [
                              _BotaoBanca(
                                avanco != null ? Textos.continuar : tr('Ler'),
                                forte: true,
                                glifo: Glifo.ler,
                                aoTocar: () => unawaited(c.ler(obra.path)),
                              ),
                              if (largo)
                                _BotaoBanca(
                                  tr('Ver a série'),
                                  aoTocar: () => c.ir(
                                    Secao.biblioteca,
                                    serie: c.nomeDaSerie(obra),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra(this.valor);

  final double valor;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(
          value: valor,
          minHeight: 6,
          color: cores.primary,
          backgroundColor: cores.outlineVariant,
        ),
      ),
    );
  }
}

/// As pernas do cavalete, atrás do cartaz.
class _Pernas extends CustomPainter {
  _Pernas(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawOval(
      Rect.fromLTRB(20, s.height - 9, s.width - 20, s.height + 3),
      Paint()
        ..color = const Color(0x29000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    final p = Paint()..color = cor;
    for (final sinal in [1.0, -1.0]) {
      final x = sinal > 0 ? 34.0 : s.width - 34;
      canvas.drawPath(
        Path()
          ..moveTo(x, s.height - 50)
          ..lineTo(x + 13 * sinal, s.height - 50)
          ..lineTo(x + 3 * sinal, s.height - 2)
          ..lineTo(x - 10 * sinal, s.height - 2)
          ..close(),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Pernas a) => a.cor != cor;
}

/// O varal: capas presas por pregadores num arame que afrouxa entre elas.
class _Varal extends StatelessWidget {
  const _Varal(this.c, this.obras);

  final Controle c;
  final List<Obra> obras;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final largura = _larguraDaCapa(context, c) * .94;
    final texto = MediaQuery.textScalerOf(context).scale(44);
    return Fita(
      altura: 32 + largura * 1.5 + 12 + texto,
      passo: largura + 22,
      margem: _margem(context) - 10,
      quantas: obras.length,
      ponta: (w) => CustomPaint(painter: _Arame(cores.outline)),
      item: (context, i) {
        final o = obras[i];
        return Tocavel(
          rotulo: o.nome.titulo,
          aoTocar: () => unawaited(_reciboDaObra(context, c, o)),
          aoMenu: (onde) =>
              abrirMenu(context, c, o.nome.titulo, c.acoesDaEdicao(o), onde),
          builder: (context, aceso) => CustomPaint(
            painter: _Arame(cores.outline),
            child: SizedBox(
              width: largura + 22,
              child: Column(
                children: [
                  AnimatedRotation(
                    // Balança do pregador ao passar o mouse.
                    turns: aceso ? (i.isEven ? .006 : -.006) : 0,
                    alignment: Alignment.topCenter,
                    duration: breve(context, 320),
                    curve: Curves.easeOutBack,
                    child: SizedBox(
                      width: largura,
                      height: 32 + largura * 1.5,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          Positioned(
                            top: 24,
                            width: largura,
                            height: largura * 1.5,
                            child: DecoratedBox(
                              decoration: const BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x40000000),
                                    offset: Offset(0, 6),
                                    blurRadius: 10,
                                    spreadRadius: -3,
                                  ),
                                ],
                              ),
                              child: CapaCheia(c.acervo, o),
                            ),
                          ),
                          const Positioned(
                            top: 8,
                            width: 11,
                            height: 30,
                            child: CustomPaint(painter: _Pregador()),
                          ),
                          if (o.nome.numero != null)
                            Positioned(
                              right: 4,
                              bottom: 14,
                              child: _Preco('${o.nome.numero}'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: largura,
                    height: texto,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          o.nome.serie,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: letra(
                            14,
                            700,
                          ).copyWith(color: cores.onSurface),
                        ),
                        Text(
                          situacaoDaObra(c, o) ?? tr('Não lida'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: letra(
                            13,
                            450,
                          ).copyWith(color: cores.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Arame extends CustomPainter {
  _Arame(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size s) => canvas.drawPath(
    Path()
      ..moveTo(0, 6)
      // Passa em y 14 no meio, onde está o pregador.
      ..quadraticBezierTo(s.width / 2, 22, s.width, 6),
    Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5,
  );

  @override
  bool shouldRepaint(_Arame a) => a.cor != cor;
}

class _Pregador extends CustomPainter {
  const _Pregador();

  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & s,
      const Radius.circular(2),
    );
    canvas
      ..drawRRect(
        r.shift(const Offset(1, 1.5)),
        Paint()..color = const Color(0x40000000),
      )
      ..drawRRect(r, Paint()..color = _amarelo)
      ..drawRect(
        Rect.fromLTWH(s.width / 2 - .6, 0, 1.2, s.height),
        Paint()..color = const Color(0x80735600),
      )
      ..drawRect(
        Rect.fromLTWH(0, s.height * .42, s.width, 2.5),
        Paint()..color = const Color(0xFF6B7772),
      );
  }

  @override
  bool shouldRepaint(_Pregador a) => false;
}

/// Uma revista na prateleira.
class _Revista {
  const _Revista({
    required this.nome,
    this.detalhe,
    this.obra,
    this.numero,
    this.avanco,
    this.lida = false,
    this.aoTocar,
    this.aoMenu,
  });

  final String nome;
  final String? detalhe;

  /// Nula: a vaga de uma edição que falta.
  final Obra? obra;
  final num? numero;
  final double? avanco;
  final bool lida;
  final void Function(BuildContext)? aoTocar;
  final void Function(BuildContext, Offset?)? aoMenu;
}

_Revista _daSerie(Controle c, String nome, List<Obra> edicoes) {
  final capa = c.continuar(edicoes);
  final lidas = edicoes.where(c.lida).length;
  return _Revista(
    nome: nome,
    // Curto: a etiqueta tem a largura da capa.
    detalhe: lidas == 0 || lidas == edicoes.length
        ? contar(edicoes.length, tr('edição'), tr('edições'))
        : tr('{0} de {1}', [lidas, edicoes.length]),
    obra: capa,
    avanco: lidas > 0 && lidas < edicoes.length ? lidas / edicoes.length : null,
    lida: lidas == edicoes.length,
    aoTocar: (_) => c.ir(Secao.biblioteca, serie: nome),
    aoMenu: (context, onde) =>
        abrirMenu(context, c, nome, c.acoesDaSerie(nome, edicoes), onde),
  );
}

_Revista _daEdicao(
  Controle c,
  Obra o, {
  bool ler = false,
  bool curto = false,
}) => _Revista(
  nome: curto ? rotuloDaObra(o, curto: true) : o.nome.serie,
  detalhe: situacaoDaObra(c, o) ?? tr('Não lida'),
  obra: o,
  numero: o.nome.numero,
  avanco: avancoDaObra(c, o),
  lida: c.lida(o) && !c.acervo.emAndamento(o),
  aoTocar: (context) =>
      unawaited(ler ? c.ler(o.path) : _reciboDaObra(context, c, o)),
  aoMenu: (context, onde) =>
      abrirMenu(context, c, o.nome.titulo, c.acoesDaEdicao(o), onde),
);

/// Prateleiras de ponta a ponta: as revistas em pé atrás da borda de metal.
class _Prateleiras extends StatelessWidget {
  const _Prateleiras({
    required this.largura,
    required this.quantas,
    required this.item,
  });

  final double largura;
  final int quantas;
  final _Revista Function(int) item;

  /// Quanto da capa fica acima da borda.
  static const _visivel = .76;
  static const _vao = 12.0;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, limites) {
      final m = _margem(context);
      final total = limites.crossAxisExtent - m * 2;
      var n = ((total + _vao) / (largura + _vao)).floor();
      if (n < 3 && total >= 300) n = 3;
      if (n < 2) n = 2;
      final w = (total - _vao * (n - 1)) / n;
      final borda = MediaQuery.textScalerOf(context).scale(58);
      final alta = w * 1.5 * _visivel;
      return SliverFixedExtentList.builder(
        itemExtent: 22 + alta + borda + 20,
        itemCount: (quantas / n).ceil(),
        itemBuilder: (context, linha) => _linha(
          context,
          [
            for (var i = linha * n; i < quantas && i < (linha + 1) * n; i++)
              item(i),
          ],
          m: m,
          w: w,
          alta: alta,
          borda: borda,
        ),
      );
    },
  );

  Widget _linha(
    BuildContext context,
    List<_Revista> itens, {
    required double m,
    required double w,
    required double alta,
    required double borda,
  }) {
    final cores = Theme.of(context).colorScheme;
    final esmalte = _esmalte(context);
    final claro = cores.brightness == Brightness.light;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Stack(
        children: [
          // O fundo da prateleira, na sombra.
          Positioned.fill(
            child: ColoredBox(
              color: Color.alphaBlend(
                Color(claro ? 0x1A12231E : 0x66000000),
                cores.surface,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: borda,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: esmalte,
                border: Border(
                  top: BorderSide(color: _lona(context), width: 3),
                ),
              ),
            ),
          ),
          for (final (i, r) in itens.indexed)
            Positioned(
              left: m + i * (w + _vao),
              width: w,
              top: 0,
              bottom: 0,
              child: _NaPrateleira(r, alta: alta, borda: borda),
            ),
        ],
      ),
    );
  }
}

class _NaPrateleira extends StatelessWidget {
  const _NaPrateleira(this.r, {required this.alta, required this.borda});

  final _Revista r;
  final double alta;
  final double borda;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final obra = r.obra;
    final selo = r.lida
        ? Semantics(
            label: tr('Lida'),
            child: Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: _amarelo,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0x52000000), offset: Offset(0, 2)),
                ],
              ),
              child: const IconeNovo(
                Glifo.lida,
                cor: _nanquim,
                tamanho: 18,
                ativo: true,
              ),
            ),
          )
        : r.numero != null && obra != null
        ? _Preco('${r.numero}')
        : null;
    Widget corpo(bool aceso) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A revista sobe de trás da borda; o que sobra fica cortado.
        ClipRect(
          child: SizedBox(
            height: 22 + alta,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (obra != null)
                  AnimatedPositioned(
                    duration: breve(context),
                    curve: Curves.easeOutCubic,
                    top: aceso ? 5 : 15,
                    left: 0,
                    right: 0,
                    height: alta / _Prateleiras._visivel,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x59000000),
                            offset: Offset(0, 2),
                            blurRadius: 7,
                          ),
                        ],
                      ),
                      child: CapaCheia(
                        key: ValueKey(obra.path),
                        (context.findAncestorWidgetOfExactType<_CascaBanca>()!)
                            .c
                            .acervo,
                        obra,
                      ),
                    ),
                  )
                else
                  Positioned(
                    top: 15,
                    left: 0,
                    right: 0,
                    bottom: -8,
                    child: CustomPaint(
                      painter: _Vaga(cores.onSurfaceVariant),
                      child: Center(
                        child: Text(
                          '${r.numero}',
                          textScaler: TextScaler.noScaling,
                          style: numeral(26)
                              .copyWith(color: cores.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ),
                if (selo != null) Positioned(right: 3, top: 20, child: selo),
              ],
            ),
          ),
        ),
        SizedBox(
          height: borda,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 7, 0, 5),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(
                      color: aceso
                          ? const Color(0xFFFFF3C4)
                          : const Color(0xFFFBFDFC),
                    ),
                  ),
                  if (r.avanco != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 4,
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: r.avanco!.clamp(.04, 1),
                        child: const ColoredBox(color: Color(0xFFE0A100)),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: Text(
                            r.nome,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: letra(
                              12.5,
                              750,
                              altura: 1.12,
                            ).copyWith(color: _nanquim),
                          ),
                        ),
                        if (r.detalhe != null)
                          Text(
                            r.detalhe!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: letra(
                              11.5,
                              500,
                              altura: 1.15,
                            ).copyWith(color: const Color(0xFF47584F)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
    return r.aoTocar == null
        ? MergeSemantics(child: corpo(false))
        : Tocavel(
            aoTocar: () => r.aoTocar!(context),
            aoMenu: r.aoMenu == null
                ? null
                : (onde) => r.aoMenu!(context, onde),
            builder: (context, aceso) => corpo(aceso),
          );
  }
}

class _Vaga extends CustomPainter {
  _Vaga(this.cor);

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
  bool shouldRepaint(_Vaga a) => a.cor != cor;
}

Widget _nada(BuildContext context, String texto) => SliverToBoxAdapter(
  child: Padding(
    padding: const EdgeInsets.all(40),
    child: Text(
      texto,
      textAlign: TextAlign.center,
      style: letra(
        17,
        600,
      ).copyWith(color: Theme.of(context).colorScheme.onSurface),
    ),
  ),
);

class _BibliotecaBanca extends StatelessWidget {
  const _BibliotecaBanca(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final largura = _larguraDaCapa(context, c);
    final Achados(:series, :soltas, :semFiltro) = c.achar();
    final repete = semFiltro && c.obras.length == c.series.length;
    final temBusca = telaLarga(MediaQuery.sizeOf(context));
    return _TelaBanca(
      chave: 'biblioteca',
      slivers: [
        SliverToBoxAdapter(
          child: _NomeDaTela(
            c,
            c.acervo.atual?.nome ?? Textos.biblioteca,
            detalhe: resumoDaBiblioteca(c),
          ),
        ),
        SliverToBoxAdapter(child: Avisos(c, margem: _margem(context))),
        if (!temBusca)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                _margem(context),
                8,
                _margem(context),
                2,
              ),
              child: _BuscaBanca(c),
            ),
          ),
        SliverToBoxAdapter(child: _etiquetasDeBiblioteca(context, c)),
        SliverToBoxAdapter(child: _filtros(context, c, naSerie: false)),
        if (series.isEmpty && soltas.isEmpty) _nada(context, nadaAqui(c)),
        if (series.isNotEmpty)
          _Prateleiras(
            largura: largura,
            quantas: series.length,
            item: (i) => _daSerie(c, series[i].key, series[i].value),
          ),
        if (soltas.isNotEmpty && !repete) ...[
          _secao(context, semFiltro ? Textos.todasAsEdicoes : Textos.edicoes),
          _Prateleiras(
            largura: largura,
            quantas: soltas.length,
            item: (i) => _daEdicao(c, soltas[i]),
          ),
        ],
      ],
    );
  }
}

class _RecentesBanca extends StatelessWidget {
  const _RecentesBanca(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final (abertas, novas) = recentes(c);
    final largura = _larguraDaCapa(context, c);
    Widget estante(List<Obra> obras) => _Prateleiras(
      largura: largura,
      quantas: obras.length,
      item: (i) => _daEdicao(c, obras[i]),
    );
    return _TelaBanca(
      chave: 'recentes',
      slivers: [
        SliverToBoxAdapter(child: _NomeDaTela(c, tr('Recentes'))),
        if (abertas.isNotEmpty) ...[
          _secao(context, tr('Lidas por último')),
          estante(abertas.take(18).toList()),
        ],
        _secao(context, tr('Adicionadas por último')),
        estante(novas.take(60).toList()),
      ],
    );
  }
}

class _SerieBanca extends StatelessWidget {
  const _SerieBanca(this.c, this.nome);

  final Controle c;
  final String nome;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final edicoes = c.series[nome];
    if (edicoes == null) return ColoredBox(color: cores.surface);
    final alvo = c.continuar(edicoes);
    final largo = telaLarga(MediaQuery.sizeOf(context));
    final m = _margem(context);
    final itens = itensDaSerie(c, nome, edicoes);
    final lidas = edicoes.where(c.lida).length;
    final capa = largo ? 150.0 : 96.0;
    return Material(
      color: cores.surface,
      child: CustomScrollView(
        key: PageStorageKey('banca serie $nome'),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(m - 8, 8, m - 8, 0),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () => c.ir(Secao.biblioteca),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: Text(Textos.biblioteca),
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
            child: Padding(
              padding: EdgeInsets.fromLTRB(m, 6, m, 22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  SizedBox(
                    width: capa,
                    height: capa * 1.5,
                    child: Capa(key: ValueKey(alvo.path), c.acervo, alvo),
                  ),
                  SizedBox(width: largo ? 28 : 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nome,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: letra(
                            largo ? 46 : 26,
                            800,
                            altura: 1.05,
                            espaco: -.02,
                          ).copyWith(color: cores.onSurface),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          resumoDaSerie(c, edicoes),
                          style: letra(
                            15,
                            500,
                          ).copyWith(color: cores.onSurfaceVariant),
                        ),
                        if (lidas > 0 && lidas < edicoes.length) ...[
                          const SizedBox(height: 10),
                          _Barra(lidas / edicoes.length),
                        ],
                        const SizedBox(height: 16),
                        _BotaoBanca(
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
            ),
          ),
          SliverToBoxAdapter(child: _filtros(context, c, naSerie: true)),
          if (itens.isEmpty) _nada(context, nadaAqui(c)),
          _Prateleiras(
            largura: _larguraDaCapa(context, c),
            quantas: itens.length,
            item: (i) {
              final o = itens[i].obra;
              return o == null
                  ? _Revista(
                      nome: tr('Edição {0}', [itens[i].numero]),
                      detalhe: tr('Falta no acervo'),
                      numero: itens[i].numero,
                    )
                  : _daEdicao(c, o, ler: true, curto: true);
            },
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 56)),
        ],
      ),
    );
  }
}

class _AjustesBanca extends StatelessWidget {
  const _AjustesBanca(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    const pecas = _PecasBanca();
    final m = _margem(context);
    return _TelaBanca(
      chave: 'ajustes',
      slivers: [
        if (c.acervo.bibliotecas.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(m - 8, 10, m, 0),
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
        SliverToBoxAdapter(child: _NomeDaTela(c, Textos.configuracoes)),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: m),
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (nome, filhos) in partesDosAjustes(
                      context,
                      c,
                      pecas,
                    )) ...[
                      const SizedBox(height: 26),
                      pecas.titulo(context, nome),
                      const SizedBox(height: 10),
                      ...filhos,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SemNadaBanca extends StatelessWidget {
  const _SemNadaBanca(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) => _TelaBanca(
    chave: 'sem nada',
    slivers: [
      SliverToBoxAdapter(
        child: _NomeDaTela(c, c.acervo.atual?.nome ?? Textos.biblioteca),
      ),
      SliverToBoxAdapter(child: Avisos(c, margem: _margem(context))),
      SliverToBoxAdapter(child: _etiquetasDeBiblioteca(context, c)),
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            _margem(context),
            40,
            _margem(context),
            40,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: CorpoSemNada(c, const _PecasBanca()),
            ),
          ),
        ),
      ),
      SliverToBoxAdapter(child: _PrateleiraVazia()),
    ],
  );
}

/// A prateleira à espera das revistas.
class _PrateleiraVazia extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 120,
        width: double.infinity,
        child: CustomPaint(
          painter: _Vagas(Theme.of(context).colorScheme.outline),
        ),
      ),
      Container(height: 3, color: _lona(context)),
      Container(height: 34, color: _esmalte(context)),
    ],
  );
}

class _Vagas extends CustomPainter {
  _Vagas(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size s) {
    final tinta = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.clipRect(Offset.zero & s);
    for (var x = 32.0; x < s.width - 60; x += 106) {
      tracejar(
        canvas,
        Path()..addRect(Rect.fromLTWH(x, 6, 90, s.height + 20)),
        tinta,
      );
    }
  }

  @override
  bool shouldRepaint(_Vagas a) => a.cor != cor;
}

class _VazioBanca extends StatelessWidget {
  const _VazioBanca(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caixa) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: caixa.maxHeight),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                caixa.maxWidth >= 800 ? 72 : 24,
                36,
                24,
                40,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: CorpoDoVazio(
                  c,
                  const _PecasBanca(),
                  tamanho: caixa.maxWidth >= 800 ? 46 : 32,
                ),
              ),
            ),
            _PrateleiraVazia(),
          ],
        ),
      ),
    ),
  );
}
