import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../apoio.dart';
import '../atualizacao.dart';
import '../aparencia.dart';
import '../biblioteca/icones.dart';
import '../estilos/quadrinhos/cores_quadrinhos.dart';
import '../estilos/textos.dart';
import '../tema.dart';

/// As Configurações do Frames (e do Quadrinhos): moram ao lado do app (folha
/// no telefone), o próprio app é a prévia e cada toque vale na hora. iOS e
/// Pixel Style têm a tela deles.
class PainelAparencia extends StatefulWidget {
  const PainelAparencia({
    super.key,
    required this.aparencia,
    required this.aoFechar,
    this.folha = false,
  });

  final Aparencia aparencia;
  final VoidCallback aoFechar;

  /// Folha que sobe no telefone, com cantos em cima.
  final bool folha;

  @override
  State<PainelAparencia> createState() => _PainelAparenciaState();
}

class _PainelAparenciaState extends State<PainelAparencia> {
  bool _outra = false;
  String? _falha;

  Aparencia get a => widget.aparencia;

  Future<void> _foto(String chave) async {
    final tipos = XTypeGroup(
      label: tr('Imagens'),
      extensions: ['jpg', 'jpeg', 'png', 'webp'],
    );
    final arquivo = await openFile(acceptedTypeGroups: [tipos]);
    if (arquivo == null) return;
    try {
      await a.guardarFoto(chave, arquivo.path);
      if (chave == 'foto') a.mudar('fundo', 'foto');
      _falha = null;
    } on Exception catch (e) {
      if (mounted) setState(() => _falha = 'Não deu para usar a foto: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: a,
      builder: (context, _) {
        final cores = Theme.of(context).colorScheme;
        return Material(
          color: cores.surfaceContainer,
          shape: widget.folha
              ? const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                )
              : Border(left: BorderSide(color: cores.outlineVariant)),
          elevation: widget.folha ? 12 : 0,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 10, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          Textos.configuracoes,
                          style: letra(20, 800),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: a.podeDesfazer ? a.desfazer : null,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: Text(tr('Desfazer')),
                    ),
                    IconButton(
                      tooltip: tr('Fechar {0}', [Textos.configuracoes]),
                      onPressed: widget.aoFechar,
                      icon: const Icone(Desenho.fechar, tamanho: 24),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: cores.outlineVariant),
              Expanded(
                // Tudo montado: o teclado e o leitor de tela alcançam tudo.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _secoes(context),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _secoes(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final apoio = letra(
      13,
      450,
      altura: 1.4,
    ).copyWith(color: cores.onSurfaceVariant);
    List<Widget> secao(String titulo, String? frase, Widget corpo) => [
      const SizedBox(height: 24),
      Semantics(header: true, child: Text(titulo, style: letra(15, 750))),
      if (frase != null) ...[
        const SizedBox(height: 4),
        Text(frase, style: apoio),
      ],
      const SizedBox(height: 12),
      corpo,
    ];

    Widget escolhas(String chave, List<(String, String)> opcoes) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (valor, nome) in opcoes)
          _Ficha(
            nome,
            escolhida: a.texto(chave) == valor,
            aoTocar: () => a.mudar(chave, valor),
          ),
      ],
    );

    Widget faixa(String nome, String chave, double min, double max) => Row(
      children: [
        SizedBox(width: 92, child: Text(nome, style: letra(13, 650))),
        Expanded(
          child: Slider(
            value: a.valor(chave).clamp(min, max),
            min: min,
            max: max,
            onChanged: (v) => a.mudar(chave, v.roundToDouble()),
            semanticFormatterCallback: (v) => '$nome ${v.round()}',
          ),
        ),
      ],
    );

