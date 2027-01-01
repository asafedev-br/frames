/// O que Banca, Cinema e Prancheta têm em comum por dentro: toque, menus,
/// busca e o conteúdo das Configurações. A cara de cada um fica no tema.
library;

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../acervo/acervo.dart';
import '../aparencia.dart';
import '../aparencia/painel.dart' show EsbocoDoTema;
import '../apoio.dart';
import '../atualizacao.dart';
import '../biblioteca/icones_novos.dart';
import '../tema.dart';
import 'comum.dart';
import 'controle.dart';
import 'estilo.dart';
import 'perfil.dart';
import 'textos.dart';

/// Uma área tocável sem desenho próprio: mouse, toque, teclado e leitor de
/// tela. [aceso] é mouse em cima ou foco do teclado.
class Tocavel extends StatefulWidget {
  const Tocavel({
    super.key,
    required this.aoTocar,
    required this.builder,
    this.rotulo,
    this.selecionado,
    this.aoMenu,
  });

  final VoidCallback? aoTocar;

  /// Nulo no toque longo; com o ponto no botão direito.
  final void Function(Offset? onde)? aoMenu;

  /// Troca o que o leitor de tela diz; nulo lê o que está dentro.
  final String? rotulo;
  final bool? selecionado;
  final Widget Function(BuildContext context, bool aceso) builder;

  @override
  State<Tocavel> createState() => _TocavelState();
}

class _TocavelState extends State<Tocavel> {
  bool _mouse = false;
  bool _foco = false;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final menu = widget.aoMenu;
    return Semantics(
      button: widget.aoTocar != null,
      selected: widget.selecionado,
      label: widget.rotulo,
      excludeSemantics: widget.rotulo != null,
      onTap: widget.rotulo == null ? null : widget.aoTocar,
      child: FocusableActionDetector(
        enabled: widget.aoTocar != null,
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) => setState(() => _mouse = v),
        onShowFocusHighlight: (v) => setState(() => _foco = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => widget.aoTocar?.call(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.aoTocar,
          onLongPress: menu == null ? null : () => menu(null),
          onSecondaryTapUp: menu == null ? null : (d) => menu(d.globalPosition),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(
                color: _foco ? cores.primary : Colors.transparent,
                width: 2,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
            ),
            child: widget.builder(context, _mouse || _foco),
          ),
        ),
      ),
    );
  }
}

/// Botão direito abre no cursor; toque longo abre a folha do tema.
void abrirMenu(
  BuildContext context,
  Controle c,
  String titulo,
  List<Acao> acoes,
  Offset? onde,
) => unawaited(
  onde != null
      ? menuNoPonto(context, acoes, onde)
      : estiloDe(c.aparencia.jeito).folha(context, titulo, acoes),
);

/// O campo de busca sem moldura; cada tema põe a sua em volta.
class CampoDeBusca extends StatelessWidget {
  const CampoDeBusca(this.c, {super.key, this.tamanho = 15, this.cor});

  final Controle c;
  final double tamanho;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final tinta = cor ?? cores.onSurface;
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: c.busca,
            focusNode: c.focoDaBusca,
            onTap: c.secao == Secao.biblioteca ? null : c.buscar,
            onChanged: (_) => c.buscar(),
            textInputAction: TextInputAction.search,
            cursorColor: tinta,
            style: letra(tamanho, 550).copyWith(color: tinta),
            decoration: InputDecoration(
              hintText: tr('Buscar no acervo'),
              hintStyle: letra(
                tamanho,
                500,
              ).copyWith(color: cor ?? cores.onSurfaceVariant),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
        if (c.busca.text.isNotEmpty)
          IconButton(
            tooltip: tr('Limpar busca'),
            onPressed: c.limparBusca,
            color: tinta,
            icon: const IconeNovo(Glifo.limpar),
          ),
      ],
    );
  }
}

/// "Nada em Lidas" ou "Nada com X".
String nadaAqui(Controle c) => c.busca.text.trim().isEmpty
    ? tr('Nada em {0} por enquanto.', [c.filtro.nome])
    : tr('Nada com "{0}".', [c.busca.text.trim()]);

/// Fração lida da obra: a página em que parou, ou tudo.
double fracaoLida(Controle c, Obra o) =>
    avancoDaObra(c, o) ?? (c.lida(o) ? 1 : 0);

