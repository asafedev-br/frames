part of 'pixel.dart';

/// Configurações em Material 3: cartões de tema, botão segmentado, amostras
/// de cor e listas em blocos.
class _AjustesPixel extends StatelessWidget {
  const _AjustesPixel(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final a = c.aparencia;
    final margem = _margemPixel(context);
    Widget grupo(String nome) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 26, 8, 10),
      child: Semantics(
        header: true,
        child: Text(nome, style: letra(14, 700).copyWith(color: cores.primary)),
      ),
    );
    Widget liga(int i, int total, String nome, String chave) => _Bloco(
      i: i,
      total: total,
      titulo: nome,
      aoTocar: () => a.mudar(chave, !a.ligado(chave)),
      fim: Switch(value: a.ligado(chave), onChanged: (v) => a.mudar(chave, v)),
    );
    final bibliotecas = <Biblioteca?>[
      if (c.acervo.bibliotecas.isNotEmpty) ...[null, ...c.acervo.bibliotecas],
    ];
    final total = bibliotecas.length + 2;
    final filhos = <Widget>[
      if (c.acervo.bibliotecas.isEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => c.ir(Secao.lendo),
            icon: const Icon(Icons.arrow_back_rounded),
            label: Text(tr('Voltar')),
          ),
        ),
      PerfilFlutuante(
        aparencia: a,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              AvatarDoPerfil(aparencia: a, tamanho: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.texto('apelido'), style: letra(22, 600)),
                    Text(
                      tr('{0}: nome e foto', [Textos.perfil]),
                      style: letra(
                        13,
                        450,
                      ).copyWith(color: cores.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.edit_outlined),
            ],
          ),
        ),
      ),
      // Aparência vem primeiro. A seção Idioma entrará logo depois dela.
      grupo('${Textos.aparencia}: ${Textos.tema.toLowerCase()}'),
      LayoutBuilder(
        builder: (context, limites) {
          final colunas = limites.maxWidth >= 560 ? 4 : 2;
          final largura = (limites.maxWidth - 8 * (colunas - 1)) / colunas;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final j in Jeito.values)
                SizedBox(
                  width: largura.floorToDouble(),
                  child: _CartaoDeTema(a, j),
                ),
            ],
          );
        },
      ),
      grupo(tr('Idioma')),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (valor, nome) in idiomas)
            ChoiceChip(
              label: Text(tr(nome)),
              selected: a.texto('idioma') == valor,
              onSelected: (_) => a.mudar('idioma', valor),
            ),
        ],
      ),
      grupo(Textos.claroEscuro),
      SegmentedButton<Brilho>(
        expandedInsets: EdgeInsets.zero,
        showSelectedIcon: false,
        segments: [
          for (final b in Brilho.values)
            ButtonSegment(
              value: b,
              label: Text(b.nome, maxLines: 1, softWrap: false),
            ),
        ],
        selected: {a.brilho},
        onSelectionChanged: (s) => a.escolherBrilho(s.single),
      ),
      grupo(Textos.corDeDestaque),
      _CoresPixel(a),
      grupo(Textos.bibliotecas),
      for (final (i, b) in bibliotecas.indexed)
        _Bloco(
          i: i,
          total: total,
          cor: c.acervo.atual?.id == b?.id ? cores.secondaryContainer : null,
          antes: Icon(b == null ? Icons.apps_rounded : Icons.folder_outlined),
          titulo: b?.nome ?? Textos.tudo,
          detalhe: contar(
            c.acervo.obrasDe(b?.id).length,
            tr('edição'),
            tr('edições'),
          ),
          aoTocar: () => c.trocar(b?.id),
          fim: b == null
              ? null
              : IconButton(
                  tooltip: tr('Opções de {0}', [b.nome]),
                  icon: const Icon(Icons.more_vert_rounded),
                  onPressed: () => unawaited(
                    _folhaPixel(context, b.nome, c.acoesDaBiblioteca(b)),
                  ),
                ),
        ),
      _Bloco(
        i: bibliotecas.length,
        total: total,
        antes: const Icon(Icons.add_rounded),
        titulo: Textos.novaBiblioteca,
        aoTocar: () => unawaited(c.editarBiblioteca(null)),
      ),
      _Bloco(
        i: total - 1,
        total: total,
        antes: const Icon(Icons.folder_open_rounded),
        titulo: Textos.pastasEArquivos,
        aoTocar: () => unawaited(
          _folhaPixel(context, Textos.pastasEArquivos, c.acoesDePastas()),
        ),
      ),
      grupo(Textos.capasELeitura),
      _Bloco(
        i: 0,
        total: 3,
        titulo: tr('Tamanho das capas'),
        embaixo: Slider(
          value: a.valor('capa').clamp(100, 230),
          min: 100,
          max: 230,
          onChanged: (v) => a.mudar('capa', v.roundToDouble()),
        ),
      ),
      liga(
        1,
        3,
        tr('Mangá: inverter botões laterais do mouse'),
        'inverterMouse',
      ),
      liga(2, 3, tr('Guardar o sentido por arquivo'), 'sentidoPorArquivo'),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (a.podeDesfazer)
            FilledButton.tonal(
              onPressed: a.desfazer,
              child: Text(tr('Desfazer')),
            ),
          OutlinedButton(
            onPressed: a.restaurar,
            child: Text(tr('Voltar ao original')),
          ),
          TextButton(
            onPressed: () => unawaited(procurarAtualizacao(context)),
            child: Text(tr('Procurar atualização')),
          ),
          TextButton(
            onPressed: () => unawaited(apoiar()),
            child: Text(Textos.apoiar),
          ),
        ],
      ),
    ];
    return _TelaPixel(
      chave: 'ajustes',
      slivers: [
        _barraGrande(context, Textos.configuracoes),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: margem),
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: filhos,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CartaoDeTema extends StatelessWidget {
  const _CartaoDeTema(this.a, this.jeito);

  final Aparencia a;
  final Jeito jeito;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final ativo = a.jeito == jeito;
    final raio = BorderRadius.circular(ativo ? 28 : 16);
    return Semantics(
      button: true,
      selected: ativo,
      child: Material(
        color: ativo ? cores.primaryContainer : cores.surfaceContainerHigh,
        borderRadius: raio,
        child: InkWell(
          borderRadius: raio,
          onTap: () => a.escolherTema(jeito),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 1.6,
                    child: CustomPaint(painter: EsbocoDoTema(jeito, cores)),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  jeito.nome,
                  style: letra(13.5, ativo ? 750 : 550).copyWith(
                    color: ativo ? cores.onPrimaryContainer : cores.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Amostras partidas em três tons, como o seletor de cores do Android.
class _CoresPixel extends StatelessWidget {
  const _CoresPixel(this.a);

  final Aparencia a;

  @override
  Widget build(BuildContext context) {
    final brilho = Theme.of(context).brightness;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (nome, semente, escolhida, aoTocar)
            in <(String, Color?, bool, VoidCallback)>[
              (
                Textos.corDoSistema,
                a.corDoSistema,
                a.corVemDoSistema,
                a.usarCorDoSistema,
              ),
              (Textos.corDoTema, null, a.corDoFrames, a.usarCorDoFrames),
              for (final (nome, cor) in coresProntas())
                (nome, cor, a.corEscolhida == cor, () => a.usarCor(cor)),
            ])
          Semantics(
            button: true,
            selected: escolhida,
            label: nome,
            child: Tooltip(
              message: nome,
              child: InkResponse(
                onTap: aoTocar,
                child: CustomPaint(
                  size: const Size.square(52),
                  painter: _Amostra(coresPixel(semente, brilho), escolhida),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Amostra extends CustomPainter {
  _Amostra(this.cores, this.escolhida);

  final ColorScheme cores;
  final bool escolhida;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas
      ..save()
      ..clipPath(Path()..addOval(r.deflate(escolhida ? 5 : 1)))
      ..drawRect(r, Paint()..color = cores.primary)
      ..drawRect(
        Rect.fromLTRB(0, s.height / 2, s.width / 2, s.height),
        Paint()..color = cores.primaryContainer,
      )
      ..drawRect(
        Rect.fromLTRB(s.width / 2, s.height / 2, s.width, s.height),
        Paint()..color = cores.tertiaryContainer,
      )
      ..restore();
    if (escolhida) {
      canvas.drawOval(
        r.deflate(1.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = cores.onSurface,
      );
    }
  }

  @override
  bool shouldRepaint(_Amostra a) =>
      a.cores != cores || a.escolhida != escolhida;
}