    Widget liga(String nome, String chave) => InkWell(
      borderRadius: BorderRadius.circular(Raio.botao),
      onTap: () => a.mudar(chave, !a.ligado(chave)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(child: Text(nome, style: letra(14, 600))),
            Switch(value: a.ligado(chave), onChanged: (v) => a.mudar(chave, v)),
          ],
        ),
      ),
    );

    Widget grupo(String titulo) => Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Semantics(
        header: true,
        child: Text(titulo, style: letra(19, 800, espaco: -.01)),
      ),
    );
    final fundo = a.texto('fundo');
    final corAtual = a.corEscolhida;
    final outra =
        corAtual != null && destaquesProntos.every((e) => e.$2 != corAtual);

    return [
      grupo(Textos.aparencia),
      ...secao(
        Textos.tema,
        Textos.temaFrase,
        _Grade(
          colunas: 2,
          filhos: [
            for (final j in Jeito.values)
              _Amostra(
                nome: j.nome,
                escolhida: a.jeito == j,
                aoTocar: () => a.escolherTema(j),
                proporcao: 1.6,
                pintor: EsbocoDoTema(j, cores),
              ),
          ],
        ),
      ),
      ...secao(
        tr('Idioma'),
        null,
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (valor, nome) in idiomas)
              _Ficha(
                tr(nome),
                escolhida: a.texto('idioma') == valor,
                aoTocar: () => a.mudar('idioma', valor),
              ),
          ],
        ),
      ),
      ...secao(
        Textos.claroEscuro,
        null,
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final b in Brilho.values)
              _Ficha(
                b.nome,
                escolhida: a.brilho == b,
                aoTocar: () => a.escolherBrilho(b),
              ),
          ],
        ),
      ),
      ...secao(
        Textos.corDeDestaque,
        Textos.corFrase,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _Bola(
                  Textos.corDoTema,
                  [Cores.claro.primary, Cores.escuro.primary],
                  escolhida: a.corDoFrames,
                  aoTocar: a.usarCorDoFrames,
                ),
                _Bola(
                  Textos.corDoSistema,
                  [a.corDoSistema ?? Cores.claro.primary],
                  marca: Desenho.sistema,
                  escolhida: a.corVemDoSistema,
                  aoTocar: a.usarCorDoSistema,
                ),
                for (final (nome, cor) in coresProntas())
                  _Bola(
                    nome,
                    [cor],
                    escolhida: corAtual == cor,
                    aoTocar: () {
                      a.usarCor(cor);
                      setState(() => _outra = false);
                    },
                  ),
                _Bola(
                  tr('Outra cor'),
                  [outra ? corAtual : cores.surfaceContainer],
                  marca: Desenho.ajustes,
                  escolhida: outra,
                  aoTocar: () {
                    if (corAtual == null) a.usarCor(cores.primary);
                    setState(() => _outra = !_outra);
                  },
                ),
              ],
            ),
            if (_outra && corAtual != null) ...[
              const SizedBox(height: 12),
              _OutraCor(cor: corAtual, aoMudar: a.usarCor),
            ],
          ],
        ),
      ),
      // A seção Idioma (pt, en, es) entra aqui.
      grupo(Textos.capasELeitura),
      ...secao(
        tr('Fundo'),
        tr(
          'O que fica atrás de tudo. O texto continua legível em qualquer escolha.',
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            escolhas('fundo', [
              ('liso', tr('Sem fundo')),
              ('cores', tr('Cores das capas')),
              ('reticula', tr('Retícula')),
              ('quadros', tr('Quadros')),
              ('velocidade', tr('Velocidade')),
              ('mosaico', tr('Suas capas')),
              ('foto', tr('Sua foto')),
            ]),
            if (fundo == 'foto') ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => unawaited(_foto('foto')),
                child: Text(
                  a.texto('foto').isEmpty
                      ? tr('Escolher foto')
                      : tr('Trocar foto'),
                ),
              ),
            ],
            if (fundo != 'liso') ...[
              const SizedBox(height: 8),
              faixa(tr('Intensidade'), 'forca', 10, 100),
              faixa(tr('Desfoque'), 'desfoque', 0, 24),
              faixa(tr('Escurecer'), 'escurecer', 0, 50),
              liga(tr('Movimento lento'), 'mexe'),
            ],
          ],
        ),
      ),
      ...secao(
        tr('Acabamento das capas'),
        tr('Como o papel reage à luz. A arte continua a mesma.'),
        escolhas('papel', [
          ('brilho', tr('Brilhante')),
          ('fosco', tr('Fosco')),
          ('jornal', tr('Papel jornal')),
          ('liso', tr('Sem efeito')),
        ]),
      ),
      ...secao(
        tr('Tamanho e forma das capas'),
        tr('Arraste e veja as capas mudarem ao lado.'),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            faixa(tr('Tamanho'), 'capa', 100, 230),
            faixa(tr('Espaço'), 'vao', 14, 48),
            faixa(tr('Cantos'), 'raio', 0, 12),
            liga(tr('Mostrar nomes'), 'nomes'),
          ],
        ),
      ),
      ...secao(
        tr('Ao abrir o app'),
        tr('O que aparece primeiro em Lendo agora.'),
        escolhas('inicio', [
          ('destaque', tr('Capa grande')),
          ('carrossel', tr('Girando')),
          ('lista', tr('Lista')),
        ]),
      ),
      ...secao(
        tr('Dentro de uma série'),
        tr('Lombadas como numa estante, ou só as capas.'),
        escolhas('serie', [
          ('prateleira', tr('Lombadas')),
          ('grade', tr('Só capas')),
        ]),
      ),
      ...secao(
        tr('Tábua da estante'),
        tr('O material em que as lombadas se apoiam.'),
        escolhas('prat', [
          ('liso', tr('Pintada')),
          ('madeira', tr('Madeira')),
          ('metal', tr('Metal')),
          ('nenhum', tr('Linha fina')),
        ]),
      ),
      // No Nanquim a letra é a do tema.
      if (a.jeito != Jeito.nanquim)
        ...secao(
          tr('Letra dos títulos'),
          tr('Só os títulos mudam. O texto pequeno continua legível.'),
          escolhas('titulo', [
            ('Figtree', tr('Redonda')),
            ('Barlow', tr('Estreita')),
            ('Comic', tr('De balão')),
          ]),
        ),
      ...secao(
        tr('Suas fotos'),
        tr('Ficam só neste aparelho.'),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (chave, nome) in [
              ('banner', tr('Fundo da capa grande')),
              ('perfil', tr('Sua foto')),
            ])
              Row(
                children: [
                  Expanded(child: Text(nome, style: letra(14, 600))),
                  if (a.texto(chave).isNotEmpty)
                    TextButton(
                      onPressed: () => a.mudar(chave, ''),
                      child: Text(tr('Tirar')),
                    ),
                  TextButton(
                    onPressed: () => unawaited(_foto(chave)),
                    child: Text(tr('Escolher')),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: a.texto('apelido'),
              maxLength: 24,
              onChanged: (v) => a.mudar('apelido', v),
              decoration: InputDecoration(
                labelText: tr('Seu nome'),
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(Raio.botao)),
                ),
              ),
            ),
            if (_falha != null)
              Text(_falha!, style: apoio.copyWith(color: cores.error)),
          ],
        ),
      ),
      ...secao(
        tr('Leitura'),
        tr('A leitura é sempre escura e usa a mesma cor dos botões.'),
        Column(
          children: [
            liga(
              tr('Mangá: inverter botões laterais do mouse'),
              'inverterMouse',
            ),
            liga(
              tr('Guardar o sentido por arquivo, não por série'),
              'sentidoPorArquivo',
            ),
          ],
        ),
      ),
      const SizedBox(height: 28),
      OutlinedButton(
        onPressed: a.restaurar,
        child: Text(tr('Voltar ao original')),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => unawaited(procurarAtualizacao(context)),
        child: Text(tr('Procurar atualização')),
      ),
      TextButton(
        onPressed: () => unawaited(apoiar()),
        child: Text(tr('Apoiar o Frames')),
      ),
    ];
  }
}

