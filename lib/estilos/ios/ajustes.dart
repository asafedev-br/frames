part of 'ios.dart';

/// Configurações no formato dos Ajustes do iPhone: listas agrupadas.
class _AjustesIos extends StatelessWidget {
  const _AjustesIos(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final a = c.aparencia;
    final margem = _margemIos(context);
    Widget liga(String nome, String chave) => _Linha(
      titulo: nome,
      aoTocar: () => a.mudar(chave, !a.ligado(chave)),
      fim: CupertinoSwitch(
        value: a.ligado(chave),
        onChanged: (v) => a.mudar(chave, v),
      ),
    );
    Widget seta() =>
        Icon(CupertinoIcons.chevron_forward, size: 16, color: cores.outline);
    final grupos = <Widget>[
      if (c.acervo.bibliotecas.isEmpty)
        _Grupo(
          margem: 0,
          linhas: [
            _Linha(
              titulo: tr('Voltar'),
              cor: cores.primary,
              aoTocar: () => c.ir(Secao.lendo),
            ),
          ],
        ),
      _Grupo(
        margem: 0,
        linhas: [
          PerfilFlutuante(
            aparencia: a,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  AvatarDoPerfil(aparencia: a, tamanho: 58),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.texto('apelido'), style: letra(20, 700)),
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
                  seta(),
                ],
              ),
            ),
          ),
        ],
      ),
      // Aparência vem primeiro. A seção Idioma entrará logo depois dela.
      _Grupo(
        margem: 0,
        titulo: '${Textos.aparencia}: ${Textos.tema.toLowerCase()}',
        recuo: 74,
        linhas: [
          for (final j in Jeito.values)
            _Linha(
              antes: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CustomPaint(
                  size: const Size(44, 30),
                  painter: EsbocoDoTema(j, cores),
                ),
              ),
              titulo: j.nome,
              aoTocar: () => a.escolherTema(j),
              fim: Icon(
                CupertinoIcons.checkmark,
                size: 20,
                color: a.jeito == j ? cores.primary : Colors.transparent,
                semanticLabel: a.jeito == j ? tr('Em uso') : null,
              ),
            ),
        ],
      ),
      _Grupo(
        margem: 0,
        titulo: tr('Idioma'),
        linhas: [
          for (final (valor, nome) in idiomas)
            _Linha(
              titulo: tr(nome),
              aoTocar: () => a.mudar('idioma', valor),
              fim: Icon(
                CupertinoIcons.checkmark,
                size: 20,
                color: a.texto('idioma') == valor
                    ? cores.primary
                    : Colors.transparent,
                semanticLabel: a.texto('idioma') == valor ? tr('Em uso') : null,
              ),
            ),
        ],
      ),
      _Grupo(
        margem: 0,
        titulo: Textos.claroEscuro,
        linhas: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: CupertinoSlidingSegmentedControl<Brilho>(
                groupValue: a.brilho,
                onValueChanged: (b) => a.escolherBrilho(b!),
                children: {
                  for (final b in Brilho.values)
                    b: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Text(b.nome, maxLines: 1, softWrap: false),
                    ),
                },
              ),
            ),
          ),
        ],
      ),
      _Grupo(margem: 0, titulo: Textos.corDeDestaque, linhas: [_CoresIos(a)]),
      _Grupo(
        margem: 0,
        titulo: Textos.bibliotecas,
        recuo: 60,
        linhas: [
          if (c.acervo.bibliotecas.isNotEmpty)
            for (final b in <Biblioteca?>[null, ...c.acervo.bibliotecas])
              _Linha(
                antes: _Selo(
                  b == null ? CupertinoIcons.tray_2 : CupertinoIcons.folder,
                  HSLColor.fromAHSL(
                    1,
                    b?.direcao.matiz ?? 35,
                    .6,
                    .42,
                  ).toColor(),
                ),
                titulo: b?.nome ?? Textos.tudo,
                detalhe: contar(
                  c.acervo.obrasDe(b?.id).length,
                  tr('edição'),
                  tr('edições'),
                ),
                aoTocar: () => c.trocar(b?.id),
                fim: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (c.acervo.atual?.id == b?.id)
                      Icon(
                        CupertinoIcons.checkmark,
                        size: 20,
                        color: cores.primary,
                        semanticLabel: tr('Em uso'),
                      ),
                    if (b != null)
                      _botaoDaBarra(
                        tr('Opções de {0}', [b.nome]),
                        CupertinoIcons.ellipsis,
                        (botao) =>
                            _abrirAcoes(botao, b.nome, c.acoesDaBiblioteca(b)),
                      ),
                  ],
                ),
              ),
          _Linha(
            antes: const _Selo(CupertinoIcons.plus, Color(0xFF0066CC)),
            titulo: Textos.novaBiblioteca,
            fim: seta(),
            aoTocar: () => unawaited(c.editarBiblioteca(null)),
          ),
          _Linha(
            antes: const _Selo(
              CupertinoIcons.folder_badge_plus,
              Color(0xFF1F7A45),
            ),
            titulo: Textos.pastasEArquivos,
            fim: seta(),
            aoTocar: () => unawaited(
              _folhaDeAcoes(context, Textos.pastasEArquivos, c.acoesDePastas()),
            ),
          ),
        ],
      ),
      _Grupo(
        margem: 0,
        titulo: Textos.capasELeitura,
        linhas: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
            child: Row(
              children: [
                Text(tr('Tamanho das capas'), style: letra(16, 500)),
                const SizedBox(width: 12),
                Expanded(
                  child: CupertinoSlider(
                    value: a.valor('capa').clamp(100, 230),
                    min: 100,
                    max: 230,
                    activeColor: cores.primary,
                    onChanged: (v) => a.mudar('capa', v.roundToDouble()),
                  ),
                ),
              ],
            ),
          ),
          liga(tr('Mangá: inverter botões laterais do mouse'), 'inverterMouse'),
          liga(tr('Guardar o sentido por arquivo'), 'sentidoPorArquivo'),
        ],
      ),
      _Grupo(
        margem: 0,
        linhas: [
          if (a.podeDesfazer)
            _Linha(
              titulo: tr('Desfazer a última mudança'),
              cor: cores.primary,
              aoTocar: a.desfazer,
            ),
          _Linha(
            titulo: tr('Voltar ao original'),
            cor: cores.primary,
            aoTocar: a.restaurar,
          ),
          _Linha(
            titulo: tr('Procurar atualização'),
            cor: cores.primary,
            aoTocar: () => unawaited(procurarAtualizacao(context)),
          ),
          _Linha(
            titulo: Textos.apoiar,
            cor: cores.primary,
            aoTocar: () => unawaited(apoiar()),
          ),
        ],
      ),
    ];
    return _PaginaIos(
      titulo: Textos.configuracoes,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(margem, 0, margem, 0),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: grupos,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// As cores de destaque em círculos.
class _CoresIos extends StatelessWidget {
  const _CoresIos(this.a);

  final Aparencia a;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (nome, cor, escolhida, aoTocar)
            in <(String, Color, bool, VoidCallback)>[
              (
                Textos.corDoSistema,
                a.corDoSistema ?? const Color(0xFF8E8E93),
                a.corVemDoSistema,
                a.usarCorDoSistema,
              ),
              (
                Textos.corDoTema,
                temaIos(
                  escuro: Theme.of(context).brightness == Brightness.dark,
                  preto: false,
                  semente: null,
                  estilo: const Estilo(),
                ).colorScheme.primary,
                a.corDoFrames,
                a.usarCorDoFrames,
              ),
              for (final (nome, cor) in coresProntas().skip(1))
                (nome, cor, a.corEscolhida == cor, () => a.usarCor(cor)),
            ])
          Semantics(
            button: true,
            selected: escolhida,
            label: nome,
            child: Tooltip(
              message: nome,
              child: GestureDetector(
                onTap: aoTocar,
                child: Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: escolhida ? cor : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cor,
                    ),
                    child: nome == Textos.corDoSistema
                        ? Icon(
                            CupertinoIcons.device_laptop,
                            size: 18,
                            color: textoSobre(cor),
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
