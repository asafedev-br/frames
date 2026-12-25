import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/acervo/nome.dart';
import 'package:nexusreader/biblioteca/capa.dart';

void main() {
  testWidgets('capa sem arte ocupa a caixa 2:3 inteira', (tester) async {
    final obra = Obra(
      '${Directory.systemTemp.path}/nao-existe-qa.cbz',
      const Nome('X', 1),
      DateTime(2026),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(width: 200, height: 300, child: Capa(Acervo(), obra)),
        ),
      ),
    );
    final papel = find.descendant(
      of: find.byType(Capa),
      matching: find.byType(ColoredBox),
    );
    expect(tester.getSize(papel), const Size(200, 300));
  });

  testWidgets('capa sem arte aguenta fonte 200% numa caixa pequena', (
    tester,
  ) async {
    final obra = Obra(
      '${Directory.systemTemp.path}/nao-existe-qa.cbz',
      const Nome('O Espetacular Homem-Aranha', 1001),
      DateTime(2026),
    );
    final acervo = Acervo();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Center(
          child: SizedBox(width: 100, height: 150, child: Capa(acervo, obra)),
        ),
      ),
    );
    // Espera a capa falhar, para o "Não abre" também entrar.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(find.text('Não abre'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
