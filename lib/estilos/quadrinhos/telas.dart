part of 'quadrinhos.dart';

// Início, biblioteca, série, vazio. Cada tela é uma página montada em quadros.

/// Cores dos quadros de série, em rodízio.
const _tons = [Gibi.azul, Gibi.vermelho, Gibi.amarelo, Gibi.roxo, Gibi.verde];

double _margem(double largura) => largura < 600 ? 12 : 22;

bool _manga(Controle c) => c.acervo.atual?.direcao == Direcao.manga;

/// Altura das capas em fileira, conforme o ajuste de tamanho.
double _capaDaFileira(Controle c, double largura) {
  final escolha = c.aparencia.valor('capa').clamp(100, 230) / 150;
  return (largura < 600 ? 92.0 : 116.0) * escolha;
}

/// A troca de biblioteca: etiquetas no alto da página.
class _Colecoes extends StatelessWidget {
  const _Colecoes(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final acervo = c.acervo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Avisos(c, margem: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(4, 4, 12, 8),
          child: Row(
            spacing: 10,
            children: [
              _Etiqueta(
                Textos.tudo,
                () => c.trocar(null),
                ativa: acervo.atual == null,
              ),
              for (final (i, b) in acervo.bibliotecas.indexed)
                _Etiqueta(
                  b.nome,
                  () => c.trocar(b.id),
                  indice: i + 1,
                  glifo: b.direcao.glifo,
                  ativa: acervo.atual?.id == b.id,
                  aoSegurar: () => unawaited(
                    _folhaGibi(context, b.nome, c.acoesDaBiblioteca(b)),
                  ),
                ),
              _Selo(
                Glifo.adicionar,
                Textos.novaBiblioteca,
                () => unawaited(c.editarBiblioteca(null)),
                lado: 34,
              ),
              if (acervo.atual case final b?)
                _Selo(
                  Glifo.mais,
                  tr('Opções de {0}', [b.nome]),
                  () => unawaited(
                    _folhaGibi(context, b.nome, c.acoesDaBiblioteca(b)),
                  ),
                  lado: 34,
                ),
              if (_manga(c))
                _Legenda(
                  tr('Mangá: da direita para a esquerda'),
                  cor: Gibi.creme,
                  linhas: 1,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SemNada extends StatelessWidget {
  const _SemNada(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final (titulo, frase) = semNada(c);
    final margem = _margem(MediaQuery.sizeOf(context).width);
    return Padding(
      padding: EdgeInsets.all(margem),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Colecoes(c),
          const SizedBox(height: 8),
          Expanded(
            child: _Entrada(
              ordem: 0,
              child: _Quadro(
                cor: Gibi.azul,
                foco: Alignment.center,
                cantos: _Cantos.torto(2, 10),
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Pensamento(titulo),
                        const SizedBox(height: 18),
                        Text(
                          frase,
                          textAlign: TextAlign.center,
                          style: _corpo(15, cor: Gibi.creme),
                        ),
                        const SizedBox(height: 18),
                        if (!c.acervo.varrendo)
                          _Balao(
                            Textos.adicionarPasta,
                            () => unawaited(c.adicionarPasta()),
                            rabicho: _Rabicho.nenhum,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Balão de pensamento: a nuvem e as bolinhas.
class _Pensamento extends StatelessWidget {
  const _Pensamento(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    Widget bolha(double d) => Container(
      width: d,
      height: d,
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Gibi.creme,
        border: Border.all(color: cores.outline, width: 2.5),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
          decoration: ShapeDecoration(
            color: Gibi.creme,
            shape: StadiumBorder(
              side: BorderSide(color: cores.outline, width: 3),
            ),
            shadows: [
              BoxShadow(color: cores.outline, offset: const Offset(4, 5)),
            ],
          ),
          child: Text(
            texto,
            textAlign: TextAlign.center,
            style: _fala(21, cor: Gibi.tinta),
          ),
        ),
        bolha(18),
        bolha(10),
      ],
    );
  }
}

// Início.

class _Inicio extends StatelessWidget {
  const _Inicio(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limites) {
      final largura = limites.maxWidth, altura = limites.maxHeight;
      final margem = _margem(largura);
      final largo = largura >= 660;
      final obra = c.destaque;
      final nomes = c.series.keys.toList();
      final daSerie = c.series[c.nomeDaSerie(obra)] ?? const <Obra>[];
      final depois = [
        ...daSerie.skip(daSerie.indexWhere((o) => o.path == obra.path) + 1),
      ];
      final outras = [
        for (final o in [
          ...c.acervo.lendoDe(c.acervo.atual?.id),
          ...c.aSeguir(),
        ])
          if (o.path != obra.path && !depois.any((d) => d.path == o.path)) o,
      ];
      final vistos = <String>{};
      outras.retainWhere((o) => vistos.add(o.path));
      final alturaDoHeroi = largo
          ? (altura * .6).clamp(altura < 500 ? 290.0 : 380.0, 700.0)
          : (largura * 1.38).clamp(430.0, 600.0);
      final capaBaixa = _capaDaFileira(c, largura);
      final alturaDaTira = capaBaixa * 1.5 + 64;
      Widget bloco(Widget filho, [double topo = 14]) => SliverPadding(
        padding: EdgeInsets.fromLTRB(margem, topo, margem + 4, 0),
        sliver: SliverToBoxAdapter(child: filho),
      );
      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 6, margem, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (largura < 600 && MediaQuery.sizeOf(context).width < 600)
                    _Logo(c),
                  _Colecoes(c),
                ],
              ),
            ),
          ),
          bloco(
            SizedBox(
              height: alturaDoHeroi,
              child: _PaginaDoHeroi(c, obra, largo: largo),
            ),
            4,
          ),
          bloco(
            SizedBox(
              height: largo ? alturaDaTira : null,
              child: _depois(context, depois, obra, daSerie, largo, capaBaixa),
            ),
            18,
          ),
          if (outras.isNotEmpty)
            bloco(
              SizedBox(
                height: alturaDaTira + 44,
                child: _Entrada(
                  ordem: 4,
                  child: _Quadro(
                    cor: Gibi.amarelo,
                    cantos: _Cantos.torto(8, 8),
                    padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Text(
                            tr('Enquanto isso...'),
                            style: _titulo(24, cor: Gibi.tinta),
                          ),
                        ),
                        Expanded(
                          child: _Tira(
                            quantas: outras.length,
                            largura: capaBaixa,
                            inversa: _manga(c),
                            item: (context, i) => _ItemDaTira(
                              c,
                              outras[i],
                              cor: Gibi.tinta,
                              serie: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              18,
            ),
          bloco(_Cabecalho(Textos.suasSeries, tamanho: 30), 26),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 14, margem + 4, 24),
            sliver: _Mosaico(c, nomes, largura - margem * 2),
          ),
        ],
      );
    },
  );

  /// A tira "Depois dessa" e o placar, lado a lado.
  Widget _depois(
    BuildContext context,
    List<Obra> depois,
    Obra obra,
    List<Obra> daSerie,
    bool largo,
    double capa,
  ) {
    final lidas = daSerie.where(c.lida).length;
    final tira = _Entrada(
      ordem: 2,
      child: _Quadro(
        cantos: _manga(c) && largo
            ? const _Cantos(se: Offset(16, 0))
            : const _Cantos(id: Offset(16, 0)),
        padding: const EdgeInsets.all(6),
        child: depois.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    tr('Esta é a última da série. Por enquanto...'),
                    textAlign: TextAlign.center,
                    style: _fala(18),
                  ),
                ),
              )
            : Row(
                textDirection: _manga(c)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                children: [
                  if (largo)
                    Padding(
                      padding: const EdgeInsets.only(left: 14, right: 6),
                      child: Text(tr('Depois\ndessa'), style: _titulo(30)),
                    ),
                  Expanded(
                    child: _Tira(
                      quantas: depois.length,
                      largura: capa,
                      inversa: _manga(c),
                      item: (context, i) => _ItemDaTira(c, depois[i]),
                    ),
                  ),
                ],
              ),
      ),
    );
    final placar = _Entrada(
      ordem: 3,
      child: _Quadro(
        cor: Gibi.vermelho,
        cantos: _manga(c) && largo
            ? const _Cantos(id: Offset(16, 0))
            : const _Cantos(se: Offset(16, 0)),
        foco: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: _Toque(
          aoTocar: () => c.ir(Secao.biblioteca, serie: c.nomeDaSerie(obra)),
          rotulo: tr('{0} de {1} lidas. Ver a série', [lidas, daSerie.length]),
          child: ExcludeSemantics(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1.35,
                    child: CustomPaint(
                      painter: _PintaEstouro(
                        cor: Gibi.amarelo,
                        miolo: Gibi.creme,
                        tinta: _traco(context),
                        pontas: 12,
                        semente: 9,
                      ),
                      child: FractionallySizedBox(
                        widthFactor: .42,
                        heightFactor: .48,
                        child: FittedBox(
                          child: Text(
                            '$lidas',
                            style: _titulo(60, cor: Gibi.tinta),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _Legenda(tr('de {0} lidas', [daSerie.length]), cor: Gibi.creme),
                const SizedBox(height: 10),
                FittedBox(child: _Trilha(c, daSerie)),
              ],
            ),
          ),
        ),
      ),
    );
    if (!largo) {
      return Column(
        children: [
          SizedBox(height: capa * 1.5 + 64, child: tira),
          const SizedBox(height: 16),
          SizedBox(height: 180, width: double.infinity, child: placar),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      textDirection: _manga(c) ? TextDirection.rtl : TextDirection.ltr,
      children: [
        Expanded(flex: 7, child: tira),
        const SizedBox(width: 4),
        Expanded(flex: 3, child: placar),
      ],
    );
  }
}

/// A marca por extenso no alto do telefone, com o perfil e as pastas.
class _Logo extends StatelessWidget {
  const _Logo(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Row(
      children: [
        const _Marca(46),
        const SizedBox(width: 6),
        Text(
          'FRAMES',
          style: _titulo(
            30,
            cor: cores.onSurface,
          ).copyWith(shadows: _relevo(Gibi.vermelho)),
        ),
        const Spacer(),
        _Selo(
          Glifo.pasta,
          Textos.pastasEArquivos,
          () => unawaited(
            _folhaGibi(context, Textos.pastasEArquivos, c.acoesDePastas()),
          ),
          lado: 38,
        ),
        const SizedBox(width: 12),
        PerfilFlutuante(
          aparencia: c.aparencia,
          child: _Retrato(c.aparencia, 36),
        ),
      ],
    );
  }
}

class _ItemDaTira extends StatelessWidget {
  const _ItemDaTira(this.c, this.obra, {this.cor, this.serie = false});

  final Controle c;
  final Obra obra;
  final Color? cor;
  final bool serie;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: serie ? obra.nome.titulo : '',
    child: Column(
      children: [
        Expanded(child: _CapaGibi(c, obra, lida: c.lida(obra))),
        _Rotulo(c, obra, cor: cor),
      ],
    ),
  );
}

/// O herói: a capa num quadro grande e, separado por uma calha em diagonal, o
/// último quadro visto.
class _PaginaDoHeroi extends StatelessWidget {
  const _PaginaDoHeroi(this.c, this.obra, {required this.largo});

  final Controle c;
  final Obra obra;
  final bool largo;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limites) {
      final w = limites.maxWidth, h = limites.maxHeight;
      if (!largo || w < 700) {
        return _Entrada(ordem: 0, child: _heroi(const _Cantos()));
      }
      const corte = 44.0, calha = 14.0;
      final principal = w * .66;
      final espelho = _manga(c);
      // No mangá a página é lida da direita: o herói troca de lado.
      final heroi = _Entrada(
        ordem: 0,
        child: _heroi(
          espelho
              ? const _Cantos(se: Offset(corte, 0))
              : const _Cantos(id: Offset(corte, 0)),
        ),
      );
      final lado = _Entrada(
        ordem: 1,
        child: _ultimo(
          context,
          espelho
              ? const _Cantos(id: Offset(corte, 0))
              : const _Cantos(se: Offset(corte, 0)),
        ),
      );
      final menor = w - principal - calha + corte;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: espelho ? null : 0,
            right: espelho ? 0 : null,
            top: 0,
            width: principal,
            height: h,
            child: heroi,
          ),
          Positioned(
            left: espelho ? 0 : null,
            right: espelho ? null : 0,
            top: 0,
            width: menor,
            height: h,
            child: lado,
          ),
        ],
      );
    },
  );

  String get _narrador {
    if (c.acervo.emAndamento(obra)) {
      final m = c.acervo.progresso(obra.path)!;
      return tr('Enquanto isso, na página {0}...', [m.pagina + 1]);
    }
    return c.lida(obra)
        ? tr('Mais uma vez, desde o começo...')
        : tr('No próximo capítulo...');
  }

  Widget _heroi(_Cantos cantos) => _Quadro(
    cor: Gibi.azul,
    cantos: cantos,
    foco: const Alignment(-.5, 0),
    recorta: false,
    padding: EdgeInsets.fromLTRB(_manga(c) ? 56 : 18, 18, 18, 18),
    child: LayoutBuilder(
      builder: (context, caixa) {
        final deLado = caixa.maxWidth >= 520;
        final capa = Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              left: deLado ? -24 : -4,
              right: deLado ? -24 : -4,
              child: RepaintBoundary(
                child: CustomPaint(
                  isComplex: true,
                  painter: _PintaEstouro(
                    cor: Gibi.vermelho,
                    miolo: Gibi.amarelo,
                    tinta: Gibi.tinta,
                    pontas: 17,
                    semente: 4,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: caixa.maxHeight * .055,
                horizontal: deLado ? caixa.maxWidth * .08 : 58,
              ),
              child: _CapaGibi(
                c,
                obra,
                giro: -.045,
                alinha: Alignment.center,
                lida: c.lida(obra),
              ),
            ),
          ],
        );
        final serie = obra.nome.numero == null
            ? obra.nome.titulo
            : obra.nome.serie;
        final tamanho = deLado
            ? (caixa.maxWidth * .07).clamp(30.0, 54.0)
            : 30.0;
        final alinha = deLado
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center;
        final texto = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: alinha,
          children: [
            _Legenda(_narrador, cor: Gibi.amarelo, tamanho: 15),
            const SizedBox(height: 14),
            Flexible(
              child: Text(
                serie,
                maxLines: deLado ? 3 : 2,
                overflow: TextOverflow.ellipsis,
                textAlign: deLado ? TextAlign.start : TextAlign.center,
                style: _titulo(
                  tamanho,
                  cor: const Color(0xFFFFFFFF),
                ).copyWith(shadows: _relevo(Gibi.tinta, 4)),
              ),
            ),
            if (obra.nome.numero != null && caixa.maxHeight > 300)
              Text(
                '${obra.nome.numero}',
                style: _titulo(
                  tamanho * 1.45,
                  cor: Gibi.amarelo,
                  altura: 1.05,
                ).copyWith(shadows: _relevo(Gibi.vermelho, 5)),
              ),
            SizedBox(height: deLado ? 16 : 8),
            _Balao(
              obra.nome.numero != null && caixa.maxHeight <= 300
                  ? tr('{0} a {1}', [Textos.continuar, obra.nome.numero])
                  : c.acervo.emAndamento(obra)
                  ? Textos.continuarLendo
                  : tr('Começar a ler'),
              () => unawaited(_abrirEdicao(context, c, obra, null)),
              tamanho: 19,
              rabicho: deLado ? _Rabicho.esquerda : _Rabicho.nenhum,
              cor: Gibi.amarelo,
            ),
          ],
        );
        if (deLado) {
          return Row(
            textDirection: _manga(c) ? TextDirection.rtl : TextDirection.ltr,
            children: [
              Expanded(flex: 5, child: capa),
              const SizedBox(width: 46),
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.only(right: 24),
                  child: texto,
                ),
              ),
            ],
          );
        }
        return Column(
          children: [
            Expanded(flex: 6, child: capa),
            const SizedBox(height: 12),
            Flexible(flex: 4, child: texto),
          ],
        );
      },
    ),
  );

  Widget _ultimo(BuildContext context, _Cantos cantos) {
    final andando = c.acervo.emAndamento(obra);
    final pagina = c.acervo.progresso(obra.path)?.pagina ?? 0;
    return _Quadro(
      cor: Gibi.tinta,
      cantos: cantos,
      padding: const EdgeInsets.fromLTRB(52, 18, 22, 14),
      child: Column(
        children: [
          Expanded(
            child: _Toque(
              aoTocar: () => unawaited(_abrirEdicao(context, c, obra, null)),
              rotulo: tr('Abrir {0}', [obra.nome.titulo]),
              child: LayoutBuilder(
                builder: (context, caixa) => FutureBuilder(
                  future: c.acervo.pagina(obra, andando ? pagina : 0),
                  builder: (context, feito) => feito.data == null
                      ? Center(
                          child: feito.connectionState == ConnectionState.done
                              ? const _Marca(120)
                              : const SizedBox(),
                        )
                      : Center(
                          child: DecoratedBox(
                            position: DecorationPosition.foreground,
                            decoration: BoxDecoration(
                              border: Border.all(color: Gibi.creme, width: 3),
                            ),
                            child: Image.file(
                              feito.data!,
                              cacheWidth: (caixa.maxWidth * _densidade(context))
                                  .ceil(),
                              fit: BoxFit.contain,
                              semanticLabel: tr('Página de {0}', [
                                obra.nome.titulo,
                              ]),
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _Legenda(
            andando
                ? tr('O último quadro que você viu')
                : tr('Primeira página'),
            cor: Gibi.amarelo,
          ),
        ],
      ),
    );
  }
}

// Séries como página: quadros de larguras diferentes.

/// Junta as séries em linhas: as compridas sozinhas, as curtas de duas em duas
/// com calhas desiguais. Montado sob demanda.
class _Mosaico extends StatelessWidget {
  const _Mosaico(this.c, this.nomes, this.largura);

  final Controle c;
  final List<String> nomes;
  final double largura;

  @override
  Widget build(BuildContext context) {
    final capa = _capaDaFileira(c, largura);
    int quantas(int i) => c.series[nomes[i]]?.length ?? 0;
    // Quantas capas cabem numa faixa dividida em duas.
    final cabem = ((largura - 100) / (capa + 16)).floor();
    final linhas = <List<int>>[];
    for (var i = 0; i < nomes.length; i++) {
      if (largura >= 860 &&
          i + 1 < nomes.length &&
          quantas(i) + quantas(i + 1) <= cabem + 2) {
        linhas.add([i, i + 1]);
        i++;
      } else {
        linhas.add([i]);
      }
    }
    final empilhado = largura < 600;
    final altura = capa * 1.5 + (empilhado ? 132 : 66);
    return SliverList.builder(
      itemCount: linhas.length,
      itemBuilder: (context, l) {
        final linha = linhas[l];
        Widget quadro(int i, _Cantos cantos, {bool dupla = false}) =>
            _QuadroDaSerie(
              c,
              nomes[i],
              indice: i,
              cantos: cantos,
              capa: capa,
              empilhado: empilhado || dupla,
            );
        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: _Entrada(
            ordem: l + 2,
            child: SizedBox(
              height: linha.length == 2 ? capa * 1.5 + 132 : altura,
              child: linha.length == 1
                  ? quadro(linha[0], _Cantos.torto(l, 9))
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: quantas(linha[0]).clamp(3, 7),
                          child: quadro(
                            linha[0],
                            const _Cantos(id: Offset(18, 0)),
                            dupla: true,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          flex: quantas(linha[1]).clamp(3, 7),
                          child: quadro(
                            linha[1],
                            const _Cantos(se: Offset(18, 0)),
                            dupla: true,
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

class _QuadroDaSerie extends StatelessWidget {
  const _QuadroDaSerie(
    this.c,
    this.nome, {
    required this.indice,
    required this.cantos,
    required this.capa,
    required this.empilhado,
  });

  final Controle c;
  final String nome;
  final int indice;
  final _Cantos cantos;
  final double capa;
  final bool empilhado;

  @override
  Widget build(BuildContext context) {
    final edicoes = c.series[nome] ?? const <Obra>[];
    if (edicoes.isEmpty) return const SizedBox();
    final cor = _tons[indice % _tons.length];
    final letraCor = cor == Gibi.amarelo ? Gibi.tinta : Gibi.creme;
    void abrir() => c.ir(Secao.biblioteca, serie: nome);
    void menu() =>
        unawaited(_folhaGibi(context, nome, c.acoesDaSerie(nome, edicoes)));
    final titulo = _Toque(
      aoTocar: abrir,
      aoSegurar: menu,
      child: Text(
        nome,
        maxLines: empilhado ? 2 : 3,
        overflow: TextOverflow.ellipsis,
        style: _titulo(
          empilhado ? 18 : 25,
          cor: letraCor,
        ).copyWith(shadows: cor == Gibi.amarelo ? null : _relevo(Gibi.tinta)),
      ),
    );
    final ver = _Balao(
      edicoes.length == 1 ? tr('Ver') : tr('Ver as {0}', [edicoes.length]),
      abrir,
      cor: Gibi.creme,
      tamanho: 14,
      rabicho: empilhado ? _Rabicho.nenhum : _Rabicho.baixoDireita,
    );
    final parou = c.continuar(edicoes);
    final fileira = DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        border: Border.all(color: _traco(context), width: 2.5),
      ),
      child: _Tira(
        quantas: edicoes.length,
        largura: capa,
        inversa: _manga(c),
        inicial: edicoes.indexWhere((o) => o.path == parou.path),
        item: (context, i) => _ItemDaTira(c, edicoes[i]),
      ),
    );
    return _Quadro(
      cor: cor,
      cantos: cantos,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: empilhado
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          titulo,
                          const SizedBox(height: 4),
                          FittedBox(child: _Trilha(c, edicoes)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    ver,
                  ],
                ),
                const SizedBox(height: 4),
                Expanded(child: fileira),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              textDirection: _manga(c)
                  ? TextDirection.rtl
                  : indice.isOdd
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              children: [
                SizedBox(
                  width: 190,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(child: titulo),
                      const SizedBox(height: 10),
                      _Trilha(c, edicoes),
                      const SizedBox(height: 10),
                      ver,
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: fileira),
              ],
            ),
    );
  }
}

// Biblioteca.

class _Biblioteca extends StatelessWidget {
  const _Biblioteca(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limites) {
      final largura = limites.maxWidth;
      final margem = _margem(largura);
      final achados = c.achar();
      final buscando = c.busca.text.trim().isNotEmpty;
      final titulo = _Cabecalho(
        Textos.biblioteca,
        tamanho: largura < 600 ? 36 : 46,
        legenda: resumoDaBiblioteca(c),
      );
      final campo = _CampoDeBusca(c);
      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 6, margem, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Colecoes(c),
                  if (largura < 820) ...[
                    titulo,
                    const SizedBox(height: 10),
                    campo,
                  ] else
                    Row(
                      children: [
                        Expanded(child: titulo),
                        SizedBox(width: 380, child: campo),
                      ],
                    ),
                  _Filtros(c, naSerie: false),
                ],
              ),
            ),
          ),
          if (achados.vazio)
            SliverPadding(
              padding: const EdgeInsets.all(24),
              sliver: SliverToBoxAdapter(
                child: _Pensamento(
                  buscando
                      ? tr('Hmm... nada com "{0}".', [c.busca.text.trim()])
                      : tr('Nada neste filtro, por enquanto...'),
                ),
              ),
            )
          else if (achados.semFiltro)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margem, 8, margem + 4, 24),
              sliver: _Mosaico(c, [
                for (final e in achados.series) e.key,
              ], largura - margem * 2),
            )
          else ...[
            for (final e in achados.series)
              if (achados.soltas.isEmpty || buscando)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(margem, 10, margem + 4, 4),
                  sliver: SliverToBoxAdapter(
                    child: SizedBox(
                      height: _capaDaFileira(c, largura) * 1.5 + 132,
                      child: _QuadroDaSerie(
                        c,
                        e.key,
                        indice: c.series.keys.toList().indexOf(e.key),
                        cantos: _Cantos.torto(e.key.length, 8),
                        capa: _capaDaFileira(c, largura),
                        empilhado: largura < 600,
                      ),
                    ),
                  ),
                ),
            if (achados.soltas.isNotEmpty) ...[
              SliverPadding(
                padding: EdgeInsets.fromLTRB(margem, 18, margem, 4),
                sliver: SliverToBoxAdapter(
                  child: _Cabecalho(Textos.edicoes, tamanho: 28),
                ),
              ),
              _Grade(
                c,
                margem: margem,
                quantas: achados.soltas.length,
                serie: true,
                obra: (i) => achados.soltas[i],
              ),
            ],
          ],
        ],
      );
    },
  );
}

