part of 'quadrinhos.dart';

/// Os lugares do menu; cada um tem sua cor, na lombada e no marcador.
enum _Lugar {
  inicio('Início', Gibi.vermelhoFundo),
  biblioteca('Biblioteca', Gibi.azul),
  buscar('Buscar', Gibi.amarelo),
  ajustes('Configurações', Gibi.roxo);

  const _Lugar(this._nome, this.cor);
  final String _nome;
  String get nome => tr(_nome);
  final Color cor;
}

class _Casca extends StatefulWidget {
  const _Casca(this.c, this.tela);

  final Controle c;
  final Size tela;

  @override
  State<_Casca> createState() => _CascaState();
}

class _CascaState extends State<_Casca> {
  Controle get c => widget.c;

  @override
  void initState() {
    super.initState();
    unawaited(_prefs.carregar());
  }

  Widget _raiz(BuildContext context) {
    const estilo = EstiloQuadrinhos();
    if (c.secao == Secao.ajustes) return estilo.ajustes(context, c);
    if (c.acervo.bibliotecas.isEmpty) return estilo.vazio(context, c);
    if (c.obras.isEmpty) return _SemNada(c);
    return switch (c.secao) {
      Secao.lendo => estilo.inicio(context, c),
      _ => estilo.biblioteca(context, c),
    };
  }

  _Lugar get _lugar {
    if (c.secao == Secao.ajustes) return _Lugar.ajustes;
    if (c.secao == Secao.lendo) return _Lugar.inicio;
    return c.focoDaBusca.hasFocus || c.busca.text.isNotEmpty
        ? _Lugar.buscar
        : _Lugar.biblioteca;
  }

  void _ir(_Lugar l) {
    switch (l) {
      case _Lugar.inicio:
        c.ir(Secao.lendo);
      case _Lugar.biblioteca:
        c.focoDaBusca.unfocus();
        c.ir(Secao.biblioteca);
      case _Lugar.buscar:
        c.buscar();
      case _Lugar.ajustes:
        c.ir(Secao.ajustes);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _prefs,
    builder: (context, _) {
      final cores = Theme.of(context).colorScheme;
      final tela = widget.tela;
      final deLado =
          telaLarga(tela) || (tela.width >= 600 && tela.width > tela.height);
      final lugares = [
        for (final l in _Lugar.values)
          if (l != _Lugar.buscar || c.obras.isNotEmpty) l,
      ];
      final ordem = c.secao == Secao.ajustes
          ? 3
          : c.secao == Secao.lendo
          ? 0
          : 1;
      final conteudo = Pilha(
        c: c,
        // O corte já leva o papel junto: nada é pintado duas vezes.
        raiz: _CorteDeCalha(
          chave: '${c.acervo.bibliotecas.isEmpty} $ordem',
          ordem: ordem,
          child: _Palco(child: Builder(builder: _raiz)),
        ),
        serie: (nome) => _Fundo(child: _Palco(child: _Serie(c, nome))),
        pagina: (chave, tela) => _PaginaCortada(key: chave, child: tela),
      );
      Widget menu(Widget Function(_Lugar atual) feito) => ListenableBuilder(
        listenable: Listenable.merge([c.focoDaBusca, c.busca]),
        builder: (context, _) => feito(_lugar),
      );
      return Scaffold(
        body: SafeArea(
          bottom: !deLado,
          child: deLado
              ? Row(
                  children: [
                    menu(
                      (atual) => _Lombadas(
                        c: c,
                        lugares: lugares,
                        atual: atual,
                        ir: _ir,
                        baixa: tela.height < 560,
                      ),
                    ),
                    Expanded(child: conteudo),
                  ],
                )
              : conteudo,
        ),
        bottomNavigationBar: deLado
            ? null
            : ColoredBox(
                color: cores.surface,
                child: SafeArea(
                  top: false,
                  child: menu(
                    (atual) =>
                        _Marcadores(lugares: lugares, atual: atual, ir: _ir),
                  ),
                ),
              ),
      );
    },
  );
}

/// O papel da página, com a retícula. Pintado uma vez.
class _Fundo extends StatelessWidget {
  const _Fundo({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            isComplex: true,
            painter: _PintaPapel(
              cores.surface,
              !_prefs.reticula
                  ? null
                  : cores.brightness == Brightness.light
                  ? const Color(0x17A8660A)
                  : const Color(0x12FFF6E2),
              _densidade(context),
            ),
          ),
        ),
        Material(type: MaterialType.transparency, child: child),
      ],
    );
  }
}

