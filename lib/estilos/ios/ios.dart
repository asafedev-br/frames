/// Tema iOS: barra de abas translúcida no telefone, barra lateral como a do
/// iPad no computador, título grande que encolhe, listas agrupadas, folhas,
/// controle segmentado e gesto de voltar.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActionSheet,
        CupertinoActionSheetAction,
        CupertinoButton,
        CupertinoIcons,
        CupertinoNavigationBarBackButton,
        CupertinoPage,
        CupertinoSearchTextField,
        CupertinoSlider,
        CupertinoSliverNavigationBar,
        CupertinoSlidingSegmentedControl,
        CupertinoSwitch,
        showCupertinoModalPopup;
import 'package:material_ui/material_ui.dart';

import '../../acervo/acervo.dart';
import '../../apoio.dart';
import '../../atualizacao.dart';
import '../../aparencia.dart';
import '../../aparencia/painel.dart' show EsbocoDoTema;
import '../../biblioteca/capa.dart';
import '../../biblioteca/enfeites.dart' show NaPrateleira;
import '../../tema.dart';
import '../comum.dart';
import '../controle.dart';
import '../estilo.dart';
import '../perfil.dart';
import '../textos.dart';
import 'cores_ios.dart';

part 'ajustes.dart';
part 'pecas.dart';
part 'telas.dart';

class EstiloIos extends EstiloDoApp {
  const EstiloIos();

  @override
  bool get ajustesEmTela => true;

  @override
  Widget casca(BuildContext context, Controle c, Size tela) => ComImpressao(
    impressao: const Impressao(papel: 'liso', raio: 8),
    child: _CascaIos(c, largo: telaLarga(tela)),
  );

  @override
  Widget inicio(BuildContext context, Controle c) => _InicioIos(c);

  @override
  Widget biblioteca(BuildContext context, Controle c) => _BibliotecaIos(c);

  @override
  Widget serie(BuildContext context, Controle c, String nome) =>
      _SerieIos(c, nome);

  @override
  Widget ajustes(BuildContext context, Controle c) => _AjustesIos(c);

  @override
  Widget vazio(BuildContext context, Controle c) => _VazioIos(c);

  @override
  Future<void> folha(BuildContext context, String titulo, List<Acao> acoes) =>
      _folhaDeAcoes(context, titulo, acoes);
}

class _CascaIos extends StatelessWidget {
  const _CascaIos(this.c, {required this.largo});

  final Controle c;
  final bool largo;

  Widget _raiz(BuildContext context) {
    const estilo = EstiloIos();
    if (c.secao == Secao.ajustes) return estilo.ajustes(context, c);
    if (c.acervo.bibliotecas.isEmpty) return estilo.vazio(context, c);
    if (c.obras.isEmpty) return _SemNadaIos(c);
    return c.secao == Secao.lendo
        ? estilo.inicio(context, c)
        : estilo.biblioteca(context, c);
  }

  @override
  Widget build(BuildContext context) {
    final temBiblioteca = c.acervo.bibliotecas.isNotEmpty;
    final pilha = Pilha(
      c: c,
      // Como no iPhone, trocar de aba não anima. O contexto de dentro traz o
      // tema e as medidas de baixo da barra.
      raiz: KeyedSubtree(
        key: ValueKey(
          '$temBiblioteca ${switch (c.secao) {
            Secao.lendo => 'inicio',
            Secao.ajustes => 'ajustes',
            _ => 'biblioteca',
          }}',
        ),
        child: Builder(builder: _raiz),
      ),
      serie: (nome) => _SerieIos(c, nome),
      pagina: (chave, tela) => CupertinoPage<void>(key: chave, child: tela),
    );
    return Scaffold(
      // As telas passam por baixo da barra de abas, que é translúcida.
      extendBody: true,
      body: largo && temBiblioteca
          ? Row(
              children: [
                _Lateral(c),
                Expanded(child: pilha),
              ],
            )
          : pilha,
      bottomNavigationBar: !largo && temBiblioteca ? _BarraDeAbas(c) : null,
    );
  }
}

