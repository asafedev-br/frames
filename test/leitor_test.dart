import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/leitor/leitor.dart';
import 'package:nexusreader/leitor/moldura.dart';
import 'package:nexusreader/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

/// Os controles somem sozinhos: traz de volta antes de ler o contador.
Future<void> comControles(WidgetTester tester) async {
  if (find.byType(Lateral).evaluate().isNotEmpty ||
      find.byType(Topo).evaluate().isNotEmpty) {
    return;
  }
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('roda, teclas, zoom no cursor e arraste', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final pasta = Directory.systemTemp.createTempSync('nexus_leitor');
    addTearDown(() => pasta.deleteSync(recursive: true));
    final zip = Archive();
    for (var i = 1; i <= 3; i++) {
      zip.addFile(ArchiveFile.bytes('p$i.png', base64Decode(_png)));
    }
    final cbz = File('${pasta.path}/tres.cbz')
      ..writeAsBytesSync(ZipEncoder().encode(zip));

    Future<void> assentar() async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(NexusReader(initialPath: cbz.path));
    for (var i = 0; i < 10 && find.byType(RawImage).evaluate().isEmpty; i++) {
      await assentar();
    }

    Rect pagina() => tester.getRect(find.byType(RawImage));

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await assentar();
    await comControles(tester);
    expect(find.text('1 de 3'), findsOneWidget);

    // O padrão é folhear; dá para trocar no botão direito.
    final virada = find.byKey(const Key('virada'));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 100));
    expect(virada, findsOneWidget);
    await assentar();
    expect(virada, findsNothing);
    await comControles(tester);
    expect(find.text('2 de 3'), findsOneWidget);

    Future<void> virar(String opcao) async {
      final botao = TestPointer(2, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(
        botao.down(const Offset(400, 300), buttons: kSecondaryMouseButton),
      );
      await tester.sendEventToBinding(botao.up());
      await assentar();
      await tester.ensureVisible(find.text('Virar página…'));
      await tester.pump();
      await tester.tap(find.text('Virar página…'));
      await assentar();
      await tester.ensureVisible(find.text(opcao));
      await tester.pump();
      await tester.tap(find.text(opcao));
      await tester.pump();
      await tester.tap(find.text('Pronto'));
      await assentar();
    }

    // Cada efeito anima e termina na página certa.
    for (final opcao in [
      'Álbum de capa dura',
      'Bloco de notas',
      'Cartas',
      'Livro grosso',
      'Coverflow',
      'Aproximar',
      'Deslizar',
      'Dissolver',
    ]) {
      await virar(opcao);
      for (final tecla in [
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowRight,
      ]) {
        await tester.sendKeyEvent(tecla);
        await tester.pump(const Duration(milliseconds: 300));
        expect(virada, findsOneWidget, reason: opcao);
        expect(tester.takeException(), isNull, reason: opcao);
        await assentar();
        expect(virada, findsNothing, reason: opcao);
      }
      await comControles(tester);
      expect(find.text('2 de 3'), findsOneWidget, reason: opcao);
    }

    // Vários pedidos com a folha no ar são enfileirados, não se perdem.
    await virar('Folhear');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await assentar();
    await assentar();
    await comControles(tester);
    expect(find.text('3 de 3'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await assentar();

    // Revista aberta: a capa fica só, depois vêm as duas juntas.
    for (final efeito in ['Folhear', 'Livro grosso', 'Álbum de capa dura']) {
      await virar(efeito);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await assentar();
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await assentar();
      await comControles(tester);
      expect(find.text('1 de 3'), findsOneWidget);
      // Capa fechada: a metade que se vê fica no meio da tela.
      final capa = tester.getRect(find.byType(RawImage));
      expect(capa.center.dx + capa.width / 4, closeTo(400, 1), reason: efeito);
      for (final (tecla, texto) in [
        (LogicalKeyboardKey.arrowRight, '2-3 de 3'),
        (LogicalKeyboardKey.arrowLeft, '1 de 3'),
        (LogicalKeyboardKey.arrowRight, '2-3 de 3'),
      ]) {
        await tester.sendKeyEvent(tecla);
        await tester.pump(const Duration(milliseconds: 300));
        expect(virada, findsOneWidget, reason: efeito);
        expect(tester.takeException(), isNull, reason: efeito);
        await assentar();
        await comControles(tester);
        expect(find.text(texto), findsOneWidget, reason: efeito);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await assentar();
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await assentar();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await assentar();

    await virar('Instantâneo');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump(const Duration(milliseconds: 100));
    expect(virada, findsNothing);
    await assentar();
    await virar('Folhear');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await assentar();

    final rato = TestPointer(1, PointerDeviceKind.mouse);
    final centro = tester.getCenter(find.byType(Leitor));
    await tester.sendEventToBinding(rato.hover(centro));
    await tester.sendEventToBinding(rato.scroll(const Offset(0, 100)));
    await assentar();
    await comControles(tester);
    expect(find.text('3 de 3'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await assentar();

    // Página quadrada numa tela 800x600: inteira mede 600 e fica no meio.
    final inteira = pagina();
    expect(inteira, const Rect.fromLTWH(100, 0, 600, 600));

    Future<void> ampliar(int giros) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      for (var i = 0; i < giros; i++) {
        await tester.sendEventToBinding(rato.scroll(const Offset(0, -100)));
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await assentar();
    }

    // Ctrl + roda amplia. Depois de mais larga que a tela, o ponto sob o
    // cursor fica parado.
    final alvo = const Offset(250, 300);
    await tester.sendEventToBinding(rato.hover(alvo));
    await ampliar(3);
    final base = pagina();
    expect(base.width, greaterThan(800));
    await ampliar(2);
    final ampliada = pagina();
    expect(
      (alvo.dx - ampliada.left) / ampliada.width,
      closeTo((alvo.dx - base.left) / base.width, .01),
    );

    // Ampliada, a roda primeiro rola a página.
    await tester.sendEventToBinding(rato.scroll(const Offset(0, 50)));
    await assentar();
    await comControles(tester);
    expect(find.text('2 de 3'), findsOneWidget);
    expect(pagina().top, closeTo(ampliada.top - 50, 1));

    // Arrastar com o mouse move a página, sem folga.
    final antes = pagina();
    await tester.sendEventToBinding(rato.down(alvo));
    await tester.sendEventToBinding(rato.move(alvo + const Offset(20, 10)));
    await tester.sendEventToBinding(rato.up());
    await tester.pump();
    expect(pagina().topLeft, antes.topLeft + const Offset(20, 10));

    // Botão direito não arrasta: abre o menu.
    final parada = pagina();
    await tester.sendEventToBinding(
      rato.down(alvo, buttons: kSecondaryMouseButton),
    );
    await tester.sendEventToBinding(rato.move(alvo + const Offset(40, 40)));
    await tester.sendEventToBinding(rato.up());
    await assentar();
    expect(find.text('Próxima página'), findsOneWidget);
    expect(pagina(), parada);
    await tester.tap(find.text('Primeira página'));
    await assentar();
    await comControles(tester);
    expect(find.text('1 de 3'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await assentar();

    // O zoom continua na página seguinte, que começa no topo.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await assentar();
    await comControles(tester);
    expect(find.text('3 de 3'), findsOneWidget);
    expect(pagina().width, closeTo(ampliada.width, .5));
    expect(pagina().top, 0);
    await tester.pump(const Duration(seconds: 3));
  });
}