int lidaEm(Controle c, Obra o) =>
    c.acervo.progresso(o.path)?.quando.millisecondsSinceEpoch ?? 0;

/// As abertas por último e as que chegaram por último.
(List<Obra>, List<Obra>) recentes(Controle c) => (
  c.obras.where((o) => lidaEm(c, o) > 0).toList()
    ..sort((a, b) => lidaEm(c, b) - lidaEm(c, a)),
  [...c.obras]..sort((a, b) => b.modificado.compareTo(a.modificado)),
);

/// O verbo do botão principal de uma série.
String verboDaSerie(Controle c, List<Obra> edicoes, Obra alvo) {
  final verbo = c.acervo.emAndamento(alvo)
      ? Textos.continuar
      : edicoes.every(c.lida)
      ? tr('Ler de novo')
      : tr('Ler');
  return alvo.nome.numero == null ? verbo : '$verbo ${alvo.nome.numero}';
}

/// As peças com que as Configurações, o vazio e as folhas são montados.
abstract class Pecas {
  const Pecas();

  Widget titulo(BuildContext context, String nome);

  Widget linha(
    BuildContext context, {
    required String titulo,
    String? detalhe,
    Widget? antes,
    Widget? fim,
    Widget? embaixo,
    bool marcada = false,
    VoidCallback? aoTocar,
  });

  Widget escolha(
    BuildContext context,
    String nome,
    bool escolhida,
    VoidCallback aoTocar,
  );

  Widget botao(
    BuildContext context,
    String nome,
    VoidCallback aoTocar, {
    bool forte = false,
    Glifo? glifo,
  });

  /// Canto da amostra de tema e de cor.
  double get raio;

  /// Ligar e desligar só deste tema: chave e nome.
  List<(String, String)> get extras => const [];
}

/// Uma parte das Configurações.
typedef Parte = (String nome, List<Widget> filhos);

