import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/aparencia.dart';
import 'package:nexusreader/biblioteca/inicio.dart';
import 'package:nexusreader/estilos/controle.dart';
import 'package:nexusreader/estilos/textos.dart';
import 'package:nexusreader/main.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Caminhos extends PathProviderPlatform {
  _Caminhos(this.base);
  final String base;
  @override
  Future<String?> getApplicationCachePath() async => base;
}

const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

/// Inglês e espanhol, que são mais compridos, em largura de telefone: nada
/// estoura, e a troca de idioma vale na hora.
void main() {
  setUpAll(() async {
    for (final (familia, arquivo) in const [
      ('Figtree', 'Figtree.ttf'),
      ('Barlow', 'BarlowSemiCondensed-Bold.ttf'),
      ('Comic', 'ComicNeue.ttf'),
      ('Grandstander', 'Grandstander-Italic.ttf'),
    ]) {
      final f = FontLoader(familia)
        ..addFont(rootBundle.load('assets/fonts/$arquivo'));
      await f.load();
    }
  });

  test('plural e sentidos separados', () {
    idiomaAtual = 'en';
    addTearDown(() => idiomaAtual = 'pt');
    expect(trn(1, '{0} como lida', '{0} como lidas', [1]), '1 as read');
    expect(tr('Todas|páginas'), 'All');
    idiomaAtual = 'pt';
    expect(tr('Todas|páginas'), 'Todas');
  });

  for (final idioma in ['en', 'es']) {
    testWidgets('leitor em $idioma no telefone', (t) async {
      final pasta = Directory.systemTemp.createTempSync('frames_idioma');
      addTearDown(() {
        try {
          pasta.deleteSync(recursive: true);
        } catch (_) {}
      });
      final zip = Archive();
      for (var i = 1; i <= 3; i++) {
        zip.addFile(ArchiveFile.bytes('p$i.png', base64Decode(_png)));
      }
      final cbz = File('${pasta.path}/tres.cbz')
        ..writeAsBytesSync(ZipEncoder().encode(zip));
      SharedPreferences.setMockInitialValues({
        'visual': jsonEncode({'idioma': idioma}),
      });
      t.view
        ..physicalSize = const Size(360, 760)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      Future<void> assentar() async {
        for (var i = 0; i < 8; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await t.pump(const Duration(milliseconds: 150));
        }
        expect(t.takeException(), isNull);
      }

      await t.pumpWidget(NexusReader(initialPath: cbz.path));
      await assentar();
      await assentar();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await assentar();
      for (final item in ['Virar página…', 'Ir para a página…']) {
        final mouse = TestPointer(2, PointerDeviceKind.mouse);
        await t.sendEventToBinding(
          mouse.down(const Offset(180, 300), buttons: kSecondaryMouseButton),
        );
        await t.sendEventToBinding(mouse.up());
        await assentar();
        await t.ensureVisible(find.text(tr(item)));
        await t.pump();
        await t.tap(find.text(tr(item)));
        await assentar();
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await assentar();
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  }

  for (final jeito in Jeito.values) {
    for (final comAcervo in [true, false]) {
      testWidgets('$jeito em en e es, acervo $comAcervo', (t) async {
        final pasta = Directory.systemTemp.createTempSync('frames_idioma');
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
          if (comAcervo)
            'bibliotecas': jsonEncode({
              'v': 1,
              'lista': [
                {
                  'id': 'a',
                  'nome': 'HQs',
                  'direcao': 'ocidental',
                  'pastas': ['${pasta.path}/q'],
                },
              ],
            }),
        });
        t.view
          ..physicalSize = const Size(360, 760)
          ..devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final ap = Aparencia()..escolherTema(jeito);
        await t.pumpWidget(NexusReader(aparencia: ap));
        Future<void> assentar() async {
          for (var i = 0; i < 4; i++) {
            await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)),
            );
            await t.pump(const Duration(milliseconds: 500));
          }
          expect(t.takeException(), isNull);
        }

        await assentar();
        for (final idioma in ['en', 'es']) {
          ap.mudar('idioma', idioma);
          await assentar();
          final c = t.state(find.byType(Inicio)) as Controle;
          for (final secao in Secao.values) {
            c.ir(secao);
            await assentar();
          }
          if (comAcervo) {
            c.ir(Secao.ajustes);
            await assentar();
            expect(
              find.text(idioma == 'en' ? 'Settings' : 'Ajustes'),
              findsWidgets,
            );
            expect(find.text('Configurações'), findsNothing);
          }
          c.ir(Secao.lendo);
          await assentar();
        }
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 2));
      });
    }
  }
}
