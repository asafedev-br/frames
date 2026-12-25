import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/acervo/nome.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory raiz;

  setUp(() => raiz = Directory.systemTemp.createTempSync('nexus_bib'));
  tearDown(() async {
    // A lista em cache é gravada sem espera; no Windows pode segurar a pasta.
    try {
      raiz.deleteSync(recursive: true);
    } on FileSystemException {
      // Sobra no diretório temporário.
    }
  });

  String pasta(String nome, List<String> arquivos) {
    final dir = Directory('${raiz.path}${Platform.pathSeparator}$nome')
      ..createSync(recursive: true);
    for (final a in arquivos) {
      File('${dir.path}${Platform.pathSeparator}$a')
        ..createSync(recursive: true)
        ..writeAsBytesSync([0]);
    }
    return dir.path;
  }

  Future<SharedPreferences> prefs() => SharedPreferences.getInstance();

  /// O que a versão anterior deixava guardado.
  void antigo(String dir, {String? bibliotecas}) {
    final saga = '$dir${Platform.pathSeparator}Saga 1.cbz';
    SharedPreferences.setMockInitialValues({
      'pastas': [dir],
      'progresso': jsonEncode({
        saga: {'p': 3, 't': 10, 'q': 5, 'l': false},
      }),
      'marcadores': jsonEncode({
        saga: [2, 7],
      }),
      'bibliotecas': ?bibliotecas,
    });
  }

  test('migra pastas para "Minha biblioteca" sem perder nada', () async {
    final dir = pasta('velhos', ['Saga 1.cbz']);
    antigo(dir);
    final progresso = (await prefs()).getString('progresso');
    final marcadores = (await prefs()).getString('marcadores');

    final a = Acervo();
    await a.carregar();
    final b = a.bibliotecas.single;
    expect((b.nome, b.direcao), ('Minha biblioteca', Direcao.ocidental));
    expect(b.pastas, [dir]);
    expect(a.atual, isNull);
    final obra = a.obras.single;
    expect(a.progresso(obra.path)!.pagina, 3);
    expect(a.lendo.single.path, obra.path);
    expect(await a.marcadores(obra.path), {2, 7});
    // Nada antigo é apagado nem reescrito.
    expect((await prefs()).getStringList('pastas'), [dir]);
    expect((await prefs()).getString('progresso'), progresso);
    expect((await prefs()).getString('marcadores'), marcadores);

    // Rodar de novo dá o mesmo resultado.
    final guardado = (await prefs()).getString('bibliotecas');
    final outro = Acervo();
    await outro.carregar();
    expect(outro.bibliotecas.single.id, b.id);
    expect((await prefs()).getString('bibliotecas'), guardado);
  });

  test('sem pastas, começa vazio', () async {
    SharedPreferences.setMockInitialValues({});
    final a = Acervo();
    await a.carregar();
    expect(a.bibliotecas, isEmpty);
    expect(a.obras, isEmpty);
  });

  test('bibliotecas ilegíveis são guardadas e refeitas das pastas', () async {
    final dir = pasta('velhos', ['Saga 1.cbz']);
    antigo(dir, bibliotecas: '{quebrado');
    final a = Acervo();
    await a.carregar();
    expect((await prefs()).getString('bibliotecas_ruim'), '{quebrado');
    expect(a.bibliotecas.single.pastas, [dir]);
    expect(a.progresso(a.obras.single.path)!.pagina, 3);
  });

  test('criar, renomear, escolher e remover sem tocar em arquivo', () async {
    SharedPreferences.setMockInitialValues({});
    final hq = pasta('hq', ['Saga 1.cbz', 'Saga 2.cbz']);
    final manga = pasta('manga', ['Berserk v01.cbz', 'Saga 1.cbz']);

    final a = Acervo();
    final um = await a.criar('HQs', Direcao.ocidental, [hq]);
    final dois = await a.criar('Mangá', Direcao.manga, [manga]);
    expect(a.obras.length, 4);
    expect(a.obrasDe(dois.id).length, 2);
    // Séries homônimas não se misturam.
    expect(a.seriesDe(um.id).keys, ['Saga']);
    expect(a.series.keys, ['Berserk', 'Saga (HQs)', 'Saga (Mangá)']);

    final berserk = a.obrasDe(dois.id).first.path;
    await a.marcar(berserk, 1, 10);
    await a.salvarAgora();
    expect(a.lendoDe(um.id), isEmpty);
    expect(a.lendoDe(dois.id).single.path, berserk);

    await a.renomear(um.id, 'Ocidentais');
    await a.escolher(dois.id);
    await a.reordenar(dois.id, -1);
    final b = Acervo();
    await b.carregar();
    expect([for (final x in b.bibliotecas) x.nome], ['Mangá', 'Ocidentais']);
    expect(b.atual!.id, dois.id);

    await b.remover(dois.id);
    expect(b.atual, isNull);
    expect(b.bibliotecas.single.id, um.id);
    expect(b.obras.length, 2);
    expect(File(berserk).existsSync(), isTrue);
    expect(b.progresso(berserk)!.pagina, 1);
  });

  test('tipo do caminho: pasta mais funda, escolhida no empate', () async {
    SharedPreferences.setMockInitialValues({});
    final tudo = pasta('tudo', ['a.cbz']);
    final dentro = pasta('tudo${Platform.pathSeparator}toons', ['b.cbz']);

    final a = Acervo();
    final hq = await a.criar('HQ', Direcao.ocidental, [tudo]);
    await a.criar('Toons', Direcao.webtoon, [dentro]);
    String em(String d) => '$d${Platform.pathSeparator}x.cbz';
    expect(a.direcaoDe(em(tudo)), Direcao.ocidental);
    expect(a.direcaoDe(em(dentro)), Direcao.webtoon);
    expect(a.direcaoDe(em('${tudo}2')), Direcao.ocidental);
    expect(a.bibliotecaDe(em('${tudo}2')), isNull);
    // Cada arquivo conta uma vez em "Tudo".
    expect(a.obras.length, 2);

    final manga = await a.criar('Mangá', Direcao.manga, [tudo]);
    expect(a.direcaoDe(em(tudo)), Direcao.ocidental);
    await a.escolher(manga.id);
    expect(a.direcaoDe(em(tudo)), Direcao.manga);
    expect(a.obrasDe(hq.id).length, 2);
    expect(a.obras.length, 2);
  });

  test('a primeira pasta cria a biblioteca com o nome dela', () async {
    SharedPreferences.setMockInitialValues({});
    final dir = pasta('Gibis', ['a.cbz']);
    final a = Acervo();
    await a.adicionarPasta(dir);
    await a.adicionarPasta(dir);
    expect(a.bibliotecas.single.nome, 'Gibis');
    expect(a.bibliotecas.single.pastas, [dir]);
    await a.removerPasta(dir);
    expect(a.obras, isEmpty);
    expect(File('$dir${Platform.pathSeparator}a.cbz').existsSync(), isTrue);
  });

  test('capítulos usam o nome da pasta de cima', () {
    for (final arquivo in [
      'Chapter 001',
      'chap 2',
      'Ch.3',
      'c001',
      'Capitulo 4',
      'Capítulo 3',
      'Cap. 5',
      'Episode 6',
      'Episodio 7',
      'Ep 12',
      'Volume 2',
      'Vol. 3',
      'v01',
      'Tome 4',
    ]) {
      expect(Nome.de(arquivo, pasta: 'Tower').serie, 'Tower', reason: arquivo);
    }
    expect(Nome.de('V de Vingança', pasta: 'Pasta').serie, 'V de Vingança');
    expect(Nome.de('Epic 2', pasta: 'Pasta').serie, 'Epic');
    expect(Nome.de('Berserk v03', pasta: 'Pasta').serie, 'Berserk');
    expect(Nome.daPasta('Volume 2', 'Tower'), 'Tower');
  });
}