class _PintaPapel extends CustomPainter {
  const _PintaPapel(this.cor, this.pontos, this.densidade);

  final Color cor;
  final Color? pontos;
  final double densidade;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..color = cor);
    final p = pontos == null ? null : _Reticula.pincel(pontos!, densidade);
    if (p != null) canvas.drawRect(r, p);
  }

  @override
  bool shouldRepaint(_PintaPapel a) =>
      a.cor != cor || a.pontos != pontos || a.densidade != densidade;
}

/// Computador e telefone deitado: a estante. Cada lugar é uma lombada; a de
/// agora sai da fila, com a fita de marcar página.
class _Lombadas extends StatelessWidget {
  const _Lombadas({
    required this.c,
    required this.lugares,
    required this.atual,
    required this.ir,
    required this.baixa,
  });

  final Controle c;
  final List<_Lugar> lugares;
  final _Lugar atual;
  final ValueChanged<_Lugar> ir;
  final bool baixa;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    // Alturas e grossuras de livros diferentes.
    const alturas = [0.82, 1.0, .72, .96];
    const larguras = [60.0, 70.0, 56.0, 62.0];
    return SizedBox(
      width: 106,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!baixa)
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: _Marca(80),
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, caixa) {
                final teto = math.min(
                  168.0,
                  (caixa.maxHeight - 8) / lugares.length - (baixa ? 3 : 8),
                );
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final l in lugares)
                      Padding(
                        padding: EdgeInsets.only(bottom: baixa ? 3 : 8),
                        child: _Lombada(
                          l,
                          ativa: l == atual,
                          altura: math.max(
                            44,
                            teto * (baixa ? 1 : alturas[l.index]),
                          ),
                          largura: larguras[l.index],
                          deitada: baixa,
                          aoTocar: () => ir(l),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          // A tábua da estante.
          Container(
            height: 10,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: cores.tertiary,
              border: Border.all(color: cores.outline, width: 2.5),
              boxShadow: [
                BoxShadow(color: cores.outline, offset: const Offset(2, 3)),
              ],
            ),
          ),
          if (!baixa)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 14, 14, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (c.acervo.bibliotecas.isNotEmpty)
                    _Selo(
                      Glifo.pasta,
                      Textos.pastasEArquivos,
                      () => unawaited(
                        _folhaGibi(
                          context,
                          Textos.pastasEArquivos,
                          c.acoesDePastas(),
                        ),
                      ),
                      lado: 40,
                    )
                  else
                    const SizedBox(width: 40),
                  PerfilFlutuante(
                    aparencia: c.aparencia,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: _Retrato(c.aparencia, 36),
                    ),
                  ),
                ],
              ),
            )
          else
            const SizedBox(height: 6),
        ],
      ),
    );
  }
}

/// O avatar do perfil, com nanquim em volta.
class _Retrato extends StatelessWidget {
  const _Retrato(this.a, this.lado);

  final Aparencia a;
  final double lado;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: _traco(context), width: 2.5),
    ),
    child: AvatarDoPerfil(aparencia: a, tamanho: lado),
  );
}

class _Lombada extends StatelessWidget {
  const _Lombada(
    this.lugar, {
    required this.ativa,
    required this.altura,
    required this.largura,
    required this.aoTocar,
    this.deitada = false,
  });

