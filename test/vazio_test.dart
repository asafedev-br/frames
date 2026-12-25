import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/aparencia.dart';
import 'package:nexusreader/aparencia/painel.dart';
import 'package:nexusreader/biblioteca/vazio.dart';
import 'package:nexusreader/estilos/textos.dart';

void main() {
  // Com as letras de verdade: a de teste é muito mais larga.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (familia, arquivo) in [
      ('Barlow', 'BarlowSemiCondensed-Bold.ttf'),
      ('Figtree', 'Figtree.ttf'),
    ]) {
      final bytes = File('assets/fonts/$arquivo').readAsBytesSync();
      await (FontLoader(
        familia,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  testWidgets('tela vazia no telefone: botão à vista e sem falar em arrastar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final aparencia = Aparencia();
    addTearDown(aparencia.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelaVazia(
            aparencia: aparencia,
            aoAdicionar: (_) {},
            aoAbrir: () {},
            aoAparencia: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    // Os testes rodam como Android.
    expect(find.text(Textos.semQuadrinhosNoToque), findsOneWidget);
    expect(find.textContaining('Arraste'), findsNothing);
    expect(
      tester.getBottomLeft(find.text('Adicionar pasta')).dy,
      lessThan(700),
    );
    expect(tester.takeException(), isNull);
  });

  test('miniatura do Quadrinhos pinta sem erro', () {
    final gravador = PictureRecorder();
    EsbocoDoTema(
      Jeito.quadrinhos,
      const ColorScheme.light(),
    ).paint(Canvas(gravador), const Size(150, 94));
    gravador.endRecording().dispose();
  });
}
