part of 'quadrinhos.dart';

/// Escolhas que só este tema tem. Guardadas à parte, valem na hora.
class _Prefs extends ChangeNotifier {
  bool reduzido = false;
  bool onomatopeias = true;
  bool abrirRapido = false;
  bool reticula = true;
  Future<void>? _carga;

  Future<void> carregar() => _carga ??= () async {
    final g = await SharedPreferences.getInstance();
    reduzido = g.getBool('gibi_reduzido') ?? false;
    onomatopeias = g.getBool('gibi_onomatopeias') ?? true;
    abrirRapido = g.getBool('gibi_abrir_rapido') ?? false;
    reticula = g.getBool('gibi_reticula') ?? true;
    notifyListeners();
  }();

  void mudar(String chave, bool v) {
    switch (chave) {
      case 'gibi_reduzido':
        reduzido = v;
      case 'gibi_onomatopeias':
        onomatopeias = v;
      case 'gibi_abrir_rapido':
        abrirRapido = v;
      case 'gibi_reticula':
        reticula = v;
    }
    notifyListeners();
    unawaited(SharedPreferences.getInstance().then((g) => g.setBool(chave, v)));
  }
}

final _prefs = _Prefs();

/// Configurações: a página de quadros com as escolhas.
class _Ajustes extends StatelessWidget {
  const _Ajustes(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limites) {
      final largura = limites.maxWidth;
      final margem = _margem(largura);
      final a = c.aparencia;
      final cores = Theme.of(context).colorScheme;
      final colunas = largura >= 900 ? 2 : 1;
      var n = 0;
      Widget quadro(String titulo, List<Widget> filhos, {Color? cor}) {
        final i = n++;
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: _Entrada(
            ordem: i,
            child: _Quadro(
              cor: cor,
              cantos: _Cantos.torto(i + 5, 7),
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    titulo,
                    style: _titulo(
                      22,
                      cor: cor == null ? null : textoSobre(cor),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...filhos,
                ],
              ),
            ),
          ),
        );
      }

      Widget escolhas(List<(String, bool, VoidCallback)> itens) => Wrap(
        spacing: 10,
        runSpacing: 4,
        children: [
          for (final (i, (nome, ativa, fazer)) in itens.indexed)
            _Etiqueta(nome, fazer, ativa: ativa, indice: i),
        ],
      );

      Widget linha(String nome, Widget opcoes) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text(nome, style: _fala(16)),
            opcoes,
          ],
        ),
      );

      Widget liga(
        String nome,
        bool valor,
        String chave,
        String sim,
        String nao,
      ) => linha(
        nome,
        escolhas([
          (sim, valor, () => _prefs.mudar(chave, true)),
          (nao, !valor, () => _prefs.mudar(chave, false)),
        ]),
      );

      Widget doApp(String nome, String chave) => linha(
        nome,
        escolhas([
          (tr('Sim'), a.ligado(chave), () => a.mudar(chave, true)),
          (tr('Não'), !a.ligado(chave), () => a.mudar(chave, false)),
        ]),
      );

      final tema = quadro(Textos.tema, [
        LayoutBuilder(
          builder: (context, caixa) {
            final por = caixa.maxWidth >= 440 ? 4 : 2;
            final w = (caixa.maxWidth - 12 * (por - 1)) / por;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final j in Jeito.values)
                  SizedBox(
                    width: w.floorToDouble(),
                    child: _CartaoDoTema(a, j),
                  ),
              ],
            );
          },
        ),
      ]);
      final visual = quadro(Textos.claroEscuro, [
        escolhas([
          for (final b in Brilho.values)
            (b.nome, a.brilho == b, () => a.escolherBrilho(b)),
        ]),
        const SizedBox(height: 14),
        Text(tr('Idioma'), style: _titulo(17)),
        const SizedBox(height: 8),
        escolhas([
          for (final (valor, nome) in idiomas)
            (
              tr(nome),
              a.texto('idioma') == valor,
              () => a.mudar('idioma', valor),
            ),
        ]),
        const SizedBox(height: 14),
        Text(Textos.corDeDestaque, style: _titulo(17)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (nome, cor, ativa, fazer)
                in <(String, Color, bool, VoidCallback)>[
                  (
                    Textos.corDoTema,
                    Gibi.amarelo,
                    a.corEscolhida == null,
                    a.usarCorDoFrames,
                  ),
                  for (final (nome, cor) in destaquesProntos)
                    if (nome != tr('Amarelo'))
                      (nome, cor, a.corEscolhida == cor, () => a.usarCor(cor)),
                ])
              Tooltip(
                message: nome,
                child: _Toque(
                  rotulo: nome,
                  marcado: ativa,
                  aoTocar: fazer,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: cores.outline,
                        width: ativa ? 6 : 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: cores.outline,
                          offset: const Offset(2, 3),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ]);
      final movimento = quadro(tr('Movimento'), [
        linha(
          tr('Intensidade'),
          escolhas([
            (
              tr('Cheio'),
              !_prefs.reduzido,
              () => _prefs.mudar('gibi_reduzido', false),
            ),
            (
              tr('Reduzido'),
              _prefs.reduzido,
              () => _prefs.mudar('gibi_reduzido', true),
            ),
          ]),
        ),
        liga(
          tr('Onomatopeias'),
          _prefs.onomatopeias,
          'gibi_onomatopeias',
          tr('Sim'),
          tr('Não'),
        ),
        liga(
          tr('Abrir edição'),
          _prefs.abrirRapido,
          'gibi_abrir_rapido',
          tr('Rápida'),
          tr('Capa abre'),
        ),
        liga(
          tr('Retícula'),
          _prefs.reticula,
          'gibi_reticula',
          tr('Com'),
          tr('Sem'),
        ),
      ]);
      final capas = quadro(Textos.capasELeitura, [
        linha(
          tr('Capas'),
          escolhas([
            for (final (nome, v) in [
              (tr('Menores'), 125.0),
              (tr('Médias'), 150.0),
              (tr('Maiores'), 185.0),
            ])
              (
                nome,
                (a.valor('capa') - v).abs() < 13,
                () => a.mudar('capa', v),
              ),
          ]),
        ),
        doApp(tr('Mangá: inverter botões laterais do mouse'), 'inverterMouse'),
        doApp(tr('Guardar o sentido por arquivo'), 'sentidoPorArquivo'),
      ]);
      final bibliotecas = quadro(Textos.bibliotecas, [
        for (final b in c.acervo.bibliotecas)
          _Linha(
            Acao(
              b.direcao.glifo,
              b.nome,
              () {},
              detalhe: contar(
                c.acervo.obrasDe(b.id).length,
                tr('edição'),
                tr('edições'),
              ),
              marcada: c.acervo.atual?.id == b.id,
            ),
            () => unawaited(
              _folhaGibi(context, b.nome, [
                Acao(
                  Glifo.ler,
                  tr('Mostrar esta biblioteca'),
                  () => c.trocar(b.id),
                ),
                ...c.acoesDaBiblioteca(b),
              ]),
            ),
          ),
        _Linha(
          Acao(Glifo.adicionar, Textos.novaBiblioteca, () {}),
          () => unawaited(c.editarBiblioteca(null)),
        ),
        _Linha(
          Acao(Glifo.pasta, Textos.pastasEArquivos, () {}),
          () => unawaited(
            _folhaGibi(context, Textos.pastasEArquivos, c.acoesDePastas()),
          ),
        ),
      ]);
      final rever = quadro(tr('Rever as animações'), [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          children: [
            _Balao(
              tr('BUM!'),
              () => _onomatopeia(
                Overlay.of(context, rootOverlay: true),
                tr('BUM!'),
                parado: _parado(context),
              ),
              rabicho: _Rabicho.nenhum,
              cor: Gibi.creme,
            ),
            if (c.obras.isNotEmpty)
              _Balao(
                tr('FIM!'),
                () => _fimDeEdicao(
                  Overlay.of(context, rootOverlay: true),
                  c,
                  c.destaque,
                  parado: _parado(context),
                ),
                rabicho: _Rabicho.nenhum,
                cor: Gibi.creme,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            if (a.podeDesfazer)
              TextButton(onPressed: a.desfazer, child: Text(tr('Desfazer'))),
            TextButton(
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
      ], cor: Gibi.amarelo);
      final esquerda = [tema, visual, rever];
      final direita = [movimento, capas, bibliotecas];
      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 14, margem + 4, 24),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (c.acervo.bibliotecas.isEmpty) ...[
                        _Selo(null, tr('Voltar'), () => c.ir(Secao.lendo)),
                        const SizedBox(width: 14),
                      ],
                      Expanded(
                        child: _Cabecalho(
                          Textos.configuracoes,
                          tamanho: largura < 600 ? 30 : 44,
                        ),
                      ),
                      PerfilFlutuante(
                        aparencia: a,
                        child: Semantics(
                          label: tr('{0}: nome e foto', [Textos.perfil]),
                          child: _Retrato(a, 52),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (colunas == 2)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Column(children: esquerda)),
                        const SizedBox(width: 18),
                        Expanded(child: Column(children: direita)),
                      ],
                    )
                  else ...[
                    ...esquerda.take(2),
                    ...direita,
                    esquerda.last,
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _CartaoDoTema extends StatelessWidget {
  const _CartaoDoTema(this.a, this.jeito);

  final Aparencia a;
  final Jeito jeito;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final ativo = a.jeito == jeito;
    return _Toque(
      marcado: ativo,
      aoTocar: () => a.escolherTema(jeito),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: ativo ? cores.tertiary : cores.surface,
          border: Border.all(color: cores.outline, width: ativo ? 3.5 : 2),
          boxShadow: [
            BoxShadow(color: cores.outline, offset: const Offset(3, 4)),
          ],
        ),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1.6,
              child: CustomPaint(painter: EsbocoDoTema(jeito, cores)),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                jeito.nome,
                style: _fala(
                  14,
                  cor: ativo ? cores.onTertiary : cores.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