  final _Lugar lugar;
  final bool ativa, deitada;
  final double altura, largura;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final fundo = lugar.cor;
    final letraCor = textoSobre(fundo);
    // Lombada curta demais para o nome de pé: o nome vai deitado.
    final dePe = !deitada && altura >= 108;
    final nome = Text(
      lugar.nome,
      maxLines: 1,
      style: _titulo(17, cor: letraCor),
    );
    return _Toque(
      aoTocar: aoTocar,
      marcado: ativa,
      cresce: 1,
      child: AnimatedContainer(
        duration: _parado(context)
            ? Duration.zero
            : const Duration(milliseconds: 420),
        curve: _pula,
        width: (dePe ? largura : 86) + (ativa ? 30 : 2),
        height: altura,
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(7),
          ),
          border: Border.all(color: cores.outline, width: 3),
          boxShadow: [
            BoxShadow(color: cores.outline, offset: const Offset(3, 4)),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Frisos da lombada.
            if (dePe)
              for (final (topo, h) in const [(true, 9.0), (false, 16.0)])
                Positioned(
                  left: 0,
                  right: 0,
                  top: topo ? h : null,
                  bottom: topo ? null : h,
                  height: 5,
                  child: ColoredBox(color: letraCor.withValues(alpha: .85)),
                ),
            Positioned.fill(
              child: Padding(
                padding: dePe
                    ? const EdgeInsets.symmetric(vertical: 26, horizontal: 4)
                    : const EdgeInsets.symmetric(horizontal: 6),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: dePe
                        ? RotatedBox(quarterTurns: 3, child: nome)
                        : nome,
                  ),
                ),
              ),
            ),
            if (ativa)
              Positioned(
                right: 8,
                top: -3,
                child: CustomPaint(
                  size: Size(13, math.min(34, altura * .4)),
                  painter: _PintaFita(
                    lugar == _Lugar.inicio ? Gibi.amarelo : Gibi.vermelho,
                    cores.outline,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PintaFita extends CustomPainter {
  const _PintaFita(this.cor, this.tinta);

  final Color cor, tinta;

  @override
  void paint(Canvas canvas, Size s) {
    final fita = Path()
      ..lineTo(s.width, 0)
      ..lineTo(s.width, s.height)
      ..lineTo(s.width / 2, s.height - 7)
      ..lineTo(0, s.height)
      ..close();
    canvas
      ..drawPath(fita, Paint()..color = cor)
      ..drawPath(
        fita,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = tinta,
      );
  }

  @override
  bool shouldRepaint(_PintaFita a) => a.cor != cor;
}

/// Telefone em pé: marcadores de página saindo da borda de baixo do gibi. O
/// de agora é puxado para cima.
class _Marcadores extends StatelessWidget {
  const _Marcadores({
    required this.lugares,
    required this.atual,
    required this.ir,
  });

  final List<_Lugar> lugares;
  final _Lugar atual;
  final ValueChanged<_Lugar> ir;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Container(
      height: 76,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: cores.outline, width: 3)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in lugares)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: _Toque(
                  aoTocar: () => ir(l),
                  marcado: l == atual,
                  cresce: 1,
                  aro: false,
                  builder: (context, foco, _) => AnimatedContainer(
                    duration: _parado(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 420),
                    curve: _pula,
                    height: l == atual ? 68 : 50,
                    child: CustomPaint(
                      painter: _PintaFita(
                        l.cor,
                        foco ? cores.primary : cores.outline,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l.nome,
                              style: _titulo(
                                l == atual ? 15 : 13,
                                cor: textoSobre(l.cor),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: const SizedBox(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A marca desenhada.
class _Marca extends StatelessWidget {
  const _Marca(this.lado);

  final double lado;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(lado),
          painter: const _PintaMarca(),
        ),
      ),
    ),
  );
}
