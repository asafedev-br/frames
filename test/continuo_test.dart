import 'dart:io';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/leitor/continuo.dart';
import 'package:nexusreader/leitor/leitor.dart';
import 'package:nexusreader/leitor/moldura.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

Future<Uint8List> _png(int largura, int altura) async {
  final gravador = ui.PictureRecorder();
  Canvas(gravador).drawRect(
    Rect.fromLTWH(0, 0, largura.toDouble(), altura.toDouble()),
    Paint()..color = const Color(0xFF3366CC),
  );
  final imagem = await gravador.endRecording().toImage(largura, altura);
  final dados = await imagem.toByteData(format: ui.ImageByteFormat.png);
  imagem.dispose();
  return dados!.buffer.asUint8List();
}

void main() {
  late Directory pasta;
  setUp(() {
    SharedPreferences.setMockInitialValues({'zonas_vistas': true});
    pasta = Directory.systemTemp.createTempSync('nexus_continuo');
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {
      // O leitor ainda pode estar soltando o arquivo.
    }
  });

  Future<void> assentar(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<File> livro(WidgetTester tester, List<(int, int)> tamanhos) async {
    final zip = Archive();
    await tester.runAsync(() async {
      for (final (i, (w, h)) in tamanhos.indexed) {
        zip.addFile(ArchiveFile.bytes('p${100 + i}.png', await _png(w, h)));
      }
    });
    return File('${pasta.path}/toon.cbz')
      ..writeAsBytesSync(ZipEncoder().encode(zip));
  }

  Future<void> abrir(WidgetTester tester, File f, [Acervo? acervo]) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Leitor(
          key: UniqueKey(),
          initialPath: f.path,
          acervo: acervo,
          direcaoPadrao: Direcao.webtoon,
        ),
      ),
    );
    await assentar(tester);
  }

  Future<void> tecla(WidgetTester tester, LogicalKeyboardKey t) async {
    await tester.sendKeyEvent(t);
    await assentar(tester);
  }

  Finder pagina(int n) => find.byWidgetPredicate(
    (w) => w is RawImage && w.debugImageLabel == 'Página $n',
  );

  test('decodifica no tamanho da tela, sem ampliar nem estourar', () {
    expect(tamanhoDeDecodificacao(1600, 2400, 800), (800, 1200));
    expect(tamanhoDeDecodificacao(400, 600, 800), (400, 600));
    final (w, h) = tamanhoDeDecodificacao(800, 40000, 800);
    expect(h, lessThanOrEqualTo(ladoMaximo));
    expect(w * h, lessThanOrEqualTo(areaMaxima));
  });

  testWidgets('páginas em fila, sem emenda e só as de perto', (tester) async {
    final f = await livro(tester, List.filled(30, (80, 40)));
    await abrir(tester, f);
    expect(find.byType(LeitorContinuo), findsOneWidget);
    final a = tester.getRect(pagina(1));
    final b = tester.getRect(pagina(2));
    expect(b.top, moreOrLessEquals(a.bottom, epsilon: .01));
    // Coluna centralizada, com os controles na faixa ao lado.
    expect(a.center.dx, moreOrLessEquals(400, epsilon: .5));
    expect(find.byType(RawImage).evaluate().length, lessThan(5));
    expect(pagina(20), findsNothing);
  });

  testWidgets('largura muda pelo teclado sem sair da página', (tester) async {
    tester.view.physicalSize = const Size(1600, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final f = await livro(tester, List.filled(8, (80, 120)));
    await abrir(tester, f);
    await tecla(tester, LogicalKeyboardKey.arrowRight);
    await tecla(tester, LogicalKeyboardKey.arrowRight);
    expect(tester.getRect(pagina(3)).width, 800);
    expect(tester.getRect(pagina(3)).top, moreOrLessEquals(0, epsilon: 1));
    await tecla(tester, LogicalKeyboardKey.minus);
    expect(tester.getRect(pagina(3)).width, lessThan(800));
    expect(tester.getRect(pagina(3)).top, moreOrLessEquals(0, epsilon: 1));
    await tecla(tester, LogicalKeyboardKey.keyW);
    expect(tester.getRect(pagina(3)).width, 1600);
    expect(tester.getRect(pagina(3)).top, moreOrLessEquals(0, epsilon: 1));
  });

  testWidgets('guarda o lugar e só marca como lido no fim', (tester) async {
    final acervo = Acervo();
    addTearDown(acervo.dispose);
    final f = await livro(tester, [(80, 400), (80, 2000)]);
    await abrir(tester, f, acervo);
    await tecla(tester, LogicalKeyboardKey.arrowRight);
    // Na última página, muito alta, ainda não terminou.
    await tecla(tester, LogicalKeyboardKey.space);
    expect(acervo.progresso(f.path)!.lida, isFalse);
    expect(acervo.progresso(f.path)!.pagina, 1);
    final antes = tester.getRect(pagina(2)).top;
    expect(antes, lessThan(-100));

    await tester.pumpWidget(const SizedBox.shrink());
    await assentar(tester);
    await abrir(tester, f, acervo);
    expect(tester.getRect(pagina(2)).top, moreOrLessEquals(antes, epsilon: 1));

    await tecla(tester, LogicalKeyboardKey.end);
    expect(tester.getRect(pagina(2)).bottom, moreOrLessEquals(600, epsilon: 1));
    expect(acervo.progresso(f.path)!.lida, isTrue);
    expect(acervo.progresso(f.path)!.noFim, isTrue);
  });

  testWidgets('páginas curtas no fim não deixam vazio embaixo', (tester) async {
    final f = await livro(tester, List.filled(6, (80, 20)));
    await abrir(tester, f);
    await tecla(tester, LogicalKeyboardKey.end);
    expect(tester.getRect(pagina(6)).bottom, moreOrLessEquals(600, epsilon: 1));
    await tecla(tester, LogicalKeyboardKey.home);
    expect(tester.getRect(pagina(1)).top, moreOrLessEquals(0, epsilon: 1));
  });

  testWidgets('passar do fim abre a tela de fim', (tester) async {
    final f = await livro(tester, List.filled(2, (80, 120)));
    await abrir(tester, f);
    await tecla(tester, LogicalKeyboardKey.end);
    expect(find.byType(Dialog), findsNothing);
    final antes = find.byType(BotaoDeTexto).evaluate().length;
    await tecla(tester, LogicalKeyboardKey.space);
    expect(find.byType(BotaoDeTexto).evaluate().length, greaterThan(antes));
  });

  testWidgets('com a opção ligada, o fim abre o capítulo seguinte', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'continuo_proximo': true});
    expect(ControleContinuo().proximo, isFalse);
    final um = await livro(tester, List.filled(2, (80, 120)));
    final primeiro = um.renameSync(p.join(pasta.path, 'Toon 01.cbz'));
    final segundo = primeiro.copySync(p.join(pasta.path, 'Toon 02.cbz'));
    final acervo = Acervo();
    addTearDown(acervo.dispose);
    await tester.runAsync(() => acervo.adicionarPasta(pasta.path));
    await abrir(tester, primeiro, acervo);
    for (var i = 0; i < 6; i++) {
      if (acervo.progresso(segundo.path) != null) break;
      await tecla(tester, LogicalKeyboardKey.space);
    }
    expect(acervo.series.values.single.length, 2);
    expect(acervo.progresso(primeiro.path)!.noFim, isTrue);
    expect(acervo.progresso(segundo.path)!.pagina, 0);
  });
}
