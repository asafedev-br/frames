import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexusreader/arquivos/container.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('nexus_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  String makeZip(String name, Map<String, List<int>> files) {
    final archive = Archive();
    files.forEach(
      (n, bytes) => archive.add(ArchiveFile(n, bytes.length, bytes)),
    );
    final path = '${dir.path}/$name';
    File(path).writeAsBytesSync(ZipEncoder().encode(archive));
    return path;
  }

  test('ordem natural das páginas', () {
    final names = ['p10.jpg', 'p2.jpg', 'P1.jpg']..sort(compareNatural);
    expect(names, ['P1.jpg', 'p2.jpg', 'p10.jpg']);
  });

  test('lista só imagens, em ordem, e lê o conteúdo', () {
    final path = makeZip('hq.cbz', {
      'cap/10.png': [10],
      'cap/2.png': [2],
      'ComicInfo.xml': [60],
      '__MACOSX/cap/1.png': [0],
    });
    final comic = ComicZip.open(path);
    addTearDown(comic.close);
    expect(comic.pageCount, 2);
    expect(comic.pageName(0), 'cap/2.png');
    expect(comic.readPage(1), [10]);
    expect(comic.readPage(1), [10], reason: 'ler de novo depois de liberar');
  });

  test('arquivo corrompido gera erro com o nome', () {
    final path = '${dir.path}/ruim.cbz';
    File(path).writeAsBytesSync(List.filled(500, 7));
    expect(
      () => ComicZip.open(path),
      throwsA(isA<ContainerException>().having((e) => e.path, 'path', path)),
    );
  });

  test('arquivo sem imagens é recusado', () {
    final path = makeZip('vazio.cbz', {
      'leia.txt': [1],
    });
    expect(() => ComicZip.open(path), throwsA(isA<ContainerException>()));
  });
}