/// Vidro: desfoca o que passa por trás.
class _Vidro extends StatelessWidget {
  const _Vidro({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final forma = BorderRadius.circular(100);
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: forma,
          boxShadow: const [
            BoxShadow(
              color: Color(0x26000000),
              blurRadius: 28,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: _comDesfoque(
          context,
          forma,
          DecoratedBox(
            decoration: BoxDecoration(
              color: cores.surfaceContainer.withValues(
                alpha: _noToque(context) ? .97 : .72,
              ),
              borderRadius: forma,
              border: Border.all(color: cores.onSurface.withValues(alpha: .08)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _comDesfoque(BuildContext context, BorderRadius forma, Widget filho) =>
      _noToque(context)
      ? filho
      : ClipRRect(
          borderRadius: forma,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: filho,
          ),
        );
}

/// No telefone e no tablet o desfoque derruba os quadros.
bool _noToque(BuildContext context) => switch (Theme.of(context).platform) {
  TargetPlatform.android || TargetPlatform.iOS => true,
  _ => false,
};

/// Três abas numa cápsula e a busca num círculo à parte.
class _BarraDeAbas extends StatelessWidget {
  const _BarraDeAbas(this.c);

  final Controle c;

  static List<(Secao, IconData, String)> get _abas => [
    (Secao.lendo, CupertinoIcons.house_fill, Textos.inicio),
    (Secao.biblioteca, CupertinoIcons.square_stack_fill, Textos.biblioteca),
    (Secao.ajustes, CupertinoIcons.gear_alt_fill, Textos.configuracoes),
  ];

  Widget _aba(BuildContext context, int i, int atual) {
    final cores = Theme.of(context).colorScheme;
    final (secao, icone, nome) = _abas[i];
    final cor = atual == i ? cores.primary : cores.onSurface;
    return Semantics(
      button: true,
      selected: atual == i,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => c.ir(secao),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: 22, color: cor),
              const SizedBox(height: 2),
              Text(
                nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: letra(10.5, 700).copyWith(color: cor),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final atual = switch (c.secao) {
      Secao.lendo => 0,
      Secao.ajustes => 2,
      _ => 1,
    };
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Row(
                children: [
                  Expanded(
                    child: _Vidro(
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Stack(
                          children: [
                            // O realce desliza de uma aba para a outra.
                            Positioned.fill(
                              child: AnimatedAlign(
                                alignment: Alignment(atual - 1.0, 0),
                                duration: const Duration(milliseconds: 320),
                                curve: const Cubic(.2, .9, .2, 1),
                                child: FractionallySizedBox(
                                  widthFactor: 1 / 3,
                                  heightFactor: 1,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: cores.onSurface.withValues(
                                        alpha: .09,
                                      ),
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                for (var i = 0; i < _abas.length; i++)
                                  Expanded(child: _aba(context, i, atual)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _Vidro(
                    child: Semantics(
                      button: true,
                      label: Textos.buscar,
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: c.buscar,
                        child: SizedBox.square(
                          dimension: 60,
                          child: Icon(
                            CupertinoIcons.search,
                            color: cores.onSurface,
                          ),
                        ),
                      ),
                    ),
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

/// Barra lateral flutuante, como no iPad.
class _Lateral extends StatelessWidget {
  const _Lateral(this.c);

  final Controle c;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final series = c.series;
    final nomes = series.keys.toList();
    final atual = c.acervo.atual;
    Widget item(
      IconData icone,
      String nome,
      VoidCallback aoTocar, {
      bool ativo = false,
      String? contagem,
      VoidCallback? aoSegurar,
    }) => Semantics(
      selected: ativo,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 1),
        child: Material(
          color: ativo
              ? cores.onSurface.withValues(alpha: .09)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: aoTocar,
            onLongPress: aoSegurar,
            onSecondaryTap: aoSegurar,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    Icon(icone, size: 20, color: cores.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: letra(14.5, ativo ? 700 : 500).copyWith(
                          color: ativo ? cores.primary : cores.onSurface,
                        ),
                      ),
                    ),
                    if (contagem != null)
                      Text(
                        contagem,
                        style: letra(
                          13,
                          500,
                        ).copyWith(color: cores.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Widget grupo(String nome) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 6),
      child: Text(
        nome,
        style: letra(12.5, 700).copyWith(color: cores.onSurfaceVariant),
      ),
    );
    return SafeArea(
      right: false,
      child: Container(
        width: 264 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.3),
        margin: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cores.surfaceContainer.withValues(alpha: .9),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: cores.onSurface.withValues(alpha: .08)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 24,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(10, 18, 10, 10),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                      child: Text('Frames', style: letra(22, 850)),
                    ),
                    item(CupertinoIcons.search, Textos.buscar, c.buscar),
                    item(
                      CupertinoIcons.house,
                      Textos.inicio,
                      () => c.ir(Secao.lendo),
                      ativo: c.secao == Secao.lendo,
                    ),
                    item(
                      CupertinoIcons.square_stack,
                      Textos.biblioteca,
                      () => c.ir(Secao.biblioteca),
                      ativo:
                          c.secao != Secao.lendo &&
                          c.secao != Secao.ajustes &&
                          c.serie == null,
                    ),
                    item(
                      CupertinoIcons.gear,
                      Textos.configuracoes,
                      () => c.ir(Secao.ajustes),
                      ativo: c.secao == Secao.ajustes,
                    ),
                    grupo(Textos.bibliotecas),
                    for (final b in <Biblioteca?>[
                      null,
                      ...c.acervo.bibliotecas,
                    ])
                      item(
                        b == null
                            ? CupertinoIcons.tray_2
                            : CupertinoIcons.folder,
                        b?.nome ?? Textos.tudo,
                        () => c.trocar(b?.id),
                        ativo: atual?.id == b?.id,
                        contagem: '${c.acervo.obrasDe(b?.id).length}',
                        aoSegurar: b == null
                            ? null
                            : () => unawaited(
                                _folhaDeAcoes(
                                  context,
                                  b.nome,
                                  c.acoesDaBiblioteca(b),
                                ),
                              ),
                      ),
                    item(
                      CupertinoIcons.plus,
                      Textos.novaBiblioteca,
                      () => unawaited(c.editarBiblioteca(null)),
                    ),
                    if (nomes.isNotEmpty) grupo(Textos.series),
                    for (final nome in nomes)
                      item(
                        CupertinoIcons.book,
                        nome,
                        () => c.ir(Secao.biblioteca, serie: nome),
                        ativo: c.serie == nome,
                        contagem: '${series[nome]!.length}',
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                child: PerfilFlutuante(
                  aparencia: c.aparencia,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        AvatarDoPerfil(aparencia: c.aparencia),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            c.aparencia.texto('apelido').trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: letra(14, 650),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
