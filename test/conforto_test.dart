import 'dart:io';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/acervo/nome.dart';
import 'package:nexusreader/arquivos/android.dart';
import 'package:nexusreader/leitor/conforto.dart';
import 'package:nexusreader/leitor/leitor.dart';
import 'package:nexusreader/leitor/quadros.dart';
import 'package:nexusreader/leitor/tom.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Página de [w] por [h] com o [fundo] e retângulos pretos.
Uint8List pagina(int w, int h, List<Rect> tinta, {int fundo = 255}) {
  final b = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = (y * w + x) * 4;
      final preto = tinta.any((r) => r.contains(Offset(x + .5, y + .5)));
      b.fillRange(p, p + 3, preto ? 20 : fundo);
      b[p + 3] = 255;
    }
  }
  return b;
}

Future<Uint8List> png(Uint8List rgba, int w, int h) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
  final d = ui.ImageDescriptor.raw(
    buffer,
    width: w,
    height: h,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final quadro = await (await d.instantiateCodec()).getNextFrame();
  final dados = await quadro.image.toByteData(format: ui.ImageByteFormat.png);
  return Uint8List.sublistView(dados!);
}

void main() {
  test('margem lisa sai, arte que sangra fica', () {
    final r = areaComArte(
      pagina(100, 150, [const Rect.fromLTWH(10, 12, 80, 126)]),
      100,
      150,
    )!;
    expect(r.left, closeTo(.09, .011));
    expect(r.right, closeTo(.91, .011));
    expect(r.top, closeTo(.073, .011));
    expect(r.bottom, closeTo(.927, .011));
    // Sem margem.
    expect(
      areaComArte(
        pagina(100, 150, [const Rect.fromLTWH(0, 0, 100, 150)]),
        100,
        150,
      ),
      isNot(const Rect.fromLTRB(0, 0, 1, 1)),
    );
    // Um quadro que encosta só na esquerda segura a esquerda.
    final s = areaComArte(
      pagina(100, 150, [const Rect.fromLTWH(0, 12, 90, 126)]),
      100,
      150,
    )!;
    expect(s.left, 0);
    expect(s.right, closeTo(.91, .011));
    // Página toda branca perde no máximo 15% de cada lado.
    final v = areaComArte(pagina(100, 150, const []), 100, 150)!;
    expect(v.width, greaterThanOrEqualTo(.7));
  });

  test('tempo que falta ignora pressa e sumiço', () {
    SharedPreferences.setMockInitialValues({});
    final c = Conforto();
    expect(c.falta(10), isNull);
    c
      ..anotarTempo(1, 300)
      ..anotarTempo(1, 900000)
      ..anotarTempo(9, 30000);
    expect(c.falta(10), isNull);
    c.anotarTempo(1, 30000);
    expect(c.falta(10), const Duration(minutes: 5));
    expect(c.falta(0), isNull);
    expect(textoDoTempo(const Duration(minutes: 5)), 'Faltam uns 5 min');
    expect(textoDoTempo(const Duration(seconds: 9)), 'Falta menos de 1 min');
    expect(textoDoTempo(const Duration(minutes: 75)), 'Faltam uns 1 h 15 min');
    c.dispose();
  });

  test('quadros: grade dois por dois, na ordem de cada sentido', () {
    final grade = pagina(200, 300, const [
      Rect.fromLTWH(10, 10, 85, 135),
      Rect.fromLTWH(105, 10, 85, 135),
      Rect.fromLTWH(10, 155, 85, 135),
      Rect.fromLTWH(105, 155, 85, 135),
    ]);
    List<(bool, bool)> lugares(bool rtl) => [
      for (final q in acharQuadros(grade, 200, 300, rtl: rtl))
        (q.center.dx < .5, q.center.dy < .5),
    ];
    expect(lugares(false), [
      (true, true),
      (false, true),
      (true, false),
      (false, false),
    ]);
    expect(lugares(true), [
      (false, true),
      (true, true),
      (false, false),
      (true, false),
    ]);
  });

  test('tom neutro não pinta; o resto pinta', () {
    expect(const Tom().neutro, isTrue);
    for (final t in Tinta.values.skip(1)) {
      final tom = Tom(tinta: t);
      expect(tom.neutro, isFalse, reason: t.name);
      expect(tom.matriz, hasLength(20));
    }
    expect(const Tom(brilho: .4).neutro, isFalse);
  });

  group('no leitor', () {
    late Directory pasta;
    late List<Obra> obras;

    Future<void> abrir(WidgetTester tester, {List<Obra>? fila}) async {
      pasta = Directory.systemTemp.createTempSync('frames_conforto');
      addTearDown(() => pasta.deleteSync(recursive: true));
      await tester.runAsync(() async {
        final arte = await png(
          pagina(100, 150, [const Rect.fromLTWH(10, 15, 80, 120)]),
          100,
          150,
        );
        obras = [
          for (final nome in ['Um', 'Dois'])
            () {
              final zip = Archive();
              for (var i = 10; i < 22; i++) {
                zip.addFile(ArchiveFile.bytes('p$i.png', arte));
              }
              final f = File('${pasta.path}/$nome.cbz')
                ..writeAsBytesSync(ZipEncoder().encode(zip));
              return Obra(f.path, Nome(nome, null), DateTime(2026));
            }(),
        ];
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Leitor(
            initialPath: obras.first.path,
            fila: fila == null ? null : obras,
          ),
        ),
      );
    }

    Future<void> assentar(WidgetTester tester, [int vezes = 12]) async {
      for (var i = 0; i < vezes; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> esperar(WidgetTester tester) async {
      for (var i = 0; i < 12 && find.byType(RawImage).evaluate().isEmpty; i++) {
        await assentar(tester, 6);
      }
      expect(find.byType(RawImage), findsOneWidget);
    }

    Future<void> fechar(WidgetTester tester) async {
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }

    Finder naPagina(int n) => find.byWidgetPredicate(
      (w) => w is RawImage && w.debugImageLabel == 'Página $n',
    );

    testWidgets('lupa segue o dedo e some ao soltar', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await abrir(tester);
      await esperar(tester);
      final lupa = find.byKey(const Key('lupa'));
      final dedo = await tester.startGesture(const Offset(400, 400));
      await tester.pump(const Duration(seconds: 1));
      expect(lupa, findsOneWidget);
      final antes = tester.getCenter(lupa);
      await dedo.moveBy(const Offset(60, 0));
      await tester.pump();
      expect(tester.getCenter(lupa).dx - antes.dx, closeTo(60, 1));
      await dedo.up();
      await tester.pump();
      expect(lupa, findsNothing);
      // Com o teclado ela segue o mouse, e Esc fecha.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
      await tester.pump();
      expect(lupa, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(lupa, findsNothing);
      await fechar(tester);
    });

    testWidgets('depois de um salto dá para voltar', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await abrir(tester);
      await esperar(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await assentar(tester, 20);
      expect(naPagina(2), findsOneWidget);
      expect(find.textContaining('Voltar à página'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await assentar(tester, 20);
      expect(naPagina(12), findsOneWidget);
      await tester.tap(find.text('Voltar à página 2'));
      await assentar(tester, 20);
      expect(naPagina(2), findsOneWidget);
      expect(find.textContaining('Voltar à página'), findsNothing);
      await fechar(tester);
    });

    testWidgets('passa sozinho, para no fim e para de pedir', (tester) async {
      SharedPreferences.setMockInitialValues({'conforto_intervalo': 8});
      await abrir(tester);
      await esperar(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await assentar(tester, 4);
      expect(find.byType(FioDoTempo), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
      await assentar(tester, 20);
      expect(naPagina(2), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await assentar(tester, 20);
      await tester.pump(const Duration(seconds: 9));
      await assentar(tester, 6);
      expect(find.byType(FioDoTempo), findsNothing);
      await fechar(tester);
    });

    testWidgets('margens cortadas aumentam a arte', (tester) async {
      SharedPreferences.setMockInitialValues({'conforto_margens': true});
      await abrir(tester);
      await esperar(tester);
      final r = tester.getSize(find.byType(RawImage));
      // 82 por 122 pontos depois do corte, em vez de 100 por 150.
      expect(r.width / r.height, closeTo(82 / 122, .02));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await assentar(tester, 20);
      expect(naPagina(2), findsOneWidget);
      await fechar(tester);
    });

    testWidgets('o volume vira a página só com o leitor aberto', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await abrir(tester);
      await esperar(tester);
      aoApertarVolume!(1);
      await assentar(tester, 20);
      expect(naPagina(2), findsOneWidget);
      aoApertarVolume!(-1);
      await assentar(tester, 20);
      expect(naPagina(1), findsOneWidget);
      await fechar(tester);
      expect(aoApertarVolume, isNull);
    });

    testWidgets('na coleção, a próxima é a da fila', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await abrir(tester, fila: const []);
      await esperar(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await assentar(tester, 20);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await assentar(tester, 20);
      expect(find.textContaining('Dois'), findsWidgets);
      await fechar(tester);
    });

    testWidgets('quadro a quadro abre e sai', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await abrir(tester);
      await esperar(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
      await assentar(tester, 20);
      expect(find.byType(QuadroAQuadro), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await assentar(tester, 20);
      expect(find.byType(QuadroAQuadro), findsNothing);
      await fechar(tester);
    });
  });
}
