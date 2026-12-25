import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/aparencia.dart';
import 'package:nexusreader/biblioteca/inicio.dart';
import 'package:nexusreader/estilos/controle.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Caminhos extends PathProviderPlatform {
  _Caminhos(this.base);
  final String base;
  @override
  Future<String?> getApplicationCachePath() async => base;
}

/// Cada tema, com quadrinhos de verdade no disco: início, biblioteca, série,
/// voltar, busca e configurações.
void main() {
  // Com a letra de verdade as larguras são as do aparelho.
  setUpAll(() async {
    final figtree = FontLoader('Figtree')
      ..addFont(rootBundle.load('assets/fonts/Figtree.ttf'));
    await figtree.load();
  });

  for (final jeito in Jeito.values) {
    for (final tela in const [
      Size(1440, 900),
      Size(390, 844),
      Size(844, 390),
    ]) {
      testWidgets('$jeito navega em $tela', (t) async {
        final pasta = Directory.systemTemp.createTempSync('frames_estilos');
        addTearDown(() {
          try {
            pasta.deleteSync(recursive: true);
          } catch (_) {}
        });
        PathProviderPlatform.instance = _Caminhos(pasta.path);
        for (final nome in ['Azul 1', 'Azul 2', 'Azul 4', 'Verde 1']) {
          File('${pasta.path}/q/$nome.cbz')
            ..createSync(recursive: true)
            ..writeAsBytesSync([0]);
        }
        SharedPreferences.setMockInitialValues({
          'bibliotecas': jsonEncode({
            'v': 1,
            'lista': [
              {
                'id': 'a',
                'nome': 'HQs',
                'direcao': 'ocidental',
                'pastas': ['${pasta.path}/q'],
              },
              {'id': 'b', 'nome': 'Mangá', 'direcao': 'manga', 'pastas': []},
            ],
          }),
        });
        t.view
          ..physicalSize = tela
          ..devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final acervo = Acervo();
        addTearDown(acervo.dispose);
        final ap = Aparencia()..escolherTema(jeito);
        addTearDown(ap.dispose);
        await t.runAsync(acervo.carregar);
        await t.pumpWidget(
          ComAparencia(
            aparencia: ap,
            child: ListenableBuilder(
              listenable: ap,
              builder: (context, _) => MaterialApp(
                theme: ap.temaClaro,
                themeAnimationStyle: AnimationStyle.noAnimation,
                home: Inicio(acervo: acervo),
              ),
            ),
          ),
        );
        Future<void> assentar() async {
          for (var i = 0; i < 3; i++) {
            await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)),
            );
            await t.pump(const Duration(milliseconds: 500));
          }
        }

        Future<void> tocar(Finder alvo) async {
          await t.ensureVisible(alvo);
          await assentar();
          await t.tap(alvo);
          await assentar();
          expect(t.takeException(), isNull);
        }

        await assentar();
        expect(t.takeException(), isNull);
        await tocar(find.text('Biblioteca').hitTestable().first);
        // Abre a série pelo nome e volta pelo sistema.
        // O primeiro "Azul" é a série; os de baixo são edições.
        // Em tela baixa a série pode estar abaixo da dobra.
        if (find.text('Azul').hitTestable().evaluate().isEmpty) {
          await t.drag(
            find.byType(CustomScrollView).hitTestable().first,
            const Offset(0, -260),
          );
          await assentar();
        }
        await tocar(find.text('Azul').hitTestable().first);
        final c = t.state(find.byType(Inicio)) as Controle;
        expect(c.serie, 'Azul');
        await t.binding.handlePopRoute();
        await assentar();
        expect(t.takeException(), isNull);
        expect(c.serie, isNull);
        await tocar(find.text('Configurações').hitTestable().first);
        expect(find.text('Pixel Style'), findsWidgets);
        // Troca de tema com Configurações aberta.
        for (final outro in Jeito.values) {
          ap.escolherTema(outro);
          await assentar();
          expect(t.takeException(), isNull, reason: outro.nome);
          expect(find.text('Pixel Style'), findsWidgets, reason: outro.nome);
        }
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 2));
      });
    }
  }
}