/// A busca é um balão onde se escreve.
class _CampoDeBusca extends StatelessWidget {
  const _CampoDeBusca(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 8, 14),
      child: CustomPaint(
        painter: _PintaBalao(
          cor: cores.surfaceContainer,
          tinta: cores.outline,
          rabicho: _Rabicho.baixoEsquerda,
        ),
        child: TextField(
          controller: c.busca,
          focusNode: c.focoDaBusca,
          onChanged: (_) => c.buscar(),
          textInputAction: TextInputAction.search,
          style: _fala(17, cor: cores.onSurface),
          decoration: InputDecoration(
            hintText: tr('Qual você procura?'),
            hintStyle: _fala(17, cor: cores.onSurfaceVariant),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.fromLTRB(26, 14, 8, 14),
            suffixIcon: c.busca.text.isEmpty
                ? null
                : IconButton(
                    tooltip: tr('Limpar busca'),
                    onPressed: c.limparBusca,
                    icon: const IconeNovo(Glifo.limpar, tamanho: 22),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros(this.c, {required this.naSerie});

  final Controle c;
  final bool naSerie;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(4, 0, 12, 6),
    child: Row(
      spacing: 10,
      children: [
        for (final (i, f) in Filtro.values.indexed)
          _Etiqueta(
            f.nome,
            () => c.filtrar(f),
            ativa: c.filtro == f,
            indice: i,
          ),
        _Etiqueta(
          '${Textos.ordenar}: ${naSerie ? c.ordem.naSerie : c.ordem.naBiblioteca}',
          () => unawaited(
            _folhaGibi(
              context,
              Textos.ordenar,
              c.acoesDeOrdem(naSerie: naSerie),
            ),
          ),
          glifo: Glifo.ordenar,
        ),
      ],
    ),
  );
}

/// Grade preguiçosa de capas apoiadas em prateleiras traçadas.
class _Grade extends StatelessWidget {
  const _Grade(
    this.c, {
    required this.margem,
    required this.quantas,
    required this.obra,
    this.faltando,
    this.serie = false,
  });

  final Controle c;
  final double margem;
  final int quantas;

  /// Nula: falta no acervo.
  final Obra? Function(int) obra;
  final String Function(int)? faltando;

  /// Mostra o nome da série embaixo (resultados de várias).
  final bool serie;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(margem, 10, margem, 24),
    sliver: SliverLayoutBuilder(
      builder: (context, limites) {
        final total = limites.crossAxisExtent;
        final alvo =
            (total < 560 ? 104.0 : 156.0) *
            c.aparencia.valor('capa').clamp(100, 230) /
            150;
        final colunas = math.max(2, (total / (alvo + 22)).round());
        final coluna = total / colunas;
        final extra = serie ? 72.0 : 56.0;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: colunas,
            mainAxisExtent: (coluna - 22) * 1.52 + extra,
          ),
          itemCount: quantas,
          itemBuilder: (context, i) {
            final o = obra(i);
            return Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(11, 10, 11, 0),
                    child: o == null
                        ? _Falta(faltando!(i))
                        : _CapaGibi(c, o, lida: c.lida(o)),
                  ),
                ),
                // A prateleira: um traço grosso que emenda de célula em célula.
                Container(
                  height: 6,
                  margin: const EdgeInsets.only(top: 5),
                  color: Theme.of(context).brightness == Brightness.light
                      ? Gibi.tinta
                      : const Color(0xFF6B6078),
                ),
                SizedBox(
                  height: extra - 21,
                  child: o == null
                      ? null
                      : Column(
                          children: [
                            _Rotulo(c, o),
                            if (serie)
                              Text(
                                o.nome.serie,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _corpo(11.5),
                              ),
                          ],
                        ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}

/// A vaga de uma edição que não está no acervo: um quadro em branco.
class _Falta extends StatelessWidget {
  const _Falta(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.bottomCenter,
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: CustomPaint(
          painter: _PintaTracejado(cores.onSurfaceVariant),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FittedBox(
                child: Column(
                  children: [
                    Text('?', style: _titulo(44, cor: cores.onSurfaceVariant)),
                    Text(texto, style: _fala(14, cor: cores.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PintaTracejado extends CustomPainter {
  const _PintaTracejado(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size s) {
    final pincel = Paint()
      ..color = cor
      ..strokeWidth = 2.5;
    void lado(Offset a, Offset b) {
      final total = (b - a).distance;
      final d = (b - a) / total;
      for (var x = 0.0; x < total; x += 14) {
        canvas.drawLine(a + d * x, a + d * math.min(x + 8, total), pincel);
      }
    }

    lado(Offset.zero, Offset(s.width, 0));
    lado(Offset(s.width, 0), Offset(s.width, s.height));
    lado(Offset(s.width, s.height), Offset(0, s.height));
    lado(Offset(0, s.height), Offset.zero);
  }

  @override
  bool shouldRepaint(_PintaTracejado a) => a.cor != cor;
}

// Série.

class _Serie extends StatelessWidget {
  const _Serie(this.c, this.nome);

  final Controle c;
  final String nome;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limites) {
      final largura = limites.maxWidth;
      final margem = _margem(largura);
      final edicoes = c.series[nome] ?? const <Obra>[];
      if (edicoes.isEmpty) return const SizedBox();
      final itens = itensDaSerie(c, nome, edicoes);
      final indice = c.series.keys.toList().indexOf(nome);
      final cor = _tons[math.max(0, indice) % _tons.length];
      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 14, margem + 4, 10),
            sliver: SliverToBoxAdapter(
              child: _Entrada(
                ordem: 0,
                child: _cabeca(context, edicoes, cor, largura),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: margem),
            sliver: SliverToBoxAdapter(child: _Filtros(c, naSerie: true)),
          ),
          if (itens.isEmpty)
            SliverPadding(
              padding: EdgeInsets.all(24),
              sliver: SliverToBoxAdapter(
                child: _Pensamento(tr('Nada neste filtro, por enquanto...')),
              ),
            )
          else
            _Grade(
              c,
              margem: margem,
              quantas: itens.length,
              obra: (i) => itens[i].obra,
              faltando: (i) => tr('Falta a {0}', [itens[i].numero ?? '']),
            ),
        ],
      );
    },
  );

  Widget _cabeca(
    BuildContext context,
    List<Obra> edicoes,
    Color cor,
    double largura,
  ) {
    final letraCor = cor == Gibi.amarelo ? Gibi.tinta : Gibi.creme;
    final proxima = c.continuar(edicoes);
    final largo = largura >= 640;
    final voltar = _Selo(null, tr('Voltar'), c.voltar);
    final opcoes = _Selo(
      Glifo.mais,
      Textos.maisOpcoes,
      () => unawaited(_folhaGibi(context, nome, c.acoesDaSerie(nome, edicoes))),
    );
    final texto = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            nome,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: _titulo(largo ? 40 : 28, cor: letraCor).copyWith(
              shadows: cor == Gibi.amarelo ? null : _relevo(Gibi.tinta, 4),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _Legenda(resumoDaSerie(c, edicoes), cor: Gibi.creme),
        const SizedBox(height: 10),
        FittedBox(child: _Trilha(c, edicoes)),
      ],
    );
    final ler = _Balao(
      proxima.nome.numero == null
          ? Textos.continuar
          : tr('{0} a {1}', [
              c.lida(proxima) ? tr('Reler') : Textos.continuar,
              proxima.nome.numero,
            ]),
      () => unawaited(_abrirEdicao(context, c, proxima, null)),
      cor: cor == Gibi.amarelo ? Gibi.creme : Gibi.amarelo,
      tamanho: 19,
    );
    return _Quadro(
      cor: cor,
      foco: const Alignment(.8, 0),
      cantos: const _Cantos(id: Offset(0, 14), ie: Offset(0, 2)),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: largo
          ? SizedBox(
              height: 270,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  voltar,
                  const SizedBox(width: 22),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(child: texto),
                        const SizedBox(height: 16),
                        ler,
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 250,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        RepaintBoundary(
                          child: CustomPaint(
                            painter: _PintaEstouro(
                              cor: cor == Gibi.vermelho
                                  ? Gibi.amarelo
                                  : Gibi.vermelho,
                              miolo: cor == Gibi.amarelo
                                  ? Gibi.creme
                                  : Gibi.amarelo,
                              tinta: Gibi.tinta,
                              pontas: 16,
                              semente: nome.length,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 38,
                            vertical: 8,
                          ),
                          child: _CapaGibi(
                            c,
                            proxima,
                            giro: .05,
                            alinha: Alignment.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  opcoes,
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [voltar, const Spacer(), opcoes]),
                const SizedBox(height: 14),
                texto,
                const SizedBox(height: 14),
                Center(child: ler),
              ],
            ),
    );
  }
}

// Vazio.

class _Vazio extends StatelessWidget {
  const _Vazio(this.c);

  final Controle c;

  Future<void> _primeira(BuildContext context, Direcao tipo) async {
    final sobre = Overlay.of(context, rootOverlay: true);
    final parado = _parado(context);
    await c.primeiraPasta(tipo);
    if (c.obras.isNotEmpty) _onomatopeia(sobre, tr('BUM!'), parado: parado);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limites) {
      final largura = limites.maxWidth, altura = limites.maxHeight;
      final margem = _margem(largura);
      final largo = largura >= 720 && altura >= 420;
      final livro = _Entrada(
        ordem: 0,
        child: _Quadro(
          cor: Gibi.azul,
          foco: Alignment.center,
          cantos: largo
              ? const _Cantos(id: Offset(50, 0))
              : const _Cantos(id: Offset(0, 24)),
          child: Center(
            child: LayoutBuilder(
              builder: (context, caixa) =>
                  _Marca(math.min(caixa.maxWidth, caixa.maxHeight)),
            ),
          ),
        ),
      );
      final fala = _Entrada(
        ordem: 1,
        child: _Quadro(
          cantos: largo
              ? const _Cantos(se: Offset(50, 0))
              : const _Cantos(sd: Offset(0, 24)),
          padding: EdgeInsets.fromLTRB(largo ? 64 : 18, 36, 18, 18),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _Pensamento(tr('Nenhum gibi por aqui ainda...')),
                  const SizedBox(height: 14),
                  Text(
                    Textos.semQuadrinhosFrase,
                    textAlign: TextAlign.center,
                    style: _corpo(14),
                  ),
                  const SizedBox(height: 18),
                  _Legenda(Textos.oQueGuardar),
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      for (final (d, cor) in [
                        (Direcao.ocidental, Gibi.vermelho),
                        (Direcao.manga, Gibi.amarelo),
                        (Direcao.webtoon, Gibi.creme),
                      ])
                        _Balao(
                          d.nome,
                          () => unawaited(_primeira(context, d)),
                          glifo: d.glifo,
                          cor: cor,
                          rabicho: _Rabicho.nenhum,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => unawaited(c.abrirArquivo()),
                    child: Text(Textos.abrirArquivo),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      return Padding(
        padding: EdgeInsets.fromLTRB(margem, margem, margem + 4, margem + 4),
        child: largo
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 6, child: livro),
                  const SizedBox(width: 2),
                  Expanded(flex: 5, child: fala),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 3, child: livro),
                  const SizedBox(height: 2),
                  Expanded(flex: 7, child: fala),
                ],
              ),
      );
    },
  );
}
