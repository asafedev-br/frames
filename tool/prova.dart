// ignore_for_file: avoid_print
// Mede abertura, leitura e memória de um CBZ.
// Uso: dart run tool/prova.dart caminho/do/arquivo.cbz
import 'dart:io';

import 'package:nexusreader/arquivos/container.dart';

void main(List<String> args) {
  final path = args.single;
  final mb = File(path).lengthSync() / (1 << 20);
  final base = ProcessInfo.currentRss;
  final watch = Stopwatch()..start();

  int lap() {
    final ms = watch.elapsedMilliseconds;
    watch.reset();
    return ms;
  }

  final comic = ComicZip.open(path);
  print('arquivo: ${mb.toStringAsFixed(0)} MB, ${comic.pageCount} páginas');
  print('abrir: ${lap()} ms');
  comic.readPage(0);
  print('primeira página: ${lap()} ms');
  comic.readPage(comic.pageCount - 1);
  print('última página: ${lap()} ms');
  for (var i = 0; i < comic.pageCount; i++) {
    comic.readPage(i);
  }
  final total = lap();
  print('todas: $total ms (${(total / comic.pageCount).toStringAsFixed(1)} ms por página)');
  print('memória acima da base, pico: ${((ProcessInfo.maxRss - base) / (1 << 20)).toStringAsFixed(0)} MB');
  comic.close();
}
