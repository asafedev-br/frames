/// Tema Banca: a banca de jornal da esquina. Toldo listrado em cima, placas
/// penduradas como menu, balcão embaixo no telefone, revistas em pé na
/// prateleira atrás da borda de metal e o varal com as próximas leituras.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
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

class EstiloBanca extends EstiloDoApp {
  const EstiloBanca();

  @override
  bool get ajustesEmTela => true;

  @override
  Widget casca(BuildContext context, Controle c, Size tela) => ComImpressao(
    impressao: const Impressao(papel: 'liso', raio: 2),
    // O toldo é escuro nos dois modos.
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: _CascaBanca(c, tela),
    ),
  );

  @override
  Widget inicio(BuildContext context, Controle c) => _InicioBanca(c);

  @override
  Widget biblioteca(BuildContext context, Controle c) => _BibliotecaBanca(c);

  @override
  Widget serie(BuildContext context, Controle c, String nome) =>
      _SerieBanca(c, nome);

  @override
  Widget ajustes(BuildContext context, Controle c) => _AjustesBanca(c);

  @override
  Widget vazio(BuildContext context, Controle c) => _VazioBanca(c);

  @override
  Future<void> folha(BuildContext context, String titulo, List<Acao> acoes) =>
      _recibo(context, titulo, acoes);
}

const _amarelo = Color(0xFFFFD23F);
const _nanquim = Color(0xFF12231E);

/// O esmalte da banca: a cor do tema, escura o bastante para letra branca.
Color _esmalte(BuildContext context) {
  final cores = Theme.of(context).colorScheme;
  if (cores.brightness == Brightness.light) {
    return tomLegivel(cores.primary, const [Color(0xFFFFFFFF)]);
  }
  final hsl = HSLColor.fromColor(cores.primary);
  return hsl
      .withLightness(.19)
      .withSaturation(math.min(hsl.saturation, .55))
      .toColor();
}

/// A outra listra do toldo; à noite, apagada.
Color _lona(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light
    ? const Color(0xFFF6FBF9)
    : const Color(0xFF8FA69D);

/// Sobre o esmalte, o que usa a cor do tema passa a usar o amarelo.
Widget _naFachada(BuildContext context, Widget child) {
  final tema = Theme.of(context);
  return Theme(
    data: tema.copyWith(
      colorScheme: tema.colorScheme.copyWith(
        primary: _amarelo,
        onPrimary: _nanquim,
      ),
    ),
    child: child,
  );
}

/// Telefone deitado: sem altura para o toldo inteiro.
bool _baixa(Size t) => !telaLarga(t) && t.width >= 600 && t.width > t.height;

bool _noTelefone(BuildContext context) {
  final t = MediaQuery.sizeOf(context);
  return !telaLarga(t) && !_baixa(t);
}

class _CascaBanca extends StatelessWidget {
  const _CascaBanca(this.c, this.tela);

  final Controle c;
  final Size tela;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final tem = c.acervo.bibliotecas.isNotEmpty;
    final largo = telaLarga(tela), baixa = _baixa(tela);
    final pilha = Pilha(
      c: c,
      raiz: Material(
        color: cores.surface,
        child: Chegada(
          key: ValueKey((
            tem,
            destinos.indexWhere((d) => destinoAtual(c, d.$1)),
          )),
          child: Builder(
            builder: (context) => raizDoTema(
              context,
              c,
              const EstiloBanca(),
              semNada: (_) => _SemNadaBanca(c),
              recentes: (_) => _RecentesBanca(c),
            ),
          ),
        ),
      ),
      serie: (nome) => _SerieBanca(c, nome),
      pagina: (chave, tela) => MaterialPage<void>(key: chave, child: tela),
    );
    final topo = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: cores.surface,
      body: Column(
        children: [
          if (largo && tem)
            _Fachada(c)
          else if (baixa && tem)
            _FachadaBaixa(c)
          else
            SizedBox(
              height: topo + 20,
              width: double.infinity,
              child: CustomPaint(
                painter: _Toldo(_esmalte(context), _lona(context), cheio: topo),
              ),
            ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: pilha,
            ),
          ),
        ],
      ),
      bottomNavigationBar: tem && !largo && !baixa ? _Balcao(c) : null,
    );
  }
}

