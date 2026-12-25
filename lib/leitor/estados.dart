import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../acervo/acervo.dart';
import '../biblioteca/capa.dart';
import '../tema.dart';
import 'moldura.dart';
import '../estilos/textos.dart';

// Carregando, erro, página danificada, zonas de toque e fim de edição.

/// Folha apagada, na [proporcao] da página, que só aparece se a espera passar
/// de 300 ms. A linha no pé vai e volta.
class FolhaCarregando extends StatefulWidget {
  const FolhaCarregando({super.key, required this.proporcao});

  final double proporcao;

  @override
  State<FolhaCarregando> createState() => _FolhaCarregandoState();
}

class _FolhaCarregandoState extends State<FolhaCarregando>
    with TickerProviderStateMixin {
  // O atraso é o começo da própria animação: 300 ms sem nada, 160 ms entrando.
  late final _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  )..forward();
  late final _linha = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _linha
        ..stop()
        ..value = .5;
    } else if (!_linha.isAnimating) {
      _linha.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _entrada.dispose();
    _linha.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _entrada,
      builder: (context, child) => Opacity(
        opacity: ((_entrada.value - 300 / 460) * 460 / 160).clamp(0.0, 1.0),
        child: child,
      ),
      child: AspectRatio(
        aspectRatio: widget.proporcao,
        child: ColoredBox(
          color: cores.surface,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: AnimatedBuilder(
              animation: _linha,
              builder: (context, _) => FractionallySizedBox(
                widthFactor: 1,
                child: Align(
                  alignment: Alignment(
                    Curves.easeInOut.transform(_linha.value) * 2 - 1,
                    0,
                  ),
                  child: FractionallySizedBox(
                    widthFactor: .35,
                    child: SizedBox(
                      height: 2,
                      child: ColoredBox(color: cores.primary),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Folha com a mesma composição para abrindo e erro ao abrir.
class TelaDeAbertura extends StatelessWidget {
  const TelaDeAbertura({
    super.key,
    required this.texto,
    this.voltar,
    this.carregando = false,
    this.acoes = const [],
  });

  final String texto;
  final Widget? voltar;
  final bool carregando;
  final List<Widget> acoes;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final margem = telefone(context) ? 12.0 : 16.0;
    final altura = MediaQuery.sizeOf(context).height * .4;
    return Stack(
      children: [
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (carregando)
                  SizedBox(
                    height: altura,
                    child: const FolhaCarregando(proporcao: 2 / 3),
                  )
                else
                  // Sem carregar, uma folha pequena de canto dobrado basta.
                  CustomPaint(size: const Size(64, 92), painter: _Dobra(cores)),
                const SizedBox(height: 20),
                Text(
                  texto,
                  textAlign: TextAlign.center,
                  style: letra(15, 600).copyWith(color: cores.onSurface),
                ),
                if (acoes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: acoes,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (voltar != null)
          SafeArea(
            child: Padding(
              padding: EdgeInsets.all(margem),
              child: Superficie(child: voltar!),
            ),
          ),
      ],
    );
  }
}

/// Uma folha em branco com o canto dobrado, no lugar da página ilegível.
class PaginaDanificada extends StatelessWidget {
  const PaginaDanificada({
    super.key,
    required this.numero,
    required this.proporcao,
    required this.ultima,
    required this.aoPular,
    required this.aoTentar,
  });

  final int numero;
  final double proporcao;
  final bool ultima;
  final VoidCallback aoPular;
  final VoidCallback aoTentar;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: AspectRatio(
          aspectRatio: proporcao,
          child: CustomPaint(
            painter: _Dobra(cores),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        tr('A página {0} está danificada.', [numero]),
                        style: letra(15, 600).copyWith(color: cores.onSurface),
                      ),
                      const SizedBox(height: 20),
                      BotaoDeTexto(
                        ultima ? tr('Voltar uma página') : tr('Pular página'),
                        cheio: true,
                        aoTocar: aoPular,
                      ),
                      const SizedBox(height: 8),
                      Material(
                        type: MaterialType.transparency,
                        child: BotaoDeTexto(
                          tr('Tentar de novo'),
                          aoTocar: aoTentar,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dobra extends CustomPainter {
  const _Dobra(this.cores);

  final ColorScheme cores;

  @override
  void paint(Canvas canvas, Size size) {
    final d = math.min(48.0, size.width * .16);
    final folha = Path()
      ..lineTo(size.width - d, 0)
      ..lineTo(size.width, d)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(folha, Paint()..color = cores.surface);
    canvas.drawPath(
      folha,
      Paint()
        ..color = cores.outlineVariant
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - d, 0)
        ..lineTo(size.width - d, d)
        ..lineTo(size.width, d)
        ..close(),
      Paint()..color = cores.error,
    );
  }

  @override
  bool shouldRepaint(_Dobra antigo) => antigo.cores != cores;
}

/// Na primeira leitura no Android: onde tocar. Não recebe toques.
class ZonasDeToque extends StatelessWidget {
  const ZonasDeToque({super.key, this.rtl = false});

  /// No mangá a esquerda avança.
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    Widget zona(
      int parte,
      String nome, {
      String? extra,
      bool filete = false,
    }) => Expanded(
      flex: parte,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: filete
              ? Border.symmetric(
                  vertical: BorderSide(color: cores.outlineVariant),
                )
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(nome, style: letra(18, 750).copyWith(color: cores.onSurface)),
            if (extra != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
                child: Text(
                  extra,
                  textAlign: TextAlign.center,
                  style: letra(13, 450).copyWith(color: cores.onSurfaceVariant),
                ),
              ),
          ],
        ),
      ),
    );
    return ColoredBox(
      color: Colors.black.withValues(alpha: .72),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          zona(3, rtl ? tr('Avançar') : tr('Voltar')),
          zona(4, tr('Menu'), extra: tr('Toque para começar'), filete: true),
          zona(3, rtl ? tr('Voltar') : tr('Avançar')),
        ],
      ),
    );
  }
}

/// O que a pessoa escolheu no fim da edição.
enum DepoisDoFim { proxima, sair }

/// Pedido de avançar na última página: faixa à direita no computador, folha
/// inferior no telefone. Fechar devolve nulo.
Future<DepoisDoFim?> mostrarFimDeEdicao(
  BuildContext context, {
  required Acervo? acervo,
  required Obra? proxima,
  required bool temVolta,
  bool rtl = false,
}) {
  final tema = Theme.of(context);
  final baixo = telefone(context);
  return showGeneralDialog<DepoisDoFim>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('Fechar'),
    barrierColor: Colors.black.withValues(alpha: .6),
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300),
    transitionBuilder: (context, animacao, _, child) => SlideTransition(
      position: animacao.drive(
        Tween(
          begin: baixo ? const Offset(0, 1) : const Offset(0, .05),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
      ),
      child: child,
    ),
    pageBuilder: (context, _, _) {
      final cores = tema.colorScheme;
      void sair(DepoisDoFim escolha) => Navigator.of(context).pop(escolha);
      // Com letra grande a capa vai em cima e os botões ganham a largura.
      final aoLado = baixo && MediaQuery.textScalerOf(context).scale(1) <= 1.3;
      final titulo = Text(
        tr('Fim da edição'),
        style: letra(20, 800, espaco: -.01).copyWith(color: cores.onSurface),
      );
      // Na tela deitada a capa encolhe para os botões caberem.
      final alto = math.min(
        baixo ? 132.0 : 240.0,
        MediaQuery.sizeOf(context).height * .34,
      );
      final capa = proxima == null || acervo == null
          ? null
          : SizedBox(
              width: alto * 2 / 3,
              height: alto,
              child: Capa(acervo, proxima),
            );
      final numero = proxima?.nome.numero;
      final botoes = <Widget>[
        if (proxima != null) ...[
          Text(
            proxima.nome.titulo,
            textAlign: aoLado ? TextAlign.start : TextAlign.center,
            style: letra(15, 700).copyWith(color: cores.onSurface),
          ),
          const SizedBox(height: 12),
          BotaoDeTexto(
            numero == null
                ? tr('Ler a próxima')
                : tr('Ler o número {0}', [numero]),
            cheio: true,
            autofoco: true,
            aoTocar: () => sair(DepoisDoFim.proxima),
          ),
          const SizedBox(height: 4),
        ],
        BotaoDeTexto(
          temVolta ? tr('Voltar à biblioteca') : tr('Abrir outro'),
          cheio: proxima == null,
          autofoco: proxima == null,
          aoTocar: () => sair(DepoisDoFim.sair),
        ),
      ];
      final acoes = Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: aoLado
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: botoes,
        ),
      );
      final corpo = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: baixo
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.center,
        children: [
          if (baixo)
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: cores.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          titulo,
          const SizedBox(height: 20),
          if (aoLado)
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (capa != null) ...[capa, const SizedBox(width: 16)],
                Expanded(child: acoes),
              ],
            )
          else ...[
            if (capa != null) ...[capa, const SizedBox(height: 16)],
            acoes,
          ],
        ],
      );
      // Avançar de novo não faz nada: a roda não pula de edição sozinha.
      return Theme(
        data: tema,
        child: CallbackShortcuts(
          bindings: {
            // A seta de voltar fecha; a de avançar não faz nada.
            SingleActivator(
              rtl
                  ? LogicalKeyboardKey.arrowRight
                  : LogicalKeyboardKey.arrowLeft,
            ): () => Navigator.of(context)
                .pop(),
            SingleActivator(
              rtl
                  ? LogicalKeyboardKey.arrowLeft
                  : LogicalKeyboardKey.arrowRight,
            ): () {},
          },
          child: Focus(
            autofocus: true,
            child: Align(
              alignment: baixo ? Alignment.bottomCenter : Alignment.center,
              child: Padding(
                padding: EdgeInsets.all(baixo ? 0 : 16),
                child: SizedBox(
                  width: baixo ? double.infinity : 360,
                  child: Material(
                    color: cores.surfaceContainer,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: baixo
                          ? const BorderRadius.vertical(
                              top: Radius.circular(28),
                            )
                          : BorderRadius.circular(24),
                      side: baixo
                          ? BorderSide.none
                          : BorderSide(color: cores.outlineVariant),
                    ),
                    child: SafeArea(
                      top: false,
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          baixo ? 12 : 24,
                          20,
                          20,
                        ),
                        child: corpo,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
