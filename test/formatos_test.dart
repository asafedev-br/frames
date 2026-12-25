import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexusreader/arquivos/container.dart';
import 'package:nexusreader/arquivos/fonte.dart';

const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

void main() {
  late Directory pasta;
  setUp(() => pasta = Directory.systemTemp.createTempSync('nx_formatos'));
  tearDown(() => pasta.deleteSync(recursive: true));

  Archive paginas() {
    final a = Archive();
    for (var i = 1; i <= 3; i++) {
      a.addFile(ArchiveFile.bytes('p$i.png', base64Decode(_png)));
    }
    return a;
  }

  Future<void> confere(String path) async {
    final fonte = await Fonte.abrir(path);
    expect(fonte.total, 3, reason: path);
    expect(await fonte.ler(2), base64Decode(_png), reason: path);
    await fonte.fechar();
  }

  String gravar(String nome, List<int> bytes) =>
      (File('${pasta.path}/$nome')..writeAsBytesSync(bytes)).path;

  test('zip, mesmo com nome de cbr', () async {
    await confere(gravar('a.cbr', ZipEncoder().encode(paginas())));
  });

  test('cbt', () async {
    await confere(gravar('a.cbt', TarEncoder().encode(paginas())));
  });

  test('pasta de imagens', () async {
    for (var i = 1; i <= 3; i++) {
      gravar('p$i.png', base64Decode(_png));
    }
    await confere(pasta.path);
  });

  test('epub segue a ordem do livro', () async {
    final a = Archive();
    void texto(String nome, String t) =>
        a.addFile(ArchiveFile.bytes(nome, utf8.encode(t)));
    texto(
      'META-INF/container.xml',
      '<container><rootfile full-path="O/b.opf"/></container>',
    );
    texto(
      'O/b.opf',
      '<package><item id="a" href="a.xhtml"/><item id="b" href="b.xhtml"/>'
          '<itemref idref="b"/><itemref idref="a"/></package>',
    );
    texto('O/a.xhtml', '<img src="img/1.png"/>');
    texto('O/b.xhtml', '<img src="img/2.png"/>');
    a.addFile(ArchiveFile.bytes('O/img/1.png', [1]));
    a.addFile(ArchiveFile.bytes('O/img/2.png', [2]));
    final fonte = await Fonte.abrir(gravar('l.epub', ZipEncoder().encode(a)));
    expect(await fonte.ler(0), [2]);
    expect(await fonte.ler(1), [1]);
  });

  test('arquivo que não é quadrinho dá erro claro', () async {
    expect(
      Fonte.abrir(gravar('x.cbz', utf8.encode('nada aqui'))),
      throwsA(isA<ContainerException>()),
    );
  });

  test('bmp tem o tamanho certo', () {
    final b = bmp(2, 2, Uint8List(16));
    expect(b.length, 70);
  });
}
