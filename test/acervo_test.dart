import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/acervo/nome.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('série e número saem do nome do arquivo', () {
    void confere(String arquivo, String serie, num? numero) {
      final n = Nome.de(arquivo, pasta: 'Pasta');
      expect((n.serie, n.numero), (serie, numero), reason: arquivo);
    }

    confere(
      'Amazing Spider-Man 1002 (2024) (Digital)',
      'Amazing Spider-Man',
      1002,
    );
    confere('Homem-Aranha (2022) 02', 'Homem-Aranha (2022)', 2);
    confere('Homem-Aranha Azul #4', 'Homem-Aranha Azul', 4);
    confere('Berserk v03', 'Berserk', 3);
    confere('Saga 05 de 12', 'Saga', 5);
    confere('one_piece_1045', 'one piece', 1045);
    confere('007', 'Pasta', 7);
    confere('01 - Guerra Civil II - Ulysses 2', 'Guerra Civil II - Ulysses', 2);
    confere(
      '02 O Espetacular Homem-Aranha V3 001.1',
      'O Espetacular Homem-Aranha V3',
      1.1,
    );
    confere('100 Balas 05', '100 Balas', 5);
    confere('Watchmen', 'Watchmen', null);

    expect(
      Nome.pastaOrdenada(['125 Saga 3', '150 Saga 4', '170 Saga 5']),
      isTrue,
    );
    expect(
      Nome.pastaOrdenada(['100 Balas 1', '100 Balas 2', '100 Balas 3']),
      isFalse,
    );
    expect(Nome.de('125 Saga 3', ordenada: true).serie, 'Saga');
  });

  test('varre subpastas, agrupa séries e lembra onde parou', () async {
    SharedPreferences.setMockInitialValues({});
    final raiz = Directory.systemTemp.createTempSync('nexus_acervo');
    addTearDown(() => raiz.deleteSync(recursive: true));
    File('${raiz.path}/Saga 2.cbz').writeAsBytesSync([0]);
    File('${raiz.path}/Saga 10.cbz').writeAsBytesSync([0]);
    File('${raiz.path}/capa.jpg').writeAsBytesSync([0]);
    Directory('${raiz.path}/Solta 1').createSync();
    File('${raiz.path}/Solta 1/a.png').writeAsBytesSync([0]);
    File('${raiz.path}/Solta 1/b.png').writeAsBytesSync([0]);

    final acervo = Acervo();
    await acervo.adicionarPasta(raiz.path);
    expect(acervo.series.keys, ['Saga', 'Solta']);
    expect([for (final o in acervo.series['Saga']!) o.nome.numero], [2, 10]);

    final saga = acervo.series['Saga']!.first;
    await acervo.marcar(saga.path, 3, 10);
    expect(acervo.lendo.single.path, saga.path);

    final outro = Acervo();
    await outro.carregar();
    expect(outro.obras.length, 3);
    expect(outro.progresso(saga.path)!.pagina, 3);
    expect(outro.progresso(saga.path)!.lida, isFalse);

    await outro.marcar(saga.path, 9, 10);
    expect(outro.progresso(saga.path)!.lida, isTrue);
    expect(outro.lendo, isEmpty);
  });

  test('a pasta é a série quando os nomes dos arquivos discordam', () async {
    SharedPreferences.setMockInitialValues({});
    final raiz = Directory.systemTemp.createTempSync('nexus_pasta');
    addTearDown(() => raiz.deleteSync(recursive: true));
    for (final arquivo in [
      'Homem-Aranha/ASM 001 - O Começo.cbz',
      'Homem-Aranha/ASM 002 - A Volta.cbz',
      'Homem-Aranha/ASM003.cbz',
      'Saga 1.cbz',
      'Watchmen.cbz',
    ]) {
      File('${raiz.path}/$arquivo')
        ..createSync(recursive: true)
        ..writeAsBytesSync([0]);
    }
    final acervo = Acervo();
    await acervo.adicionarPasta(raiz.path);
    expect(acervo.series.keys, ['Homem-Aranha', 'Saga', 'Watchmen']);
    expect(
      acervo.series['Homem-Aranha']!.map((o) => o.nome.titulo).toSet().length,
      3,
    );

    // A própria pasta da série escolhida como biblioteca.
    final direto = Acervo();
    SharedPreferences.setMockInitialValues({});
    await direto.adicionarPasta('${raiz.path}/Homem-Aranha');
    expect(direto.series.keys, ['Homem-Aranha']);
  });
}
