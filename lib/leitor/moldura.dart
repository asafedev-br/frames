import 'conforto.dart' show textoDoTempo;

import 'package:material_ui/material_ui.dart';

import '../acervo/acervo.dart';
import '../acervo/nome.dart';
import '../biblioteca/icones.dart';
import '../biblioteca/icones_novos.dart';
import '../tema.dart';
import '../estilos/textos.dart';

// Peças da moldura do leitor: superfícies, botões, segmentado e o topo.

/// A cor da capa é escura, feita para texto branco: aqui ela é clareada para
/// aparecer sobre o rodapé.
Color destaqueDe(Color capa) {
  final c = HSLColor.fromColor(capa);
  if (capa == Acervo.corSemCapa || c.saturation < .2) {
    return Cores.escuro.primary;
  }
  return c
      .withLightness(.74)
      .withSaturation((c.saturation + .15).clamp(.5, .75))
      .toColor();
}

/// Topo e rodapé dividem a mesma coluna, para parecerem uma peça só.
const larguraDaMoldura = 840.0;

/// Abaixo disso é telefone.
bool telefone(BuildContext context) => MediaQuery.sizeOf(context).width < 600;

/// Preenchimento de botão em repouso dentro de uma superfície.
Color repouso(ColorScheme cores) => Color.alphaBlend(
  cores.onSurface.withValues(alpha: .07),
  cores.surfaceContainer,
);

/// Superfície flutuante e opaca, separada da página por cor e filete.
class Superficie extends StatelessWidget {
  const Superficie({super.key, required this.child, this.raio = Raio.botao});

  final Widget child;
  final double raio;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Material(
      color: cores.surfaceContainer,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(raio),
        side: BorderSide(color: cores.outlineVariant),
      ),
      child: child,
    );
  }
}

/// Área clicável que encolhe um nada ao ser apertada e mostra o foco com um
/// anel no destaque.
class Apertavel extends StatefulWidget {
  const Apertavel({
    super.key,
    required this.aoTocar,
    required this.child,
    this.raio = const BorderRadius.all(Radius.circular(100)),
    this.dica,
    this.autofoco = false,
    this.anel = true,
  });

  final VoidCallback? aoTocar;
  final Widget child;
  final BorderRadius raio;
  final String? dica;
  final bool autofoco;

  /// Falso quando o conteúdo já tem contorno próprio.
  final bool anel;

  @override
  State<Apertavel> createState() => _ApertavelState();
}

class _ApertavelState extends State<Apertavel> {
  bool _apertado = false;
  bool _foco = false;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final parado = MediaQuery.disableAnimationsOf(context);
    Widget botao = AnimatedScale(
      scale: _apertado && !parado ? .97 : 1,
      duration: Duration(milliseconds: _apertado ? 90 : 160),
      curve: Curves.easeOut,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: widget.raio,
          border: _foco && widget.anel
              ? Border.all(color: cores.primary, width: 2)
              : const Border(),
        ),
        child: InkWell(
          onTap: widget.aoTocar,
          autofocus: widget.autofoco,
          focusColor: Colors.transparent,
          borderRadius: widget.raio,
          onHighlightChanged: (v) => setState(() => _apertado = v),
          onFocusChange: (v) => setState(
            () => _foco =
                v &&
                FocusManager.instance.highlightMode ==
                    FocusHighlightMode.traditional,
          ),
          child: widget.child,
        ),
      ),
    );
    final dica = widget.dica;
    if (dica != null) botao = Tooltip(message: dica, child: botao);
    return botao;
  }
}

/// Botão de ícone de 48, sem fundo próprio. Ligado, o ícone usa o destaque.
class BotaoDeIcone extends StatelessWidget {
  const BotaoDeIcone(
    this.desenho, {
    super.key,
    required this.dica,
    required this.aoTocar,
    this.ligado = false,
  });

  final Desenho desenho;
  final String dica;
  final VoidCallback? aoTocar;
  final bool ligado;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Apertavel(
      dica: dica,
      aoTocar: aoTocar,
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: Icone(
            desenho,
            ativo: ligado,
            cor: ligado ? cores.primary : cores.onSurface,
            tamanho: 24,
          ),
        ),
      ),
    );
  }
}

