import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexusreader/arquivos/indice_zip.dart';

void main() {
  late Directory pasta;
  setUp(() => pasta = Directory.systemTemp.createTempSync('frames_zip'));
  tearDown(() => pasta.deleteSync(recursive: true));

  String gravar(List<int> bytes) =>
      (File('${pasta.path}/a.cbz')..writeAsBytesSync(bytes)).path;

  final dados = Uint8List.fromList([
    for (var i = 0; i < 9000; i++) (i * i) % 251,
  ]);

  Uint8List zipado() {
    final zip = Archive()
      ..addFile(ArchiveFile.bytes('pág 1.jpg', dados))
      ..addFile(
        ArchiveFile.bytes('p2.jpg', dados)..compression = CompressionType.none,
      );
    return ZipEncoder().encodeBytes(zip);
  }

  test('lê o índice e cada entrada, inteira ou só o começo', () {
    final path = gravar(zipado());
    final indice = lerIndiceZip(path)!;
    expect([for (final e in indice) e.nome], ['pág 1.jpg', 'p2.jpg']);
    for (final e in indice) {
      expect(e.ler(path), dados);
      final comeco = e.ler(path, ate: 2000);
      expect(comeco, isNotEmpty);
      expect(comeco, dados.sublist(0, comeco.length));
    }
  });

  test('arquivo estranho cai para o outro leitor', () {
    final bom = zipado();
    expect(lerIndiceZip(gravar([1, 2, 3])), isNull);
    expect(lerIndiceZip(gravar(List.filled(5000, 7))), isNull);
    // Algo colado na frente desloca os endereços.
    expect(lerIndiceZip(gravar([...List.filled(64, 1), ...bom])), isNull);
    expect(lerIndiceZip(gravar(bom.sublist(0, bom.length - 30))), isNull);
  });

  test('entrada estragada dá erro, não imagem errada', () {
    final bytes = zipado();
    final path = gravar(bytes);
    final e = lerIndiceZip(path)!.first;
    gravar([...bytes]..fillRange(e.onde, e.onde + 4, 0));
    expect(() => e.ler(path), throwsFormatException);
  });
}