/// Colunas iguais, sem rolagem própria.
class _Grade extends StatelessWidget {
  const _Grade({required this.colunas, required this.filhos});

  final int colunas;
  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limites) {
      final n = MediaQuery.textScalerOf(context).scale(1) > 1.4
          ? colunas - 1
          : colunas;
      final largura = (limites.maxWidth - 10 * (n - 1)) / n;
      return Wrap(
        spacing: 10,
        runSpacing: 12,
        children: [
          for (final f in filhos)
            SizedBox(width: largura.floorToDouble(), child: f),
        ],
      );
    },
  );
}

/// Opção de texto, com contorno na escolhida.
class _Ficha extends StatelessWidget {
  const _Ficha(this.nome, {required this.escolhida, required this.aoTocar});

  final String nome;
  final bool escolhida;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final raio = BorderRadius.circular(Raio.botao);
    return Semantics(
      button: true,
      selected: escolhida,
      child: Material(
        color: escolhida
            ? cores.primary.withValues(alpha: .13)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: raio,
          side: BorderSide(
            color: escolhida ? cores.primary : cores.outlineVariant,
            width: escolhida ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: raio,
          onTap: aoTocar,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(nome, style: letra(13.5, escolhida ? 750 : 600)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Miniatura desenhada com o nome embaixo.
class _Amostra extends StatelessWidget {
  const _Amostra({
    required this.nome,
    required this.escolhida,
    required this.aoTocar,
    required this.pintor,
    required this.proporcao,
  });

  final String nome;
  final bool escolhida;
  final VoidCallback aoTocar;
  final CustomPainter pintor;
  final double proporcao;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: escolhida,
      child: InkWell(
        borderRadius: BorderRadius.circular(Raio.botao),
        onTap: aoTocar,
        child: Column(
          children: [
            DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Raio.botao),
                border: Border.all(
                  color: escolhida ? cores.primary : cores.outlineVariant,
                  width: escolhida ? 3 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Raio.botao),
                child: AspectRatio(
                  aspectRatio: proporcao,
                  child: CustomPaint(painter: pintor),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              nome,
              textAlign: TextAlign.center,
              style: letra(12, escolhida ? 750 : 550),
            ),
          ],
        ),
      ),
    );
  }
}

/// A silhueta de cada estilo: onde fica o menu e o formato do destaque.
class EsbocoDoTema extends CustomPainter {
  EsbocoDoTema(this.jeito, this.cores);

  final Jeito jeito;
  final ColorScheme cores;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    Paint p(Color c) => Paint()..color = c;
    final tinta = cores.onSurface;
    void caixa(
      double x,
      double y,
      double l,
      double a,
      Color c, [
      double r = 0,
    ]) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x * w, y * h, l * w, a * h),
        Radius.circular(r),
      ),
      p(c),
    );
    caixa(0, 0, 1, 1, cores.surface);
    final fraco = tinta.withValues(alpha: .16);
    switch (jeito) {
      case Jeito.frames:
        caixa(0, 0, .24, 1, cores.surfaceContainer);
        caixa(.04, .1, .16, .08, cores.primary.withValues(alpha: .35), 3);
        caixa(.04, .24, .14, .05, fraco, 2);
        caixa(.04, .34, .14, .05, fraco, 2);
        caixa(.24, 0, .76, .56, const Color(0xFF8E2A22));
        caixa(.3, .08, .18, .42, const Color(0xFFF2F0E9));
        caixa(.54, .18, .26, .08, const Color(0xFFFFFFFF));
        caixa(.54, .36, .16, .09, const Color(0xFFFFFFFF), 3);
        for (var i = 0; i < 4; i++) {
          caixa(.3 + i * .17, .64, .12, .3, fraco, 2);
        }
      // A estante de lombadas ao lado e a página de gibi, com os quadros.
      case Jeito.quadrinhos:
        caixa(0, 0, 1, 1, Gibi.creme);
        for (final (i, cor) in const [
          Gibi.vermelho,
          Gibi.azul,
          Gibi.verde,
          Gibi.roxo,
        ].indexed) {
          // A lombada do lugar atual sai da fila.
          caixa(i == 0 ? .05 : .02, .07 + i * .22, .13, .19, cor, 2);
        }
        final traco = Paint()
          ..color = Gibi.tinta
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
        for (final (r, cor) in const [
          (Rect.fromLTWH(.23, .07, .46, .56), Gibi.vermelho),
          (Rect.fromLTWH(.72, .07, .24, .56), Gibi.azul),
          (Rect.fromLTWH(.23, .69, .3, .24), Gibi.quadroClaro),
          (Rect.fromLTWH(.56, .69, .4, .24), Gibi.verde),
        ]) {
          final q = Rect.fromLTWH(
            r.left * w,
            r.top * h,
            r.width * w,
            r.height * h,
          );
          canvas
            ..drawRect(q.shift(const Offset(2, 2)), p(Gibi.tinta))
            ..drawRect(q, p(cor))
            ..drawRect(q, traco);
        }
        caixa(.26, .11, .22, .11, Gibi.amarelo);
      // Nanquim: página de mangá, quadros retos de traço preto.
      case Jeito.nanquim:
        final traco = Paint()
          ..color = tinta
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
        caixa(0, 0, .24, 1, cores.surfaceContainer);
        caixa(.24, 0, .012, 1, tinta);
        caixa(.05, .1, .14, .14, const Color(0xFFBE1E17));
        caixa(.05, .34, .14, .05, fraco);
        caixa(.05, .44, .14, .05, fraco);
        for (final r in const [
          Rect.fromLTWH(.3, .08, .4, .52),
          Rect.fromLTWH(.74, .08, .22, .52),
          Rect.fromLTWH(.3, .66, .24, .27),
          Rect.fromLTWH(.58, .66, .38, .27),
        ]) {
          canvas.drawRect(
            Rect.fromLTWH(r.left * w, r.top * h, r.width * w, r.height * h),
            traco,
          );
        }
        caixa(.74, .08, .22, .52, tinta);
      // iOS: lateral solta e arredondada, título grande, lista agrupada.
      case Jeito.ios:
        caixa(.02, .04, .24, .92, cores.surfaceContainer, 8);
        caixa(.05, .12, .18, .1, cores.primary.withValues(alpha: .25), 6);
        caixa(.32, .1, .26, .13, tinta, 2);
        caixa(.32, .32, .62, .26, const Color(0xFF8E2A22), 9);
        caixa(.32, .66, .62, .28, cores.surfaceContainer, 9);
        caixa(.36, .75, .5, .02, fraco);
        caixa(.36, .85, .5, .02, fraco);
      // Pixel Style: trilho com indicador, busca em pílula, botão flutuante.
      case Jeito.pixel:
        caixa(.03, .08, .1, .16, cores.primary, 7);
        caixa(.025, .34, .11, .09, cores.primary.withValues(alpha: .3), 20);
        caixa(.05, .5, .06, .06, fraco, 20);
        caixa(.17, .03, .81, .94, cores.primary.withValues(alpha: .08), 12);
        caixa(.22, .1, .6, .13, cores.primary.withValues(alpha: .2), 20);
        caixa(.22, .32, .7, .28, cores.primary.withValues(alpha: .35), 14);
        for (var i = 0; i < 3; i++) {
          caixa(.22 + i * .16, .66, .13, .26, fraco, 9);
        }
        caixa(.76, .72, .18, .2, cores.primary, 9);
      // Banca: toldo listrado com placas e a prateleira de revistas.
      case Jeito.banca:
        const verde = Color(0xFF0F5B4A), claro = Color(0xFFF1F7F4);
        caixa(0, 0, 1, 1, const Color(0xFFE2ECE8));
        for (var i = 0; i < 10; i++) {
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTWH(i * .1 * w, 0, .1 * w + .5, .24 * h),
              bottomLeft: Radius.circular(.05 * w),
              bottomRight: Radius.circular(.05 * w),
            ),
            p(i.isEven ? verde : claro),
          );
        }
        caixa(.06, .28, .17, .12, const Color(0xFFFFD23F), 2);
        caixa(.27, .26, .17, .1, verde, 2);
        caixa(.48, .26, .17, .1, verde, 2);
        for (final (i, cor) in const [
          Color(0xFFB7342B),
          Color(0xFF2B5FA8),
          Color(0xFFE0A526),
          Color(0xFF3B3A52),
          Color(0xFF2F8A57),
        ].indexed) {
          caixa(.06 + i * .18, .5, .15, .32, cor, 2);
        }
        caixa(0, .78, 1, .1, verde);
      // Cinema: a projeção de ponta a ponta e a película embaixo.
      case Jeito.cinema:
        canvas.drawRect(
          Offset.zero & s,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF0A0C12), Color(0xFF4A2B3F)],
            ).createShader(Offset.zero & s),
        );
        caixa(.07, .14, .42, .14, const Color(0xFFEEF2FB));
        caixa(.07, .32, .28, .14, const Color(0xFFEEF2FB));
        caixa(.07, .52, .16, .07, const Color(0xFFA9C7FF), 1);
        caixa(.66, .1, .26, .5, const Color(0xFFB7342B));
        caixa(0, .68, 1, .32, const Color(0xFF030408));
        for (var i = 0; i < 14; i++) {
          caixa(.02 + i * .072, .7, .03, .035, const Color(0xFF8A90A0), 1);
          caixa(.02 + i * .072, .945, .03, .035, const Color(0xFF8A90A0), 1);
        }
        for (var i = 0; i < 6; i++) {
          caixa(.02 + i * .165, .76, .15, .165, const Color(0xFF39415A));
        }
      // Prancheta: régua ao lado, folha azulada e arte presa com fita.
      case Jeito.prancheta:
        const azul = Color(0xFF0B6C9E), linha = Color(0xFF9CCFE8);
        caixa(0, 0, 1, 1, const Color(0xFFF8FAFB));
        caixa(0, 0, .15, 1, const Color(0xFFDCEBF3));
        for (var i = 0; i < 16; i++) {
          caixa(.15 - (i % 4 == 0 ? .07 : .035), i / 16, .07, .012, azul);
        }
        caixa(.15, .24, .012, .14, const Color(0xFFD4402F));
        final risco = Paint()
          ..color = linha
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1;
        canvas.drawRect(Rect.fromLTWH(.22 * w, .1 * h, .72 * w, .8 * h), risco);
        for (var i = 0; i < 3; i++) {
          caixa(.29 + i * .21, .24, .16, .42, linha);
          caixa(
            .29 + i * .21,
            .24,
            .16,
            .42 - i * .17,
            [
              const Color(0xFFB7342B),
              const Color(0xFF2B5FA8),
              const Color(0xFFE0A526),
            ][i],
          );
          caixa(.335 + i * .21, .2, .07, .08, const Color(0xCCEADFA8));
          caixa(.29 + i * .21, .73, .12, .04, const Color(0xFF22262B));
        }
    }
  }

  @override
  bool shouldRepaint(EsbocoDoTema a) => a.jeito != jeito || a.cores != cores;
}