/// O letreiro, o toldo e as placas penduradas.
class _Fachada extends StatelessWidget {
  const _Fachada(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final esmalte = _esmalte(context);
    final topo = MediaQuery.paddingOf(context).top;
    const branco = Color(0xFFFFFFFF);
    return Column(
      children: [
        Container(
          color: esmalte,
          padding: EdgeInsets.fromLTRB(32, topo + 10, 24, 10),
          child: Row(
            children: [
              const Marca(tamanho: 36),
              const SizedBox(width: 14),
              Text(
                'Frames',
                style: letra(24, 800, espaco: -.01).copyWith(color: branco),
              ),
              const SizedBox(width: 32),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: _BuscaBanca(c),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                tooltip: Textos.pastasEArquivos,
                color: branco,
                icon: const IconeNovo(Glifo.pasta),
                onPressed: () => unawaited(
                  _recibo(context, Textos.pastasEArquivos, c.acoesDePastas()),
                ),
              ),
              PerfilFlutuante(
                aparencia: c.aparencia,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: _naFachada(
                    context,
                    AvatarDoPerfil(aparencia: c.aparencia),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 90,
          width: double.infinity,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 28,
                child: CustomPaint(painter: _Toldo(esmalte, _lona(context))),
              ),
              Positioned(
                left: 32,
                right: 32,
                top: 16,
                bottom: 0,
                child: FocusTraversalGroup(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (secao, _, nome) in destinos)
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 14),
                            child: _Placa(
                              nome,
                              atual: destinoAtual(c, secao),
                              aoTocar: () => c.ir(secao),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Uma placa em duas correntes. A da tela atual desce e acende.
class _Placa extends StatelessWidget {
  const _Placa(this.nome, {required this.atual, required this.aoTocar});

  final String nome;
  final bool atual;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final esmalte = _esmalte(context);
    final corrente = Theme.of(context).colorScheme.outline;
    return Tocavel(
      selecionado: atual,
      aoTocar: aoTocar,
      builder: (context, aceso) => TweenAnimationBuilder<double>(
        tween: Tween(end: atual ? 24 : (aceso ? 19 : 14)),
        duration: breve(context, 260),
        curve: Curves.easeOutBack,
        builder: (context, desce, _) => CustomPaint(
          painter: _Correntes(corrente, desce.clamp(0, 40)),
          child: Container(
            margin: EdgeInsets.only(top: desce.clamp(0, 40)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
            decoration: BoxDecoration(
              color: atual ? _amarelo : esmalte,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: atual ? _nanquim : const Color(0x4DFFFFFF),
                width: 1.5,
                strokeAlign: BorderSide.strokeAlignInside,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40000000),
                  offset: Offset(0, 4),
                  blurRadius: 6,
                  spreadRadius: -2,
                ),
              ],
            ),
            child: Text(
              nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: letra(
                15,
                750,
              ).copyWith(color: atual ? _nanquim : const Color(0xFFFFFFFF)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Telefone deitado: letreiro baixo com as placas dentro dele.
class _FachadaBaixa extends StatelessWidget {
  const _FachadaBaixa(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final esmalte = _esmalte(context);
    final bordas = MediaQuery.paddingOf(context);
    return Column(
      children: [
        Container(
          color: esmalte,
          padding: EdgeInsets.fromLTRB(
            16 + bordas.left,
            bordas.top + 4,
            8 + bordas.right,
            0,
          ),
          child: Row(
            children: [
              const Marca(tamanho: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  children: [
                    for (final (secao, _, nome) in destinos)
                      Flexible(
                        child: Tocavel(
                          selecionado: destinoAtual(c, secao),
                          aoTocar: () => c.ir(secao),
                          builder: (context, aceso) {
                            final atual = destinoAtual(c, secao);
                            return SizedBox(
                              height: 48,
                              child: Center(
                                widthFactor: 1,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: atual
                                        ? _amarelo
                                        : Color(
                                            aceso ? 0x24FFFFFF : 0x00FFFFFF,
                                          ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    nome,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: letra(14, 700).copyWith(
                                      color: atual
                                          ? _nanquim
                                          : const Color(0xFFFFFFFF),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: Textos.pastasEArquivos,
                color: const Color(0xFFFFFFFF),
                icon: const IconeNovo(Glifo.pasta),
                onPressed: () => unawaited(
                  _recibo(context, Textos.pastasEArquivos, c.acoesDePastas()),
                ),
              ),
              PerfilFlutuante(
                aparencia: c.aparencia,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: _naFachada(
                    context,
                    AvatarDoPerfil(aparencia: c.aparencia, tamanho: 32),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 14,
          width: double.infinity,
          child: CustomPaint(painter: _Toldo(esmalte, _lona(context))),
        ),
      ],
    );
  }
}

/// O balcão: a barra de baixo do telefone, com a borda de metal.
class _Balcao extends StatelessWidget {
  const _Balcao(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final esmalte = _esmalte(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(height: 5, color: _lona(context)),
        Container(
          color: esmalte,
          child: SafeArea(
            top: false,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(
                  children: [
                    for (final (secao, glifo, nome) in destinos)
                      Expanded(child: _item(context, secao, glifo, nome)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _item(BuildContext context, Secao secao, Glifo glifo, String nome) {
    final atual = destinoAtual(c, secao);
    final cor = atual ? _nanquim : const Color(0xFFFFFFFF);
    return Tocavel(
      selecionado: atual,
      aoTocar: () => c.ir(secao),
      builder: (context, aceso) => AnimatedContainer(
        duration: breve(context),
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          color: atual ? _amarelo : _amarelo.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconeNovo(glifo, cor: cor, ativo: atual, tamanho: 23),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                nome,
                maxLines: 1,
                style: letra(12, atual ? 750 : 600).copyWith(color: cor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
