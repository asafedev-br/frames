import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/acervo/nome.dart';
import 'package:nexusreader/arquivos/fonte.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

class _Caminhos extends PathProviderPlatform {
  _Caminhos(this.p);
  final String p;
  @override
  Future<String?> getApplicationCachePath() async => p;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory d;
  setUp(() {
    d = Directory.systemTemp.createTempSync('nx_sonda');
    PathProviderPlatform.instance = _Caminhos(d.path);
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() {
    try {
      d.deleteSync(recursive: true);
    } catch (_) {}
  });

  Archive paginas(List<String> nomes) {
    final a = Archive();
    for (final n in nomes) {
      a.addFile(ArchiveFile.bytes(n, base64Decode(_png)));
    }
    return a;
  }

  String cbz(String nome, List<String> nomes) =>
      (File('${d.path}/$nome')
            ..createSync(recursive: true)
            ..writeAsBytesSync(ZipEncoder().encode(paginas(nomes))))
          .path;

  test('capa que falhou volta depois de consertar o arquivo', () async {
    final f = File('${d.path}/q/a 1.cbz')
      ..createSync(recursive: true)
      ..writeAsBytesSync([0]);
    final ac = Acervo();
    await ac.adicionarPasta(f.parent.path);
    expect((await ac.capa(ac.obras.first)).arquivo, isNull);
    cbz('q/a 1.cbz', ['p.png']);
    f.setLastModifiedSync(DateTime.now().add(const Duration(seconds: 5)));
    await ac.varrer();
    expect((await ac.capa(ac.obras.first)).arquivo, isNotNull);
  });

  test('capa vazia no cache é refeita', () async {
    cbz('q/a 1.cbz', ['p.png']);
    final ac = Acervo();
    await ac.adicionarPasta('${d.path}/q');
    (await ac.capa(ac.obras.first)).arquivo!.writeAsBytesSync([]);
    final outro = Acervo();
    await outro.carregar();
    final capa = (await outro.capa(outro.obras.first)).arquivo;
    expect(capa, isNotNull);
    expect(capa!.lengthSync(), greaterThan(0));
  });

  test('terminado em duas páginas sai de "Lendo agora"', () async {
    final ac = Acervo();
    await ac.carregar();
    await ac.marcar('x', 8, 10, visiveis: 2);
    final obra = Obra('x', Nome.de('x'), DateTime.now());
    expect(ac.emAndamento(obra), isFalse);
    final outro = Acervo();
    await outro.carregar();
    expect(outro.emAndamento(obra), isFalse);
    await outro.marcar('x', 3, 10, visiveis: 2); // releitura
    expect(outro.emAndamento(obra), isTrue);
  });

  test('uma entrada ruim não apaga o resto do progresso', () async {
    SharedPreferences.setMockInitialValues({
      'progresso':
          '{"a":{"p":null,"t":1,"q":1},"b":{"p":3,"t":9,"q":1,"l":false}}',
    });
    final ac = Acervo();
    await ac.carregar();
    expect(ac.progresso('b')?.pagina, 3);
  });

  test('o progresso guardado não espera a varredura', () async {
    for (var i = 0; i < 300; i++) {
      File('${d.path}/m/S $i.cbz')
        ..createSync(recursive: true)
        ..writeAsBytesSync([0]);
    }
    SharedPreferences.setMockInitialValues({
      'pastas': ['${d.path}/m'],
      'progresso': '{"b":{"p":3,"t":9,"q":1,"l":false}}',
    });
    final ac = Acervo();
    await ac.lerGuardado();
    expect(ac.progresso('b')?.pagina, 3);
    expect(ac.obras, isEmpty, reason: 'ainda varrendo');
    await ac.carregar();
    expect(ac.obras.length, 300);
  });

  test('epub com acento, apóstrofo e % mantém todas as páginas', () async {
    for (final caso in ['página', "homem's", '100%']) {
      final a = Archive();
      void texto(String nome, String t) =>
          a.addFile(ArchiveFile.bytes(nome, utf8.encode(t)));
      texto('META-INF/container.xml', '<r full-path="b.opf"/>');
      texto('b.opf', '<item id="a" href="a.xhtml"/><itemref idref="a"/>');
      texto('a.xhtml', '<img src="1.png"/><img src="$caso.png"/>');
      a.addFile(ArchiveFile.bytes('1.png', [1]));
      a.addFile(ArchiveFile.bytes('$caso.png', [2]));
      final f = File('${d.path}/l.epub')
        ..writeAsBytesSync(ZipEncoder().encode(a));
      final fonte = await Fonte.abrir(f.path);
      expect(fonte.total, 2, reason: caso);
      expect(await fonte.ler(1), [2], reason: caso);
    }
  });

  test('lixo do macOS não vira página', () async {
    final zip = await Fonte.abrir(
      cbz('m.cbz', ['p1.png', '._p1.png', 'c/._p2.png']),
    );
    expect(zip.total, 1);
    for (final n in ['p1.png', '._p1.png']) {
      File('${d.path}/solta/$n')
        ..createSync(recursive: true)
        ..writeAsBytesSync(base64Decode(_png));
    }
    expect((await Fonte.abrir('${d.path}/solta')).total, 1);
  });

  test('cbt com nome fora da página de código abre', () async {
    for (final nome in ['Épico ★', '蜘蛛']) {
      final f = File('${d.path}/$nome.cbt')
        ..writeAsBytesSync(TarEncoder().encode(paginas(['1.png'])));
      final fonte = await Fonte.abrir(f.path);
      expect(fonte.total, 1, reason: nome);
      await fonte.fechar();
    }
  }, testOn: 'windows');
}