/// Uma cor para escolher.
class _Bola extends StatelessWidget {
  const _Bola(
    this.nome,
    this.tons, {
    required this.escolhida,
    required this.aoTocar,
    this.marca,
  });

  final String nome;
  final List<Color> tons;
  final bool escolhida;
  final VoidCallback aoTocar;
  final Desenho? marca;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: escolhida,
      label: nome,
      excludeSemantics: true,
      child: Tooltip(
        message: nome,
        child: InkResponse(
          onTap: aoTocar,
          radius: 26,
          child: Container(
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: escolhida ? cores.onSurface : Colors.transparent,
                width: 2,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tons.length == 1 ? tons.first : null,
                gradient: tons.length > 1
                    ? LinearGradient(
                        colors: [tons[0], tons[0], tons[1], tons[1]],
                        stops: const [0, .5, .5, 1],
                      )
                    : null,
                border: Border.all(color: cores.outlineVariant),
              ),
              child: marca == null
                  ? null
                  : Center(
                      child: Icone(
                        marca!,
                        tamanho: 24,
                        cor: textoSobre(tons.first),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OutraCor extends StatefulWidget {
  const _OutraCor({required this.cor, required this.aoMudar});

  final Color cor;
  final ValueChanged<Color> aoMudar;

  @override
  State<_OutraCor> createState() => _OutraCorState();
}

class _OutraCorState extends State<_OutraCor> {
  late HSLColor _hsl = HSLColor.fromColor(widget.cor);
  late final _texto = TextEditingController(text: _codigo(widget.cor));
  bool _invalido = false;

  static String _codigo(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _deslizar(HSLColor hsl) {
    // Cores muito claras ou escuras não mostram o matiz; fica no meio.
    final nova = hsl.withLightness(hsl.lightness.clamp(.35, .65));
    setState(() {
      _hsl = nova;
      _invalido = false;
      _texto.text = _codigo(nova.toColor());
    });
    widget.aoMudar(nova.toColor());
  }

  void _digitar(String s) {
    final limpo = s.replaceAll('#', '').trim();
    final valor = int.tryParse(limpo, radix: 16);
    if (limpo.length != 6 || valor == null) {
      setState(() => _invalido = limpo.length >= 6);
      return;
    }
    final cor = Color(0xFF000000 | valor);
    setState(() {
      _hsl = HSLColor.fromColor(cor);
      _invalido = false;
    });
    widget.aoMudar(cor);
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    Widget faixa(
      String nome,
      double valor,
      double maximo,
      List<Color> tons,
      ValueChanged<double> aoMudar,
    ) => Row(
      children: [
        SizedBox(width: 88, child: Text(nome, style: letra(Escala.apoio, 650))),
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 10,
                margin: const EdgeInsets.symmetric(horizontal: Espaco.x6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Raio.pilula),
                  gradient: LinearGradient(colors: tons),
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  thumbColor: cores.onSurface,
                ),
                child: Slider(
                  value: valor,
                  max: maximo,
                  onChanged: aoMudar,
                  semanticFormatterCallback: (v) => '$nome ${v.round()}',
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        faixa(tr('Matiz'), _hsl.hue, 360, [
          for (var h = 0; h <= 360; h += 60)
            HSLColor.fromAHSL(1, h % 360, .75, .55).toColor(),
        ], (v) => _deslizar(_hsl.withHue(v))),
        faixa(tr('Saturação'), _hsl.saturation * 100, 100, [
          _hsl.withSaturation(0).toColor(),
          _hsl.withSaturation(1).toColor(),
        ], (v) => _deslizar(_hsl.withSaturation(v / 100))),
        const SizedBox(height: Espaco.x2),
        SizedBox(
          width: 200,
          child: TextField(
            controller: _texto,
            onChanged: _digitar,
            maxLength: 7,
            style: letra(Escala.corpo, 650),
            decoration: InputDecoration(
              labelText: tr('Código da cor'),
              counterText: '',
              errorText: _invalido ? tr('Use 6 letras ou números') : null,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(Raio.menu)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
