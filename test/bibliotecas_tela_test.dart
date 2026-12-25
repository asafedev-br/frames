import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/biblioteca/inicio.dart';
import 'package:nexusreader/tema.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final tela in [const Size(1440, 900), const Size(390, 844)]) {
    testWidgets('criar, trocar e remover em ${tela.width}', (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view
        ..physicalSize = tela
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final acervo = Acervo();
      await t.runAsync(() async {
        await acervo.criar('HQs', Direcao.ocidental);
        await acervo.carregar();
      });
      await t.pumpWidget(
        MaterialApp(
          theme: tema(Cores.escuro),
          home: Inicio(acervo: acervo),
        ),
      );
      await t.pumpAndSettle();
      final largo = tela.width > 800;

      // O guardado foi lido fora do relógio falso do teste.
      Future<void> assentar() async {
        for (var i = 0; i < 4; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await t.pumpAndSettle();
        }
      }

      Future<void> abrirNova() async {
        if (!largo) {
          await t.tap(find.text('Biblioteca').first);
          await t.pumpAndSettle();
          if (find.text('Nova biblioteca').evaluate().isEmpty) {
            await t.tap(find.text('HQs').first);
            await t.pumpAndSettle();
          }
        }
        await t.ensureVisible(find.text('Nova biblioteca'));
        await t.tap(find.text('Nova biblioteca'));
        await t.pumpAndSettle();
      }

      await abrirNova();
      await t.tap(find.text('Mangá'));
      await t.pump();
      expect(find.text('Da direita para a esquerda'), findsOneWidget);
      await t.tap(find.text('Criar biblioteca'));
      await assentar();
      expect(acervo.bibliotecas.length, 2);
      expect(acervo.atual!.direcao, Direcao.manga);
      expect(find.text('Falta escolher uma pasta'), findsOneWidget);

      await t.tap(find.text('Editar biblioteca'));
      await t.pumpAndSettle();
      await t.tap(find.text('Remover'));
      await t.pumpAndSettle();
      expect(find.textContaining('continuam'), findsOneWidget);
      await t.tap(find.text('Remover biblioteca'));
      await assentar();
      expect(acervo.bibliotecas.single.nome, 'HQs');
      expect(acervo.atual, isNull);
      expect(t.takeException(), isNull);
    });
  }
}
