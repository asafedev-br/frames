/// Tema Prancheta: a mesa de quem desenha. A régua é o menu, as capas ficam
/// presas com fita no papel quadriculado, e o que ainda não foi lido está só
/// no lápis azul: a cor desce pela capa conforme a leitura anda.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../acervo/acervo.dart';
import '../../biblioteca/capa.dart';
import '../../biblioteca/icones.dart' show Marca;
import '../../biblioteca/icones_novos.dart';
import '../../tema.dart';
import '../comum.dart';
import '../controle.dart';
import '../estilo.dart';
import '../kit.dart';
import '../perfil.dart';
import '../textos.dart';

part 'pecas.dart';
part 'telas.dart';

class EstiloPrancheta extends EstiloDoApp {
  const EstiloPrancheta();

  @override
  bool get ajustesEmTela => true;

  @override
  Widget casca(BuildContext context, Controle c, Size tela) => ComImpressao(
    impressao: const Impressao(papel: 'liso', raio: 1),
    child: _CascaPrancheta(c, tela),
  );

  @override
  Widget inicio(BuildContext context, Controle c) => _InicioPrancheta(c);

  @override
  Widget biblioteca(BuildContext context, Controle c) =>
      _BibliotecaPrancheta(c);

  @override
  Widget serie(BuildContext context, Controle c, String nome) =>
      _SeriePrancheta(c, nome);

  @override
  Widget ajustes(BuildContext context, Controle c) => _AjustesPrancheta(c);

  @override
  Widget vazio(BuildContext context, Controle c) => _VazioPrancheta(c);

  @override
  Future<void> folha(BuildContext context, String titulo, List<Acao> acoes) =>
      _vegetal(context, titulo, acoes);
}

/// Régua de pé ao lado; no telefone em pé ela deita embaixo.
bool _reguaDePe(Size t) =>
    telaLarga(t) || (t.width >= 600 && t.width > t.height);

/// O lápis vermelho das correções.
Color _vermelho(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light
    ? const Color(0xFFC93A2B)
    : const Color(0xFFFF8375);

class _CascaPrancheta extends StatelessWidget {
  const _CascaPrancheta(this.c, this.tela);

  final Controle c;
  final Size tela;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final tem = c.acervo.bibliotecas.isNotEmpty;
    final dePe = _reguaDePe(tela);
    final pilha = Pilha(
      c: c,
      raiz: _Papel(
        child: SafeArea(
          left: !(dePe && tem),
          bottom: false,
          child: Chegada(
            key: ValueKey((
              tem,
              destinos.indexWhere((d) => destinoAtual(c, d.$1)),
            )),
            child: Builder(
              builder: (context) => raizDoTema(
                context,
                c,
                const EstiloPrancheta(),
                semNada: (_) => _SemNadaPrancheta(c),
                recentes: (_) => _RecentesPrancheta(c),
              ),
            ),
          ),
        ),
      ),
      serie: (nome) => _SeriePrancheta(c, nome),
      pagina: (chave, tela) => MaterialPage<void>(key: chave, child: tela),
    );
    return Scaffold(
      backgroundColor: cores.surface,
      body: tem && dePe
          ? Row(
              children: [
                _ReguaDePe(c, baixa: tela.height < 560),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeLeft: true,
                    child: pilha,
                  ),
                ),
              ],
            )
          : pilha,
      bottomNavigationBar: tem && !dePe ? _ReguaDeitada(c) : null,
    );
  }
}

