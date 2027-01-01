import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/atualizacao.dart';
import 'package:nexusreader/novidades.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> abrir(WidgetTester t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => mostrarNovidades(c),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
  }

  testWidgets('quem atualizou vê uma vez, mesmo em tela pequena', (t) async {
    SharedPreferences.setMockInitialValues({'visual': '{}'});
    t.view
      ..physicalSize = const Size(360, 500)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await abrir(t);
    expect(find.text('Novidades da versão $versao'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.text('Entendi'));
    await t.pumpAndSettle();
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('primeira instalação não mostra nada', (t) async {
    SharedPreferences.setMockInitialValues({});
    await abrir(t);
    expect(find.byType(AlertDialog), findsNothing);
    final g = await SharedPreferences.getInstance();
    expect(g.getString('novidades_vistas'), versao);
  });
}