List<Parte> partesDosAjustes(BuildContext context, Controle c, Pecas p) {
  final a = c.aparencia;
  final cores = Theme.of(context).colorScheme;
  Widget opcoes(List<Widget> filhos) =>
      Wrap(spacing: 8, runSpacing: 8, children: filhos);
  Widget liga(String nome, String chave) => p.linha(
    context,
    titulo: nome,
    aoTocar: () => a.mudar(chave, !a.ligado(chave)),
    fim: Switch(value: a.ligado(chave), onChanged: (v) => a.mudar(chave, v)),
  );
  return [
    (
      Textos.tema,
      [
        LayoutBuilder(
          builder: (context, caixa) {
            final colunas = caixa.maxWidth >= 560 ? 4 : 2;
            final largura = (caixa.maxWidth - 12 * (colunas - 1)) / colunas;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final j in Jeito.values)
                  SizedBox(
                    width: largura.floorToDouble(),
                    child: _AmostraDeTema(a, j, p.raio),
                  ),
              ],
            );
          },
        ),
      ],
    ),
    (
      Textos.claroEscuro,
      [
        opcoes([
          for (final b in Brilho.values)
            p.escolha(
              context,
              b.nome,
              a.brilho == b,
              () => a.escolherBrilho(b),
            ),
        ]),
      ],
    ),
    (
      Textos.corDeDestaque,
      [
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            _Cor(
              Textos.corDoTema,
              null,
              escolhida: a.corEscolhida == null,
              raio: p.raio,
              aoTocar: a.usarCorDoFrames,
            ),
            for (final (nome, cor) in coresProntas())
              _Cor(
                nome,
                cor,
                escolhida: a.corEscolhida == cor,
                raio: p.raio,
                aoTocar: () => a.usarCor(cor),
              ),
          ],
        ),
      ],
    ),
    (
      tr('Idioma'),
      [
        opcoes([
          for (final (valor, nome) in idiomas)
            p.escolha(
              context,
              tr(nome),
              a.texto('idioma') == valor,
              () => a.mudar('idioma', valor),
            ),
        ]),
      ],
    ),
    (
      Textos.bibliotecas,
      [
        for (final b in [
          if (c.acervo.bibliotecas.isNotEmpty) null,
          ...c.acervo.bibliotecas,
        ])
          p.linha(
            context,
            titulo: b?.nome ?? Textos.tudo,
            detalhe: contar(
              c.acervo.obrasDe(b?.id).length,
              tr('edição'),
              tr('edições'),
            ),
            antes: IconeNovo(b?.direcao.glifo ?? Glifo.tudo),
            marcada: c.acervo.atual?.id == b?.id,
            aoTocar: () => c.trocar(b?.id),
            fim: b == null
                ? null
                : IconButton(
                    tooltip: tr('Opções de {0}', [b.nome]),
                    icon: const IconeNovo(Glifo.mais),
                    onPressed: () => abrirMenu(
                      context,
                      c,
                      b.nome,
                      c.acoesDaBiblioteca(b),
                      null,
                    ),
                  ),
          ),
        p.linha(
          context,
          titulo: Textos.novaBiblioteca,
          antes: const IconeNovo(Glifo.adicionar),
          aoTocar: () => unawaited(c.editarBiblioteca(null)),
        ),
        p.linha(
          context,
          titulo: Textos.pastasEArquivos,
          antes: const IconeNovo(Glifo.pasta),
          aoTocar: () => abrirMenu(
            context,
            c,
            Textos.pastasEArquivos,
            c.acoesDePastas(),
            null,
          ),
        ),
      ],
    ),
    (
      Textos.capasELeitura,
      [
        for (final (chave, nome) in p.extras) liga(nome, chave),
        p.linha(
          context,
          titulo: tr('Tamanho das capas'),
          embaixo: Slider(
            value: a.valor('capa').clamp(100, 230),
            min: 100,
            max: 230,
            semanticFormatterCallback: (v) => '${v.round()}',
            onChanged: (v) => a.mudar('capa', v.roundToDouble()),
          ),
        ),
        liga(tr('Mangá: inverter botões laterais do mouse'), 'inverterMouse'),
        liga(tr('Guardar o sentido por arquivo'), 'sentidoPorArquivo'),
      ],
    ),
    (
      tr('Você e o app'),
      [
        PerfilFlutuante(
          aparencia: a,
          child: p.linha(
            context,
            titulo: a.texto('apelido'),
            detalhe: tr('{0}: nome e foto', [Textos.perfil]),
            antes: AvatarDoPerfil(aparencia: a, tamanho: 40),
            fim: IconeNovo(Glifo.editar, cor: cores.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 12),
        opcoes([
          if (a.podeDesfazer)
            p.botao(context, tr('Desfazer'), a.desfazer, forte: true),
          p.botao(context, tr('Voltar ao original'), a.restaurar),
          p.botao(
            context,
            tr('Procurar atualização'),
            () => unawaited(procurarAtualizacao(context)),
          ),
          p.botao(context, Textos.apoiar, () => unawaited(apoiar())),
        ]),
      ],
    ),
  ];
}

class _AmostraDeTema extends StatelessWidget {
  const _AmostraDeTema(this.a, this.jeito, this.raio);

