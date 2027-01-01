import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/acervo/acervo.dart';
import 'package:nexusreader/acervo/diario.dart';
import 'package:nexusreader/acervo/organizacao.dart';
import 'package:nexusreader/biblioteca/organizar.dart';
import 'package:nexusreader/biblioteca/sua_leitura.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory raiz;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    raiz = Directory.systemTemp.createTempSync('frames_organizar');
  });
  tearDown(() => raiz.deleteSync(recursive: true));

  Future<Acervo> acervoCom(List<String> nomes) async {
    for (final n in nomes) {
      File('${raiz.path}/$n.cbz')
        ..createSync(recursive: true)
        ..writeAsBytesSync([0]);
    }
    // Com subpasta, os nomes dos arquivos mandam.
    Directory('${raiz.path}/vazia').createSync();
    final a = Acervo();
    await a.adicionarPasta(raiz.path);
    return a;
  }

  Set<String> arquivos() => {
    for (final f in raiz.listSync(recursive: true)) f.path,
  };

  test('renomear, juntar e voltar atrás não mexe nos arquivos', () async {
    final a = await acervoCom(['Saga 1', 'Saga 2', 'Zagor 3', 'Azul 1']);
    final antes = arquivos();

    await a.renomearSeries(['Zagor'], 'Saga');
    expect(a.series.keys, ['Azul', 'Saga']);
    expect([for (final o in a.series['Saga']!) o.nome.numero], [1, 2, 3]);

    // Renomear o resultado leva junto o que já tinha sido juntado.
    await a.renomearSeries(['Saga'], 'Epopeia');
    expect(a.series['Epopeia'], hasLength(3));

    final outro = Acervo();
    await outro.carregar();
    expect(outro.series.keys, ['Azul', 'Epopeia']);

    await outro.desfazerNome('Epopeia');
    expect(outro.series.keys, ['Azul', 'Saga', 'Zagor']);
    expect(arquivos(), antes);
  });

  test('corrigir uma edição muda só ela', () async {
    final a = await acervoCom(['Saga 1', 'Saga 2', 'scan perdido']);
    final solta = a.series['scan perdido']!.single;
    await a.corrigir(solta, 'Saga', 3);
    expect([for (final o in a.series['Saga']!) o.nome.numero], [1, 2, 3]);
    final certa = a.series['Saga']!.last;
    expect(a.corrigida(certa), isTrue);

    // Juntar depois leva a corrigida.
    await a.renomearSeries(['Saga'], 'Nova');
    expect(a.series['Nova'], hasLength(3));
    await a.descorrigir(certa);
    expect(a.series.keys, ['Nova', 'scan perdido']);
  });

  test('coleção guarda a ordem e aguenta pasta fora do ar', () async {
    final a = await acervoCom(['Saga 1', 'Saga 2', 'Zagor 3']);
    final o = a.obras;
    final c = await a.criarColecao('  Evento ');
    expect(await a.porNaColecao(c.id, o), 3);
    expect(await a.porNaColecao(c.id, o), 0);
    await a.moverNaColecao(c.id, 2, 0);
    expect(
      [for (final x in a.daColecao(c)) x.nome.titulo],
      ['Zagor 3', 'Saga 1', 'Saga 2'],
    );
    await a.moverNaColecao(c.id, 0, 1);
    expect(a.daColecao(c)[1].nome.titulo, 'Zagor 3');

    expect(a.seguirNaColecao(c)!.nome.titulo, 'Saga 1');
    await a.marcar(a.daColecao(c).first.path, 9, 10);
    expect(a.seguirNaColecao(c)!.nome.titulo, 'Zagor 3');

    final guardada = File('${raiz.path}/Zagor 3.cbz');
    final bytes = guardada.readAsBytesSync();
    guardada.deleteSync();
    final outro = Acervo();
    await outro.carregar();
    expect(outro.colecoes.single.nome, 'Evento');
    expect(outro.daColecao(outro.colecoes.single), hasLength(2));
    guardada.writeAsBytesSync(bytes);
    await outro.varrer();
    expect(outro.daColecao(outro.colecoes.single), hasLength(3));

    await outro.apagarColecao(outro.colecoes.single.id);
    expect(outro.colecoes, isEmpty);
  });

  test('repetidas aparecem, escondem e voltam', () async {
    final a = await acervoCom(['Saga 1', 'outra/Saga 1', 'Saga 2']);
    final grupo = repetidas(a.series).single;
    expect(grupo, hasLength(2));
    await a.esconder([grupo.last], true);
    expect(a.obras, hasLength(2));
    expect(repetidas(a.series), isEmpty);
    expect(a.escondidas.single.path, grupo.last.path);
    await a.esconder(a.escondidas, false);
    expect(a.obras, hasLength(3));
  });

  test('o que falta entre a primeira e a última', () async {
    final a = await acervoCom([
      for (final n in [1, 2, 4, 9, 11]) 'Saga $n',
      'Anual 1',
      'Anual 2019',
    ]);
    final n = faltando(a.series['Saga']!);
    expect(n, [3, 5, 6, 7, 8, 10]);
    expect(emFaixas(n, (a, b) => '$a a $b'), '3, 5 a 8, 10');
    // Número que é ano não inventa dois mil buracos.
    expect(faltando(a.series['Anual']!), isEmpty);
  });

  test('organização estragada não derruba o resto', () {
    final o = Organizacao()
      ..ler({
        'colecoes': [
          3,
          {
            'id': 'a',
            'nome': 'Boa',
            'caminhos': ['x', 4],
          },
          {'id': 1},
        ],
        'series': {'a': 'B', 'c': 4},
        'edicoes': {
          'x': ['Saga', 2],
          'y': [1],
        },
        'escondidas': 'não',
      });
    expect(o.colecoes.single.caminhos, ['x']);
    expect(o.series, {'a': 'B'});
    expect(o.edicoes.keys, ['x']);
    final volta = Organizacao()..ler(jsonDecode(jsonEncode(o)));
    expect(volta.edicoes, o.edicoes);
    Organizacao().ler('lixo');
  });

  test('diário: conta páginas novas, dias seguidos e conquistas', () async {
    final d = Diario();
    final hoje = DateTime(2026, 3, 10);
    expect(
      d.anotar('a', de: null, para: 0, terminou: false, agora: hoje),
      isFalse,
    );
    d.anotar('a', de: 0, para: 1, terminou: false, agora: hoje);
    // Ir e voltar não conta de novo.
    d.anotar('a', de: 1, para: 0, terminou: false, agora: hoje);
    d.anotar('a', de: 1, para: 2, terminou: false, agora: hoje);
    // Salto na régua não é leitura.
    d.anotar('a', de: 2, para: 20, terminou: false, agora: hoje);
    expect(d.paginas, 2);
    d.anotar('b', de: 0, para: 1, terminou: true, agora: DateTime(2026, 3, 9));
    d.anotar('b', de: 0, para: 1, terminou: true, agora: DateTime(2026, 3, 8));
    expect(d.sequencia(hoje), 3);
    expect(d.sequencia(DateTime(2026, 3, 11)), 3);
    expect(d.sequencia(DateTime(2026, 3, 12)), 0);
    expect(d.maiorSequencia, 3);

    final a = await acervoCom(['Saga 1', 'Saga 2', 'Saga 3']);
    a.marcarLidas(a.obras, true);
    final ganhas = {
      for (final c in conquistas(a))
        if (c.ganha) c.nome,
    };
    expect(ganhas, {'Primeira edição', 'Série completa'});
    a.dispose();
  });

  test('favoritas ficam guardadas', () async {
    final a = await acervoCom(['Saga 1', 'Saga 2']);
    await a.favoritar([a.obras.first], true);
    final outro = Acervo();
    await outro.carregar();
    expect([for (final o in outro.obras) outro.favorita(o)], [true, false]);
  });

  for (final tela in const [Size(360, 640), Size(1280, 800)]) {
    testWidgets('telas de organizar em ${tela.width}', (tester) async {
      tester.view
        ..physicalSize = tela
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late Acervo a;
      await tester.runAsync(() async {
        a = await acervoCom(['Saga 1', 'outra/Saga 1', 'Saga 4', 'Zagor 1']);
      });
      addTearDown(a.dispose);
      String? lido;
      List<Obra>? comFila;
      await tester.pumpWidget(
        MaterialApp(
          home: Organizar(
            acervo: a,
            ler: (path, {fila}) async {
              lido = path;
              comFila = fila;
            },
          ),
        ),
      );
      Future<void> assentar() async {
        for (var i = 0; i < 8; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.tap(find.text('Nova coleção'));
      await assentar();
      await tester.enterText(find.byType(TextField), 'Evento');
      await tester.tap(find.text('Criar'));
      await assentar();
      expect(find.text('Coleção vazia'), findsOneWidget);
      await tester.tap(find.text('Adicionar edições'));
      await assentar();
      await tester.tap(find.text('Zagor 1'));
      await tester.tap(find.text('Saga 4'));
      await tester.pump();
      await tester.tap(find.textContaining('Adicionar 2'));
      await assentar();
      expect(
        [for (final o in a.daColecao(a.colecoes.single)) o.nome.titulo],
        ['Zagor 1', 'Saga 4'],
      );

      // Arrastar pela alça troca a ordem.
      await tester.timedDrag(
        find.byIcon(Icons.drag_handle_rounded).first,
        const Offset(0, 110),
        const Duration(milliseconds: 500),
      );
      await assentar();
      expect(a.daColecao(a.colecoes.single).first.nome.titulo, 'Saga 4');
      await tester.tap(find.text('Ler Saga 4'));
      expect(lido, endsWith('Saga 4.cbz'));
      expect(comFila, hasLength(2));

      await tester.tap(find.byTooltip('Voltar').last);
      await assentar();
      await tester.tap(find.text('Séries'));
      await assentar();
      await tester.tap(find.text('Saga'));
      await tester.tap(find.text('Zagor'));
      await tester.pump();
      await tester.tap(find.text('Juntar 2 séries'));
      await assentar();
      await tester.tap(find.text('Juntar'));
      await assentar();
      expect(a.series.keys, ['Saga']);

      await tester.ensureVisible(find.text('Repetidas'));
      await tester.tap(find.text('Repetidas'));
      await assentar();
      expect(find.text('Esconder'), findsNWidgets(3));
      await tester.tap(find.text('Esconder').first);
      await assentar();
      expect(a.obras, hasLength(3));
      await tester.ensureVisible(find.text('Faltando'));
      await tester.tap(find.text('Faltando'));
      await assentar();
      expect(find.text('2, 3'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: SuaLeitura(acervo: a, hoje: DateTime(2026, 3, 10)),
        ),
      );
      await assentar();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });
  }
}
