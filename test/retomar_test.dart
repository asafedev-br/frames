import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexusreader/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

void main() {
  testWidgets('reabrir o arquivo volta para a página em que parou', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final pasta = Directory.systemTemp.createTempSync('nexus_retomar');
    addTearDown(() => pasta.deleteSync(recursive: true));
    final zip = Archive();
    for (var i = 1; i <= 4; i++) {
      zip.addFile(ArchiveFile.bytes('p$i.png', base64Decode(_png)));
    }
    final cbz = File('${pasta.path}/quatro.cbz')
      ..writeAsBytesSync(ZipEncoder().encode(zip));

    Future<void> assentar() async {
      for (var i = 0; i < 25; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(NexusReader(initialPath: cbz.path));
    await assentar();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await assentar();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(NexusReader(initialPath: cbz.path));
    await assentar();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await assentar();
    expect(find.text('2 de 4'), findsOneWidget);
  });
}