  final Aparencia a;
  final Jeito jeito;
  final double raio;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final ativo = a.jeito == jeito;
    return Tocavel(
      selecionado: ativo,
      aoTocar: () => a.escolherTema(jeito),
      builder: (context, aceso) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(raio),
              border: Border.all(
                color: ativo
                    ? cores.primary
                    : aceso
                    ? cores.outline
                    : cores.outlineVariant,
                width: ativo ? 3 : 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(raio),
              child: AspectRatio(
                aspectRatio: 1.6,
                child: CustomPaint(painter: EsbocoDoTema(jeito, cores)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              jeito.nome,
              style: letra(
                14,
                ativo ? 750 : 550,
              ).copyWith(color: cores.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _Cor extends StatelessWidget {
  const _Cor(
    this.nome,
    this.cor, {
    required this.escolhida,
    required this.raio,
    required this.aoTocar,
  });

  final String nome;

  /// Nula: a do tema.
  final Color? cor;
  final bool escolhida;
  final double raio;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final tom = cor ?? cores.onSurface;
    return Tooltip(
      message: nome,
      child: Tocavel(
        rotulo: nome,
        selecionado: escolhida,
        aoTocar: aoTocar,
        builder: (context, aceso) => Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(raio + 4),
            border: Border.all(
              color: escolhida
                  ? cores.onSurface
                  : aceso
                  ? cores.outline
                  : Colors.transparent,
              width: 2,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tom,
              borderRadius: BorderRadius.circular(raio),
            ),
            child: cor == null
                ? IconeNovo(Glifo.aparencia, cor: cores.surface, tamanho: 20)
                : null,
          ),
        ),
      ),
    );
  }
}

/// Primeira abertura: escolher o que guardar e de onde vem.
class CorpoDoVazio extends StatefulWidget {
  const CorpoDoVazio(this.c, this.p, {super.key, required this.tamanho});

  final Controle c;
  final Pecas p;

  /// Do título.
  final double tamanho;

  @override
  State<CorpoDoVazio> createState() => _CorpoDoVazioState();
}

class _CorpoDoVazioState extends State<CorpoDoVazio> {
  Direcao _tipo = Direcao.ocidental;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final c = widget.c, p = widget.p;
    final toque = switch (Theme.of(context).platform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Textos.semQuadrinhos,
          style: letra(
            widget.tamanho,
            800,
            altura: 1.1,
          ).copyWith(color: cores.onSurface),
        ),
        const SizedBox(height: 14),
        Text(
          toque ? Textos.semQuadrinhosNoToque : Textos.semQuadrinhosFrase,
          style: letra(
            16,
            450,
            altura: 1.5,
          ).copyWith(color: cores.onSurfaceVariant),
        ),
        const SizedBox(height: 28),
        Text(
          Textos.oQueGuardar,
          style: letra(15, 700).copyWith(color: cores.onSurface),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in Direcao.values)
              p.escolha(
                context,
                d.nome,
                _tipo == d,
                () => setState(() => _tipo = d),
              ),
          ],
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            p.botao(
              context,
              Textos.adicionarPasta,
              () => unawaited(c.primeiraPasta(_tipo)),
              forte: true,
              glifo: Glifo.adicionar,
            ),
            p.botao(
              context,
              Textos.abrirArquivo,
              () => unawaited(c.abrirArquivo()),
              glifo: Glifo.arquivo,
            ),
            p.botao(
              context,
              Textos.configuracoes,
              () => c.ir(Secao.ajustes),
              glifo: Glifo.aparencia,
            ),
          ],
        ),
      ],
    );
  }
}

/// Há bibliotecas, mas nada na escolhida.
class CorpoSemNada extends StatelessWidget {
  const CorpoSemNada(this.c, this.p, {super.key});

  final Controle c;
  final Pecas p;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final (titulo, texto) = semNada(c);
    final b = c.acervo.atual;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: letra(28, 800, altura: 1.15).copyWith(color: cores.onSurface),
        ),
        const SizedBox(height: 10),
        Text(
          texto,
          style: letra(
            16,
            450,
            altura: 1.5,
          ).copyWith(color: cores.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            p.botao(
              context,
              Textos.adicionarPasta,
              () => unawaited(c.adicionarPasta()),
              forte: true,
              glifo: Glifo.adicionar,
            ),
            if (b != null)
              p.botao(
                context,
                tr('Editar biblioteca'),
                () => unawaited(c.editarBiblioteca(b)),
                glifo: Glifo.editar,
              ),
          ],
        ),
      ],
    );
  }
}

/// Qual das quatro telas está à vista.
Widget raizDoTema(
  BuildContext context,
  Controle c,
  EstiloDoApp estilo, {
  required WidgetBuilder semNada,
  required WidgetBuilder recentes,
}) {
  if (c.secao == Secao.ajustes) return estilo.ajustes(context, c);
  if (c.acervo.bibliotecas.isEmpty) return estilo.vazio(context, c);
  if (c.obras.isEmpty) return semNada(context);
  return switch (c.secao) {
    Secao.lendo => estilo.inicio(context, c),
    Secao.recentes => recentes(context),
    _ => estilo.biblioteca(context, c),
  };
}

/// As quatro telas, com ícone e nome.
List<(Secao, Glifo, String)> get destinos => [
  (Secao.lendo, Glifo.ler, Textos.inicio),
  (Secao.biblioteca, Glifo.serie, Textos.biblioteca),
  (Secao.recentes, Glifo.recentes, tr('Recentes')),
  (Secao.ajustes, Glifo.aparencia, Textos.configuracoes),
];

bool destinoAtual(Controle c, Secao s) =>
    c.secao == s || (s == Secao.biblioteca && c.secao == Secao.estante);

