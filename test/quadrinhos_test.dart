import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/aparencia.dart';
import 'package:nexusreader/biblioteca/inicio.dart';
import 'package:nexusreader/estilos/controle.dart';
import 'package:nexusreader/leitor/leitor.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Caminhos extends PathProviderPlatform {
  _Caminhos(this.base);
  final String base;
  @override
  Future<String?> getApplicationCachePath() async => base;
}

/// O que só o tema Quadrinhos tem: ficha, folha, ler pela ficha e o carimbo do
/// fim de edição.
void main() {
  testWidgets('ficha, folha, ler pela ficha e Esc', (t) async {
    final pasta = Directory.systemTemp.createTempSync('frames_gibi');
    addTearDown(() {
      try {
        pasta.deleteSync(recursive: true);
      } catch (_) {}
    });
    PathProviderPlatform.instance = _Caminhos(pasta.path);
    for (final nome in ['Azul 1', 'Azul 2']) {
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
        ],
      }),
    });
    t.view
      ..physicalSize = const Size(1440, 900)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final acervo = Acervo();
    addTearDown(acervo.dispose);
    final ap = Aparencia()..escolherTema(Jeito.quadrinhos);
    addTearDown(ap.dispose);
    await t.runAsync(acervo.carregar);
    await t.pumpWidget(
      ComAparencia(
        aparencia: ap,
        child: MaterialApp(
          theme: ap.temaClaro,
          home: Inicio(acervo: acervo),
        ),
      ),
    );
    Future<void> assentar() async {
      for (var i = 0; i < 4; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await t.pump(const Duration(milliseconds: 600));
      }
      expect(t.takeException(), isNull);
    }

    await assentar();
    final c = t.state(find.byType(Inicio)) as Controle;
    c.ir(Secao.biblioteca, serie: 'Azul');
    await assentar();
    final ficha = find.bySemanticsLabel(RegExp('^Ficha de Azul 1'));
    await t.tap(ficha.first);
    await assentar();
    expect(find.text('Ainda por ler...'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await assentar();
    expect(find.text('Ainda por ler...'), findsNothing);
    // Esc fecha só o que está por cima: a série continua.
    expect(c.serie, 'Azul');

    await t.tap(find.textContaining('Ordenar').first);
    await assentar();
    expect(find.text('Adicionadas por último'), findsOneWidget);
    await t.tap(find.text('Adicionadas por último'));
    await assentar();
    expect(c.ordem, Ordem.adicionadas);

    await t.tap(ficha.first);
    await assentar();
    await t.tap(find.text('Ler'));
    await assentar();
    expect(find.byType(Leitor), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