/// A folha quadriculada em azul claro, parada atrás do que rola.
class _Papel extends StatelessWidget {
  const _Papel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Material(
      color: cores.surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _Quadriculado(
                cores.outlineVariant.withValues(
                  alpha: cores.brightness == Brightness.light ? .32 : .45,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _Quadriculado extends CustomPainter {
  _Quadriculado(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = cor
      ..strokeWidth = 1;
    for (var x = 31.5; x < s.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, s.height), p);
    }
    for (var y = 31.5; y < s.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(s.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_Quadriculado a) => a.cor != cor;
}

/// Os traços da régua, na borda encostada no papel.
class _Tracos extends CustomPainter {
  _Tracos(this.cor, this.borda, {required this.dePe});

  final Color cor;
  final Color borda;
  final bool dePe;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = cor
      ..strokeWidth = 1;
    final fim = dePe ? s.height : s.width;
    var i = 0;
    for (var d = 6.5; d < fim; d += 7) {
      final t = i % 10 == 0
          ? 18.0
          : i % 5 == 0
          ? 12.0
          : 7.0;
      dePe
          ? canvas.drawLine(Offset(s.width - t, d), Offset(s.width, d), p)
          : canvas.drawLine(Offset(d, 0), Offset(d, t), p);
      i++;
    }
    final b = Paint()
      ..color = borda
      ..strokeWidth = 1.5;
    dePe
        ? canvas.drawLine(
            Offset(s.width - .75, 0),
            Offset(s.width - .75, s.height),
            b,
          )
        : canvas.drawLine(const Offset(0, .75), Offset(s.width, .75), b);
  }

  @override
  bool shouldRepaint(_Tracos a) => a.cor != cor || a.borda != borda;
}

/// O cursor vermelho que corre pela régua.
class _Cursor extends CustomPainter {
  _Cursor(this.cor, {required this.dePe});

  final Color cor;
  final bool dePe;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = cor;
    final forma = Path();
    if (dePe) {
      forma
        ..moveTo(0, 0)
        ..lineTo(s.width - 9, 0)
        ..lineTo(s.width, s.height / 2)
        ..lineTo(s.width - 9, s.height)
        ..lineTo(0, s.height);
    } else {
      forma
        ..moveTo(0, s.height)
        ..lineTo(0, 9)
        ..lineTo(s.width / 2, 0)
        ..lineTo(s.width, 9)
        ..lineTo(s.width, s.height);
    }
    canvas.drawPath(forma..close(), p);
  }

  @override
  bool shouldRepaint(_Cursor a) => a.cor != cor;
}

class _ReguaDePe extends StatelessWidget {
  const _ReguaDePe(this.c, {required this.baixa});

  final Controle c;
  final bool baixa;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final bordas = MediaQuery.paddingOf(context);
    final atual = destinos.indexWhere((d) => destinoAtual(c, d.$1));
    return Container(
      color: cores.surfaceContainer,
      width: (baixa ? 96 : 124) + bordas.left,
      child: CustomPaint(
        painter: _Tracos(cores.outline, cores.outline, dePe: true),
        child: SafeArea(
          right: false,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: LayoutBuilder(
              builder: (context, caixa) {
                final topo = baixa ? 6.0 : 84.0;
                final item = baixa
                    ? ((caixa.maxHeight - topo) / 4).clamp(52.0, 86.0)
                    : 88.0;
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: caixa.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SizedBox(
                          height: topo + item * 4,
                          child: Stack(
                            children: [
                              if (!baixa)
                                const Positioned(
                                  left: 0,
                                  right: 22,
                                  top: 22,
                                  child: Center(child: Marca(tamanho: 42)),
                                ),
                              AnimatedPositioned(
                                duration: breve(context, 320),
                                curve: Curves.easeInOutCubicEmphasized,
                                top: topo + item * atual + item / 2 - 9,
                                right: 0,
                                width: 30,
                                height: 18,
                                child: CustomPaint(
                                  painter: _Cursor(
                                    _vermelho(context),
                                    dePe: true,
                                  ),
                                ),
                              ),
                              for (final (i, d) in destinos.indexed)
                                Positioned(
                                  left: 0,
                                  right: 30,
                                  top: topo + item * i,
                                  height: item,
                                  child: _Marca(c, d, baixa: baixa),
                                ),
                            ],
                          ),
                        ),
                        if (!baixa)
                          Padding(
                            padding: const EdgeInsets.only(
                              right: 22,
                              bottom: 16,
                            ),
                            child: Column(children: _pastasEPerfil(context, c)),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

List<Widget> _pastasEPerfil(BuildContext context, Controle c) => [
  IconButton(
    tooltip: Textos.pastasEArquivos,
    icon: const IconeNovo(Glifo.pasta),
    onPressed: () =>
        unawaited(_vegetal(context, Textos.pastasEArquivos, c.acoesDePastas())),
  ),
  PerfilFlutuante(
    aparencia: c.aparencia,
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: AvatarDoPerfil(aparencia: c.aparencia),
    ),
  ),
];

/// Um lugar da régua.
class _Marca extends StatelessWidget {
  const _Marca(this.c, this.destino, {this.baixa = false});

  final Controle c;
  final (Secao, Glifo, String) destino;
  final bool baixa;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final (secao, glifo, nome) = destino;
    final atual = destinoAtual(c, secao);
    return Tocavel(
      selecionado: atual,
      aoTocar: () => c.ir(secao),
      builder: (context, aceso) {
        final cor = atual
            ? cores.primary
            : aceso
            ? cores.onSurface
            : cores.onSurfaceVariant;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconeNovo(glifo, cor: cor, ativo: atual, tamanho: baixa ? 20 : 25),
            SizedBox(height: baixa ? 2 : 5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  nome,
                  maxLines: 1,
                  style: letra(13, atual ? 750 : 600).copyWith(color: cor),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ReguaDeitada extends StatelessWidget {
  const _ReguaDeitada(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final atual = destinos.indexWhere((d) => destinoAtual(c, d.$1));
    return ColoredBox(
      color: cores.surfaceContainer,
      child: CustomPaint(
        painter: _Tracos(cores.outline, cores.outline, dePe: false),
        child: SafeArea(
          top: false,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: LayoutBuilder(
              builder: (context, caixa) {
                final w = caixa.maxWidth / 4;
                return SizedBox(
                  height: 24 + MediaQuery.textScalerOf(context).scale(56),
                  child: Stack(
                    children: [
                      AnimatedPositioned(
                        duration: breve(context, 320),
                        curve: Curves.easeInOutCubicEmphasized,
                        left: w * atual + w / 2 - 8,
                        top: 0,
                        width: 16,
                        height: 25,
                        child: CustomPaint(
                          painter: _Cursor(_vermelho(context), dePe: false),
                        ),
                      ),
                      for (final (i, d) in destinos.indexed)
                        Positioned(
                          left: w * i,
                          width: w,
                          top: 22,
                          bottom: 0,
                          child: _Marca(c, d),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