/// Botão redondo solto sobre a página. Ligado, é preenchido no destaque.
class Redondo extends StatelessWidget {
  const Redondo(
    this.desenho, {
    super.key,
    required this.dica,
    required this.aoTocar,
    this.ligado = false,
  });

  final Desenho desenho;
  final String dica;
  final VoidCallback? aoTocar;
  final bool ligado;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Material(
      color: ligado ? cores.primary : cores.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Raio.botao),
        side: BorderSide(color: ligado ? cores.primary : cores.outlineVariant),
      ),
      child: Apertavel(
        raio: BorderRadius.circular(Raio.botao),
        dica: dica,
        aoTocar: aoTocar,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Icone(
              desenho,
              ativo: ligado,
              cor: ligado ? cores.onPrimary : cores.onSurface,
              tamanho: 24,
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão com texto: preenchido no destaque ou só o texto.
class BotaoDeTexto extends StatelessWidget {
  const BotaoDeTexto(
    this.texto, {
    super.key,
    required this.aoTocar,
    this.cheio = false,
    this.autofoco = false,
  });

  final String texto;
  final VoidCallback aoTocar;
  final bool cheio;
  final bool autofoco;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Material(
      color: cheio ? cores.primary : Colors.transparent,
      shape: const StadiumBorder(),
      child: Apertavel(
        aoTocar: aoTocar,
        autofoco: autofoco,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 96),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                texto,
                textAlign: TextAlign.center,
                style: letra(
                  14,
                  700,
                ).copyWith(color: cheio ? cores.onPrimary : cores.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Uma opção de grupo: em repouso tem os [cantos] do lugar que ocupa no grupo;
/// escolhida, vira pílula preenchida no destaque.
class Opcao extends StatelessWidget {
  const Opcao(
    this.texto, {
    super.key,
    required this.escolhida,
    required this.cantos,
    required this.aoTocar,
    this.umaLinha = false,
    this.glifo,
  });

  final String texto;
  final Glifo? glifo;

  /// Palavra única: encolhe para caber em vez de quebrar no meio.
  final bool umaLinha;
  final bool escolhida;
  final BorderRadius cantos;
  final VoidCallback aoTocar;

  static const fora = Radius.circular(22);
  static const dentro = Radius.circular(5);

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final raio = escolhida ? const BorderRadius.all(fora) : cantos;
    final duracao = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return Semantics(
      selected: escolhida,
      button: true,
      child: AnimatedContainer(
        duration: duracao,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: escolhida ? cores.primary : repouso(cores),
          borderRadius: raio,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Apertavel(
            raio: raio,
            aoTocar: aoTocar,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Center(
                  heightFactor: 1,
                  child: umaLinha
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          child: glifo == null
                              ? _rotulo(cores)
                              : Row(
                                  children: [
                                    IconeNovo(
                                      glifo!,
                                      tamanho: 24,
                                      cor: escolhida
                                          ? cores.onPrimary
                                          : cores.onSurface,
                                    ),
                                    const SizedBox(width: 8),
                                    _rotulo(cores),
                                  ],
                                ),
                        )
                      : _rotulo(cores),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rotulo(ColorScheme cores) => Text(
    texto,
    textAlign: TextAlign.center,
    style: letra(
      14,
      650,
    ).copyWith(color: escolhida ? cores.onPrimary : cores.onSurface),
  );
}

/// Botões largos lado a lado: os das pontas com canto externo redondo, os do
/// meio quase retos.
class Segmentado<T> extends StatelessWidget {
  const Segmentado({
    super.key,
    required this.opcoes,
    required this.atual,
    required this.nome,
    required this.escolher,
    this.glifo,
  });

  final Glifo Function(T)? glifo;
  final List<T> opcoes;
  final T? atual;
  final String Function(T) nome;
  final void Function(T) escolher;

  @override
  Widget build(BuildContext context) {
    // Com a letra grande, quatro opções viram duas linhas e três empilham.
    final grande = MediaQuery.textScalerOf(context).scale(14) > 20;
    final porLinha = !grande
        ? opcoes.length
        : opcoes.length > 3
        ? 2
        : opcoes.length == 3
        ? 1
        : opcoes.length;
    final linhas = (opcoes.length / porLinha).ceil();
    Widget opcao(int i) {
      final coluna = i % porLinha, linha = i ~/ porLinha;
      Radius canto(bool fora) => fora ? Opcao.fora : Opcao.dentro;
      final primeira = coluna == 0, ultima = coluna == porLinha - 1;
      return Expanded(
        child: Opcao(
          nome(opcoes[i]),
          umaLinha: true,
          glifo: glifo?.call(opcoes[i]),
          escolhida: opcoes[i] == atual,
          cantos: BorderRadius.only(
            topLeft: canto(primeira && linha == 0),
            topRight: canto(ultima && linha == 0),
            bottomLeft: canto(primeira && linha == linhas - 1),
            bottomRight: canto(ultima && linha == linhas - 1),
          ),
          aoTocar: () => escolher(opcoes[i]),
        ),
      );
    }

    return Column(
      children: [
        for (var l = 0; l < linhas; l++) ...[
          if (l > 0) const SizedBox(height: 2),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < porLinha; c++) ...[
                  if (c > 0) const SizedBox(width: 2),
                  opcao(l * porLinha + c),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Entra deslizando [de] e aparecendo; ao terminar de sair, deixa a árvore.
class Surgir extends StatefulWidget {
  const Surgir({
    super.key,
    required this.aberto,
    required this.de,
    required this.child,
  });

  final bool aberto;
  final Offset de;
  final Widget child;

  @override
  State<Surgir> createState() => _SurgirState();
}

class _SurgirState extends State<Surgir> with SingleTickerProviderStateMixin {
  late final _controle =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 220),
        reverseDuration: const Duration(milliseconds: 160),
      )..addStatusListener((e) {
        if (e == AnimationStatus.dismissed && mounted) setState(() {});
      });
  late final _curva = CurvedAnimation(
    parent: _controle,
    curve: const Cubic(.16, 1, .3, 1),
    reverseCurve: const Cubic(.4, 0, 1, 1).flipped,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _mover();
  }

  @override
  void didUpdateWidget(Surgir antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.aberto != widget.aberto) _mover();
  }

  void _mover() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.value = widget.aberto ? 1 : 0;
    } else if (widget.aberto) {
      _controle.forward();
    } else {
      _controle.reverse();
    }
  }

  @override
  void dispose() {
    _curva.dispose();
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.aberto && _controle.isDismissed) return const SizedBox.shrink();
    return IgnorePointer(
      ignoring: !widget.aberto,
      child: AnimatedBuilder(
        animation: _curva,
        child: widget.child,
        builder: (context, child) => Opacity(
          opacity: _curva.value.clamp(0, 1),
          child: Transform.translate(
            offset: widget.de * (1 - _curva.value),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Voltar (ou abrir), título com a página e as ações, cada um no seu botão.
class Topo extends StatelessWidget {
  const Topo({
    super.key,
    required this.nome,
    required this.contador,
    required this.temVolta,
    required this.dupla,
    required this.largura,
    required this.marcada,
    required this.aoVoltar,
    required this.aoAbrir,
    required this.aoIrPara,
    required this.aoAlternarDupla,
    required this.aoAjustarLargura,
    required this.aoMarcar,
    required this.aoAjustar,
    this.semDupla = false,
    this.aoQuadros,
  });

  /// Ler quadro a quadro; nulo onde não há quadros (webtoon).
  final VoidCallback? aoQuadros;

  final bool semDupla;
  final Nome nome;
  final String contador;
  final bool temVolta;
  final bool dupla;
  final bool largura;
  final bool marcada;
  final VoidCallback aoVoltar;
  final VoidCallback aoAbrir;
  final VoidCallback aoIrPara;
  final VoidCallback aoAlternarDupla;
  final VoidCallback aoAjustarLargura;
  final VoidCallback aoMarcar;
  final VoidCallback aoAjustar;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final fino = telefone(context);
    final margem = fino ? 12.0 : 16.0;
    final serie = Flexible(
      child: Text(
        nome.serie,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: letra(fino ? 14 : 16, 750).copyWith(color: cores.onSurface),
      ),
    );
    final numero = nome.numero == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Text(
              '${nome.numero}',
              style: numeral(fino ? 16 : 20).copyWith(color: cores.onSurface),
            ),
          );
    final pagina = Text(
      contador,
      maxLines: 1,
      style: numeral(fino ? 13 : 15).copyWith(color: cores.onSurfaceVariant),
    );
    final linha = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        serie,
        numero,
        if (!fino) ...[const SizedBox(width: 12), pagina],
      ],
    );
    final titulo = Superficie(
      child: Apertavel(
        raio: BorderRadius.circular(Raio.botao),
        dica: tr('Ir para a página'),
        aoTocar: aoIrPara,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: fino ? 16 : 20,
              vertical: 6,
            ),
            child: fino
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [linha, const SizedBox(height: 3), pagina],
                  )
                : Center(widthFactor: 1, heightFactor: 1, child: linha),
          ),
        ),
      ),
    );
    return SafeArea(
      bottom: false,
      // Com letra muito grande, o topo cresce até um limite e não cobre tudo.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Padding(
          padding: EdgeInsets.fromLTRB(margem, margem, margem, 0),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: larguraDaMoldura),
              child: Row(
                children: [
                  temVolta
                      ? Redondo(
                          Desenho.voltar,
                          dica: tr('Voltar à biblioteca'),
                          aoTocar: aoVoltar,
                        )
                      : Redondo(
                          Desenho.abrir,
                          dica: tr('Abrir quadrinho'),
                          aoTocar: aoAbrir,
                        ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      heightFactor: 1,
                      child: titulo,
                    ),
                  ),
                  if (!fino) ...[
                    if (!semDupla) ...[
                      const SizedBox(width: 8),
                      Redondo(
                        dupla ? Desenho.revista : Desenho.pagina,
                        dica: dupla ? tr('Uma página') : tr('Duas páginas'),
                        ligado: dupla,
                        aoTocar: aoAlternarDupla,
                      ),
                    ],
                    const SizedBox(width: 8),
                    Redondo(
                      Desenho.largura,
                      dica: largura
                          ? tr('Página inteira')
                          : tr('Ajustar à largura'),
                      ligado: largura,
                      aoTocar: aoAjustarLargura,
                    ),
                  ],
                  if (aoQuadros != null) ...[
                    const SizedBox(width: 8),
                    Redondo(
                      Desenho.quadros,
                      dica: tr('Ler quadro a quadro'),
                      aoTocar: aoQuadros!,
                    ),
                  ],
                  const SizedBox(width: 8),
                  // O botão cresce de leve ao marcar e desmarcar.
                  TweenAnimationBuilder<double>(
                    key: ValueKey(marcada),
                    tween: Tween(begin: .88, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    builder: (context, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: Redondo(
                      marcada ? Desenho.marcado : Desenho.marcador,
                      dica: marcada
                          ? tr('Remover marcador')
                          : tr('Marcar página'),
                      ligado: marcada,
                      aoTocar: aoMarcar,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Redondo(
                    Desenho.ajustes,
                    dica: tr('Ajustes de leitura'),
                    aoTocar: aoAjustar,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Aviso curto no alto, para o que mudou pelo teclado.
/// Coluna de ações na faixa preta ao lado da página.
class Lateral extends StatelessWidget {
  const Lateral({
    super.key,
    required this.nome,
    required this.contador,
    required this.temVolta,
    required this.aoVoltar,
    required this.aoAbrir,
    required this.aoIrPara,
    this.tempo,
  });

  /// Quanto falta para acabar, pelo ritmo de quem lê.
  final Duration? tempo;
  final Nome nome;
  final String contador;
  final bool temVolta;
  final VoidCallback aoVoltar;
  final VoidCallback aoAbrir;
  final VoidCallback aoIrPara;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    Widget botao(
      Desenho desenho,
      String dica,
      VoidCallback acao, {
      bool ligado = false,
    }) => Redondo(desenho, dica: dica, aoTocar: acao, ligado: ligado);
    return SafeArea(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: LayoutBuilder(
          builder: (context, limites) {
            final estreita = limites.maxWidth < 130;
            final respiro = estreita ? 8.0 : 16.0;
            return Padding(
              padding: EdgeInsets.fromLTRB(respiro, respiro, respiro, 8),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    temVolta
                        ? botao(
                            Desenho.voltar,
                            tr('Voltar à biblioteca'),
                            aoVoltar,
                          )
                        : botao(Desenho.abrir, tr('Abrir quadrinho'), aoAbrir),
                    const SizedBox(height: 16),
                    Text(
                      nome.serie,
                      textAlign: TextAlign.center,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: letra(
                        estreita ? 12 : 14,
                        700,
                        altura: 1.25,
                      ).copyWith(color: cores.onSurface),
                    ),
                    if (nome.numero != null)
                      Text(
                        '${nome.numero}',
                        style: numeral(estreita ? 26 : 34)
                            .copyWith(color: cores.onSurface),
                      ),
                    const SizedBox(height: 4),
                    Apertavel(
                      dica: tr('Ir para a página'),
                      raio: BorderRadius.circular(Raio.botao),
                      aoTocar: aoIrPara,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Center(
                            widthFactor: 1,
                            heightFactor: 1,
                            child: Text(
                              contador,
                              textAlign: TextAlign.center,
                              style: numeral(15)
                                  .copyWith(color: cores.onSurfaceVariant),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (tempo != null)
                      Text(
                        textoDoTempo(tempo!),
                        textAlign: TextAlign.center,
                        style: letra(
                          estreita ? 11.5 : 13,
                          500,
                        ).copyWith(color: cores.onSurfaceVariant),
                      ),
                    const SizedBox(height: 8),
                    botao(Desenho.grade, tr('Todas as páginas'), aoIrPara),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Botões da leitura, no canto oposto ao título, fora da arte.
class AcoesNoCanto extends StatelessWidget {
  const AcoesNoCanto({
    super.key,
    required this.dupla,
    required this.largura,
    required this.marcada,
    required this.temMarcas,
    required this.rtl,
    required this.aoAlternarDupla,
    required this.aoAjustarLargura,
    required this.aoMarcar,
    required this.aoProximoMarcador,
    required this.aoAjustar,
    this.semDupla = false,
    this.aoQuadros,
  });

  /// Ler quadro a quadro; nulo onde não há quadros (webtoon).
  final VoidCallback? aoQuadros;

  final bool semDupla;
  final bool dupla, largura, marcada, temMarcas, rtl;
  final VoidCallback aoAlternarDupla,
      aoAjustarLargura,
      aoMarcar,
      aoProximoMarcador,
      aoAjustar;

  @override
  Widget build(BuildContext context) {
    Widget botao(
      Desenho desenho,
      String dica,
      VoidCallback acao, {
      bool ligado = false,
    }) => Redondo(desenho, dica: dica, aoTocar: acao, ligado: ligado);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          alignment: rtl ? WrapAlignment.start : WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (!semDupla)
              botao(
                dupla ? Desenho.revista : Desenho.pagina,
                dupla ? tr('Uma página') : tr('Duas páginas'),
                aoAlternarDupla,
                ligado: dupla,
              ),
            botao(
              Desenho.largura,
              largura ? tr('Página inteira') : tr('Ajustar à largura'),
              aoAjustarLargura,
              ligado: largura,
            ),
            botao(
              marcada ? Desenho.marcado : Desenho.marcador,
              marcada ? tr('Remover marcador') : tr('Marcar página'),
              aoMarcar,
              ligado: marcada,
            ),
            if (temMarcas)
              botao(
                Desenho.proximoMarcador,
                tr('Próximo marcador'),
                aoProximoMarcador,
              ),
            if (aoQuadros != null)
              botao(Desenho.quadros, tr('Ler quadro a quadro'), aoQuadros!),
            botao(Desenho.ajustes, tr('Ajustes de leitura'), aoAjustar),
          ],
        ),
      ),
    );
  }
}

class Aviso extends StatelessWidget {
  const Aviso(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Superficie(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Text(
            texto,
            style: letra(14, 700).copyWith(color: cores.onSurface),
          ),
        ),
      ),
    );
  }
}
