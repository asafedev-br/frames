// Casos tirados do acervo real.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/acervo/nome.dart';
import 'package:nexusreader/arquivos/container.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('"Capítulo N" toma o nome da pasta', () {
    void confere(String arquivo, String pasta, num? numero) {
      final n = Nome.de(arquivo, pasta: pasta);
      expect((n.serie, n.numero), (pasta, numero), reason: arquivo);
    }

    confere('Capítulo 05', 'Spidey (2016)', 5);
    confere('Capítulo 001.1', 'O Espetacular Homem-Aranha V3', 1.1);
    confere('Capítulo 439_', 'Amazing Spider-Man', 439);
    confere('Capítulo 92-BEY', 'O Espetacular Homem-Aranha V5', 92);
    confere('Capítulo 01.cbz', 'Peter Parker (2010)', 1);
    expect(Nome.de('Parte do Todo', pasta: 'X').serie, 'Parte do Todo');
  });

  test(
    'cada pasta vira a sua série, e pasta só de ano leva a de cima',
    () async {
      SharedPreferences.setMockInitialValues({});
      final r = Directory.systemTemp.createTempSync('nx_nomes');
      addTearDown(() => r.deleteSync(recursive: true));
      for (final f in [
        'Spidey (2016)/Capítulo 01.cbz',
        'Venom/Capítulo 01.cbz',
        'O Superior/2018/Capítulo 01.cbz',
        'Homem-Aranha 2099/2015/Capítulo 01.cbz',
        'Ultimate/Anuais/01.cbz',
        'Amigão/Anuais/01.cbz',
      ]) {
        File('${r.path}/$f')
          ..createSync(recursive: true)
          ..writeAsBytesSync([0]);
      }
      final ac = Acervo();
      await ac.adicionarPasta(r.path);
      expect(ac.series.keys, [
        'Amigão Anuais',
        'Homem-Aranha 2099 2015',
        'O Superior 2018',
        'Spidey (2016)',
        'Ultimate Anuais',
        'Venom',
      ]);
    },
  );

  test('acento não joga a série para o fim da lista', () {
    final nomes = ['Zumbis', 'Última Caçada', 'Venom', 'Águia']
      ..sort(compareNatural);
    expect(nomes, ['Águia', 'Última Caçada', 'Venom', 'Zumbis']);
  });
}