/// Uma folha que sobe no telefone e, em tela larga, fica onde [lugar] mandar.
/// Devolve a ação tocada, para rodar com a folha já fechada.
Future<void> mostrarAcoes(
  BuildContext context, {
  required Widget Function(BuildContext folha, void Function(Acao)) corpo,
  Alignment lugar = Alignment.center,
  double largura = 440,
  bool altura = false,
}) async {
  final largo = telaLarga(MediaQuery.sizeOf(context));
  final parado = MediaQuery.disableAnimationsOf(context);
  Acao? escolhida;
  Widget montada(BuildContext folha) => Material(
    type: MaterialType.transparency,
    child: corpo(folha, (a) => Navigator.pop(folha, a)),
  );
  if (largo) {
    escolhida = await showGeneralDialog<Acao>(
      context: context,
      barrierDismissible: true,
      barrierLabel: tr('Fechar'),
      barrierColor: const Color(0x80000000),
      transitionDuration: parado
          ? Duration.zero
          : const Duration(milliseconds: 240),
      transitionBuilder: (_, t, _, filho) => SlideTransition(
        position: t.drive(
          Tween(
            begin: lugar.x > .5 ? const Offset(.4, 0) : const Offset(0, .06),
            end: Offset.zero,
          ).chain(CurveTween(curve: Curves.easeOutCubic)),
        ),
        child: FadeTransition(opacity: t, child: filho),
      ),
      pageBuilder: (folha, _, _) => Align(
        alignment: lugar,
        child: SizedBox(
          width: largura,
          height: altura ? double.infinity : null,
          child: montada(folha),
        ),
      ),
    );
  } else {
    escolhida = await showModalBottomSheet<Acao>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: montada,
    );
  }
  escolhida?.fazer();
}

/// A tela que entra sobe um nada até o lugar. Só desloca: não pede camada.
class Chegada extends StatelessWidget {
  const Chegada({
    super.key,
    required this.child,
    this.de = const Offset(0, 14),
  });

  final Widget child;
  final Offset de;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 1, end: 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 260),
    curve: Curves.easeOutCubic,
    child: child,
    builder: (context, t, child) =>
        Transform.translate(offset: de * t, child: child),
  );
}

/// Duração de um detalhe animado, ou nada com movimento reduzido.
Duration breve(BuildContext context, [int ms = 180]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: ms);

/// Uma fita deitada que vai de ponta a ponta da tela: arame, película ou
/// régua. [ponta] desenha o que sobra antes da primeira peça e depois da
/// última.
class Fita extends StatefulWidget {
  const Fita({
    super.key,
    required this.altura,
    required this.passo,
    required this.margem,
    required this.quantas,
    required this.item,
    required this.ponta,
    this.comeca = 0,
  });

  final double altura;

  /// Largura de cada peça.
  final double passo;
  final double margem;
  final int quantas;
  final IndexedWidgetBuilder item;
  final Widget Function(double largura) ponta;

  /// A peça que aparece primeiro.
  final int comeca;

  @override
  State<Fita> createState() => _FitaState();
}

class _FitaState extends State<Fita> {
  late final _rolagem = ScrollController(
    initialScrollOffset: widget.comeca * widget.passo,
  );
  final _roda = RodaDaFileira();

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.altura,
    child: LayoutBuilder(
      builder: (context, caixa) {
        final usado = widget.margem + widget.quantas * widget.passo;
        final resto = (caixa.maxWidth - usado).clamp(
          widget.margem,
          double.infinity,
        );
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: PointerDeviceKind.values.toSet(),
            scrollbars: false,
          ),
          child: ListView.builder(
            controller: _rolagem,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemExtentBuilder: (i, _) => i == 0
                ? widget.margem
                : i <= widget.quantas
                ? widget.passo
                : i == widget.quantas + 1
                ? resto
                : null,
            itemCount: widget.quantas + 2,
            itemBuilder: (context, i) => i == 0
                ? widget.ponta(widget.margem)
                : i == widget.quantas + 1
                ? widget.ponta(resto)
                : Listener(
                    onPointerSignal: (e) => _roda.girar(context, _rolagem, e),
                    child: RepaintBoundary(child: widget.item(context, i - 1)),
                  ),
          ),
        );
      },
    ),
  );
}

/// Traço interrompido, para vagas e recibos.
void tracejar(Canvas canvas, Path forma, Paint tinta, {double passo = 6}) {
  for (final m in forma.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += passo * 1.7) {
      canvas.drawPath(m.extractPath(d, d + passo), tinta);
    }
  }
}
