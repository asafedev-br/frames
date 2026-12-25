import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/leitor/moldura.dart';
import 'package:nexusreader/arquivos/fonte.dart';
import 'package:nexusreader/leitor/leitor.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _cores = [
  Color(0xFFFF0000),
  Color(0xFF00FF00),
  Color(0xFF0000FF),
  Color(0xFFFFFF00),
];

Future<Uint8List> _pagina(Color cor) async {
  final gravador = ui.PictureRecorder();
  Canvas(gravador)
      .drawRect(const Rect.fromLTWH(0, 0, 40, 60), Paint()..color = cor);
  final imagem = await gravador.endRecording().toImage(40, 60);
  final dados = await imagem.toByteData(format: ui.ImageByteFormat.png);
  imagem.dispose();
  return dados!.buffer.asUint8List();
}

const _manga = '<ComicInfo><Manga>YesAndRightToLeft</Manga></ComicInfo>';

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
  late Directory pasta;
  setUp(() {
    // Os testes rodam como Android: sem isto o primeiro toque só dispensa as
    // zonas.
    SharedPreferences.setMockInitialValues({
      'zonas_vistas': true,
      'zonas_vistas_manga': true,
    });
    pasta = Directory.systemTemp.createTempSync('nexus_manga');
  });
  tearDown(() {
    try {
      pasta.deleteSync(recursive: true);
    } on FileSystemException {
      // O leitor ainda pode estar soltando o arquivo.
    }
  });

  File zipar(String nome, Map<String, List<int>> arquivos) {
    final zip = Archive();
    arquivos.forEach((n, d) => zip.addFile(ArchiveFile.bytes(n, d)));
    return File('${pasta.path}/$nome')
      ..writeAsBytesSync(ZipEncoder().encode(zip));
  }

  test('só YesAndRightToLeft diz que é mangá', () {
    expect(comicInfoPedeManga(_manga), isTrue);
    expect(comicInfoPedeManga('\uFEFF$_manga'), isTrue);
    for (final v in ['Yes', 'No', 'Unknown', '']) {
      expect(comicInfoPedeManga('<Manga>$v</Manga>'), isFalse, reason: v);
    }
    expect(comicInfoPedeManga('<ComicInfo/>'), isFalse);
    expect(comicInfoPedeManga('<Manga>Yes'), isFalse);
    expect(
      comicInfoPedeManga('<!-- <Manga>YesAndRightToLeft</Manga> -->'),
      isFalse,
    );
    expect(
      opfPedeManga('<spine toc="n" page-progression-direction="rtl">'),
      isTrue,
    );
    expect(opfPedeManga('<spine page-progression-direction="ltr">'), isFalse);
  });

  test('o ComicInfo é achado no zip, na pasta e no EPUB', () async {
    Future<bool> ler(String path) async {
      final fonte = await Fonte.abrir(path);
      final r = await fonte.declaraManga();
      await fonte.fechar();
      return r;
    }

    final com = zipar('a.cbz', {
      '1.png': [1],
      'comicinfo.XML': utf8.encode(_manga),
    });
    expect(await ler(com.path), isTrue);
    final sem = zipar('b.cbz', {
      '1.png': [1],
    });
    expect(await ler(sem.path), isFalse);

    final solta = Directory('${pasta.path}/solta')..createSync();
    File('${solta.path}/1.png').writeAsBytesSync([1]);
    expect(await ler(solta.path), isFalse);
    File('${solta.path}/ComicInfo.xml').writeAsStringSync(_manga);
    expect(await ler(solta.path), isTrue);

    final epub = zipar('c.epub', {
      '1.png': [1],
      'OPS/b.opf': utf8.encode('<spine page-progression-direction="rtl">'),
    });
    expect(await ler(epub.path), isTrue);
    // Com ComicInfo, é ele que vale.
    final misto = zipar('d.epub', {
      '1.png': [1],
      'ComicInfo.xml': utf8.encode('<Manga>No</Manga>'),
      'OPS/b.opf': utf8.encode('<spine page-progression-direction="rtl">'),
    });
    expect(await ler(misto.path), isFalse);
  });

  Future<void> assentar(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<File> quadrinho(WidgetTester tester, {bool comInfo = false}) async {
    final paginas = <String, List<int>>{};
    await tester.runAsync(() async {
      for (var i = 0; i < 4; i++) {
        paginas['p$i.png'] = await _pagina(_cores[i]);
      }
    });
    return zipar('q.cbz', {
      ...paginas,
      if (comInfo) 'ComicInfo.xml': utf8.encode(_manga),
    });
  }

  Future<void> abrir(
    WidgetTester tester,
    String path, {
    Direcao? padrao,
    Acervo? acervo,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: Leitor(
          initialPath: path,
          acervo: acervo ?? Acervo(),
          direcaoPadrao: padrao,
        ),
      ),
    );
    for (var i = 0; i < 10 && find.byType(RawImage).evaluate().isEmpty; i++) {
      await assentar(tester);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await assentar(tester);
  }

  Future<void> tecla(WidgetTester tester, LogicalKeyboardKey k) async {
    await tester.sendKeyEvent(k);
    await assentar(tester);
  }

  Future<void> na(WidgetTester tester, String contador) async {
    await comControles(tester);
    expect(find.text(contador), findsOneWidget);
  }

  Future<void> fechar(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  for (final rtl in [false, true]) {
    final nome = rtl ? 'mangá' : 'ocidental';

    testWidgets('$nome: setas, toque, gesto, botões, roda e régua', (
      tester,
    ) async {
      final arquivo = await quadrinho(tester, comInfo: rtl);
      await abrir(tester, arquivo.path);
      await na(tester, '1 de 4');

      final adiante = rtl
          ? LogicalKeyboardKey.arrowLeft
          : LogicalKeyboardKey.arrowRight;
      final atras = rtl
          ? LogicalKeyboardKey.arrowRight
          : LogicalKeyboardKey.arrowLeft;
      await tecla(tester, adiante);
      await na(tester, '2 de 4');
      await tecla(tester, atras);
      await na(tester, '1 de 4');
      // Espaço e PageDown falam em avançar, não em lado.
      await tecla(tester, LogicalKeyboardKey.pageDown);
      await na(tester, '2 de 4');
      await tecla(tester, LogicalKeyboardKey.pageUp);
      await na(tester, '1 de 4');

      // Toque: o lado de avançar e o de voltar.
      // A página ocupa de 200 a 600; o toque só vale sobre ela.
      final ladoAdiante = Offset(rtl ? 220 : 580, 300);
      final ladoAtras = Offset(rtl ? 580 : 220, 300);
      await tester.tapAt(ladoAdiante);
      await assentar(tester);
      await na(tester, '2 de 4');
      await tester.tapAt(ladoAtras);
      await assentar(tester);
      await na(tester, '1 de 4');

      // Gesto: puxar para o lado de onde vem a próxima.
      final puxar = Offset(rtl ? 300 : -300, 0);
      await tester.flingFrom(const Offset(400, 300), puxar, 1200);
      await assentar(tester);
      await na(tester, '2 de 4');
      await tester.flingFrom(const Offset(400, 300), -puxar, 1200);
      await assentar(tester);
      await na(tester, '1 de 4');

      final rato = TestPointer(7, PointerDeviceKind.mouse);
      Future<void> lateral(int botao) async {
        await tester.sendEventToBinding(
          rato.down(const Offset(400, 300), buttons: botao),
        );
        await tester.sendEventToBinding(rato.up());
        await assentar(tester);
      }

      await lateral(kForwardMouseButton);
      await na(tester, '2 de 4');
      await lateral(kBackMouseButton);
      await na(tester, '1 de 4');

      // Roda para baixo avança nos dois sentidos.
      await tester.sendEventToBinding(rato.hover(const Offset(400, 300)));
      await tester.sendEventToBinding(rato.scroll(const Offset(0, 100)));
      await assentar(tester);
      await na(tester, '2 de 4');
      await tecla(tester, LogicalKeyboardKey.home);

      // Páginas em coluna junto ao título (esquerda; direita no mangá); tocar e
      // arrastar seguem.
      await comControles(tester);
      Offset de(String numero) => tester.getCenter(find.text(numero));
      expect(de('2').dy > de('1').dy, isTrue);
      expect(de('1').dx < 400, !rtl);
      await tester.tapAt(tester.getCenter(find.text('2')));
      await assentar(tester);
      await na(tester, '2 de 4');
      await tester.dragFrom(
        tester.getCenter(find.text('2')),
        const Offset(0, 70),
      );
      await assentar(tester);
      await na(tester, '1 de 4');

      // Grade: a página 1 fica no alto, à esquerda ou à direita.
      await tecla(tester, LogicalKeyboardKey.keyG);
      final grade = find.byType(GridView);
      Offset naGrade(String n) =>
          tester.getCenter(find.descendant(of: grade, matching: find.text(n)));
      expect(naGrade('2').dx > naGrade('1').dx, !rtl);
      await tester.tap(find.descendant(of: grade, matching: find.text('4')));
      await assentar(tester);
      await na(tester, '4 de 4');

      // Fim de edição: avançar abre; a seta de voltar fecha.
      await tecla(tester, adiante);
      expect(find.text('Fim da edição'), findsOneWidget);
      await tecla(tester, adiante);
      expect(find.text('Fim da edição'), findsOneWidget);
      await tecla(tester, atras);
      expect(find.text('Fim da edição'), findsNothing);
      await fechar(tester);
    });

    testWidgets('$nome: revista aberta põe capa e par no lado certo', (
      tester,
    ) async {
      final arquivo = await quadrinho(tester, comInfo: rtl);
      await abrir(tester, arquivo.path);
      await tecla(tester, LogicalKeyboardKey.keyD);

      // Cor no meio de cada metade da imagem na tela.
      Future<List<int?>> metades() async {
        final imagem = tester
            .widget<RawImage>(find.byType(RawImage).first)
            .image!;
        late ByteData d;
        await tester.runAsync(() async => d = (await imagem.toByteData())!);
        int? em(double x) {
          final i =
              ((imagem.height ~/ 2) * imagem.width +
                  (imagem.width * x).floor()) *
              4;
          if (d.getUint8(i + 3) == 0) return null;
          final cor = Color.fromARGB(
            255,
            d.getUint8(i),
            d.getUint8(i + 1),
            d.getUint8(i + 2),
          );
          return _cores.indexOf(cor);
        }

        return [em(.25), em(.75)];
      }

      expect(await metades(), rtl ? [0, null] : [null, 0]);
      // Capa fechada no meio da tela.
      final capa = tester.getRect(find.byType(RawImage));
      expect(capa.center.dx + (rtl ? -1 : 1) * capa.width / 4, closeTo(400, 1));

      final adiante = rtl
          ? LogicalKeyboardKey.arrowLeft
          : LogicalKeyboardKey.arrowRight;
      await tecla(tester, adiante);
      await na(tester, '2-3 de 4');
      expect(await metades(), rtl ? [2, 1] : [1, 2]);
      await tecla(tester, adiante);
      await na(tester, '4 de 4');
      expect(await metades(), rtl ? [null, 3] : [3, null]);
      await fechar(tester);
    });
  }

  testWidgets('escolha nos ajustes: na hora, lembrada e acima do arquivo', (
    tester,
  ) async {
    final arquivo = await quadrinho(tester, comInfo: true);
    await abrir(tester, arquivo.path);
    await tecla(tester, LogicalKeyboardKey.keyD);
    await tecla(tester, LogicalKeyboardKey.arrowLeft);
    await na(tester, '2-3 de 4');

    Future<void> escolher(String opcao, String frase) async {
      await tecla(tester, LogicalKeyboardKey.keyA);
      await tester.ensureVisible(find.text(opcao));
      await tester.tap(find.text(opcao));
      await assentar(tester);
      expect(find.text(frase), findsOneWidget);
      await tester.tap(find.text('Pronto'));
      await assentar(tester);
    }

    await escolher('HQ', 'Da esquerda para a direita.');
    await na(tester, '2-3 de 4');
    await tecla(tester, LogicalKeyboardKey.arrowRight);
    await na(tester, '4 de 4');
    await tecla(tester, LogicalKeyboardKey.home);
    await fechar(tester);

    await abrir(tester, arquivo.path);
    await tecla(tester, LogicalKeyboardKey.arrowRight);
    await na(tester, '2-3 de 4');
    await escolher('Automático', 'Da direita para a esquerda.');
    await tecla(tester, LogicalKeyboardKey.arrowLeft);
    await na(tester, '4 de 4');
    expect(await Acervo().sentidoDe(arquivo.path), isNull);
    await fechar(tester);
  });

  testWidgets('o padrão da biblioteca vale sem escolha nem ComicInfo', (
    tester,
  ) async {
    final arquivo = await quadrinho(tester);
    await abrir(tester, arquivo.path, padrao: Direcao.manga);
    await tecla(tester, LogicalKeyboardKey.arrowLeft);
    await na(tester, '2 de 4');
    await fechar(tester);
  });

  testWidgets('o tipo da biblioteca decide o sentido', (tester) async {
    final arquivo = await quadrinho(tester);
    for (final tipo in Direcao.values) {
      SharedPreferences.setMockInitialValues({
        'zonas_vistas': true,
        'zonas_vistas_manga': true,
        'bibliotecas': jsonEncode({
          'v': 1,
          'lista': [
            Biblioteca('a', 'A', tipo, [pasta.path]).toJson(),
          ],
        }),
      });
      await abrir(tester, arquivo.path);
      // Webtoon ainda se comporta como HQ.
      await tecla(
        tester,
        tipo == Direcao.manga
            ? LogicalKeyboardKey.arrowLeft
            : LogicalKeyboardKey.arrowRight,
      );
      await na(tester, '2 de 4');
      await fechar(tester);
    }
  });

  testWidgets('mangá: a primeira vez mostra as zonas espelhadas', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'zonas_vistas': true});
    final arquivo = await quadrinho(tester, comInfo: true);
    await abrir(tester, arquivo.path);
    expect(
      tester.getCenter(find.text('Avançar')).dx,
      lessThan(tester.getCenter(find.text('Voltar')).dx),
    );
    expect(
      (await SharedPreferences.getInstance()).getBool('zonas_vistas_manga'),
      isTrue,
    );
    await fechar(tester);
  });

  testWidgets('mangá: cada efeito anima e termina na página certa', (
    tester,
  ) async {
    final arquivo = await quadrinho(tester, comInfo: true);
    final virada = find.byKey(const Key('virada'));
    for (final dupla in [false, true]) {
      for (final efeito in [
        'folhear',
        'livro',
        'dura',
        'bloco',
        'cartas',
        'coverflow',
        'aproximar',
        'deslizar',
        'dissolver',
      ]) {
        SharedPreferences.setMockInitialValues({
          'transicao': efeito,
          'dupla': dupla,
        });
        await abrir(tester, arquivo.path);
        for (final k in [
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.arrowRight,
        ]) {
          await tester.sendKeyEvent(k);
          await tester.pump(const Duration(milliseconds: 300));
          expect(virada, findsOneWidget, reason: '$efeito $dupla');
          expect(tester.takeException(), isNull, reason: '$efeito $dupla');
          await assentar(tester);
        }
        await na(tester, '1 de 4');
        await fechar(tester);
      }
    }
  });
}
