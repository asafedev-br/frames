import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexusreader/aparencia.dart';
import 'package:nexusreader/estilos/ios/cores_ios.dart';
import 'package:nexusreader/main.dart';
import 'package:nexusreader/tema.dart';
import 'package:shared_preferences/shared_preferences.dart';

ColorScheme _ios(bool escuro, bool preto) => temaIos(
  escuro: escuro,
  preto: preto,
  semente: null,
  estilo: const Estilo(),
).colorScheme;

void main() {
  test('todo tema com qualquer cor mantém contraste AA', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final sementes = <Color?>[
      null,
      const Color(0xFFFFFFFF),
      const Color(0xFF000000),
      const Color(0xFFFFFF00),
      for (final (_, cor) in destaquesProntos) cor,
      for (var h = 0; h < 360; h += 15)
        for (final s in [.2, .6, 1.0])
          for (final l in [.15, .5, .85])
            HSLColor.fromAHSL(1, h.toDouble(), s, l).toColor(),
    ];
    final bases = {
      'claro': Cores.claro,
      'escuro': Cores.escuro,
      'preto': Cores.preto,
      'gibi': Cores.gibi,
      'gibiNoLeitor': Cores.gibiNoLeitor,
      'ios claro': _ios(false, false),
      'ios escuro': _ios(true, false),
      'ios preto': _ios(true, true),
    };
    for (final MapEntry(key: nome, value: base) in bases.entries) {
      for (final semente in sementes) {
        final c = pintar(base, semente);
        final fundos = [c.surface, c.surfaceContainer, grupoDe(c)];
        final pares = <String, (Color, List<Color>)>{
          'texto': (c.onSurface, [...fundos, c.primaryContainer]),
          'apoio': (c.onSurfaceVariant, [...fundos, c.primaryContainer]),
          'destaque': (c.primary, fundos),
          'sobre destaque': (c.onPrimary, [c.primary]),
          'erro': (c.error, [c.surface]),
          'aviso': (c.onInverseSurface, [c.inverseSurface]),
          'ação do aviso': (c.inversePrimary, [c.inverseSurface]),
        };
        for (final MapEntry(key: par, value: (frente, atras))
            in pares.entries) {
          for (final fundo in atras) {
            expect(
              contraste(frente, fundo),
              greaterThanOrEqualTo(4.5),
              reason: '$nome, $semente, $par sobre $fundo',
            );
          }
        }
      }
    }
  });

  test('a escolha fica guardada e chega à leitura', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final a = Aparencia()
      ..escolherBrilho(Brilho.preto)
      ..usarCor(const Color(0xFF3C9A52));
    await Future<void>.delayed(Duration.zero);
    final b = Aparencia();
    await b.carregar();
    expect(b.brilho, Brilho.preto);
    expect(b.corEscolhida, const Color(0xFF3C9A52));
    final estilo = b.temaEscuro.extension<Estilo>()!;
    expect(estilo.fundoDoLeitor, const Color(0xFF000000));
    expect(estilo.leitor.primary, b.temaEscuro.colorScheme.primary);
    a.dispose();
    b.dispose();
  });

  for (final tamanho in const [
    Size(1440, 900),
    Size(390, 844),
    Size(844, 390),
    Size(360, 640),
  ]) {
    testWidgets('troca tema, claro/escuro e cor em $tamanho', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final a = Aparencia();
      await tester.pumpWidget(NexusReader(aparencia: a));
      await tester.pumpAndSettle();
      final botao = find.text('Configurações');
      await tester.ensureVisible(botao.first);
      await tester.tap(botao.first);
      await tester.pumpAndSettle();
      // Sem biblioteca, o Frames abre ao lado e os outros em tela cheia.
      for (final jeito in [...Jeito.values, Jeito.ios, Jeito.frames]) {
        a.escolherTema(jeito);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: jeito.nome);
        expect(find.text('Pixel Style'), findsWidgets, reason: jeito.nome);
        expect(find.textContaining('Jeito'), findsNothing);
        for (final brilho in Brilho.values) {
          a.escolherBrilho(brilho);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: brilho.nome);
        }
        a.usarCor(const Color(0xFF3C9A52));
        await tester.pumpAndSettle();
        a.usarCorDoSistema();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: jeito.nome);
      }
    });
  }

  test('de fábrica: Frames, sistema e a cor do sistema', () {
    final a = Aparencia();
    expect(a.jeito, Jeito.frames);
    expect(a.brilho, Brilho.sistema);
    expect(a.corVemDoSistema, isTrue);
    a.dispose();
  });

  test('escolhas antigas viram tema, claro/escuro e cor', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (tema, jeito, novoJeito, brilho) in [
      ('noite', 'iphone', Jeito.ios, Brilho.escuro),
      ('claro', 'android', Jeito.pixel, Brilho.claro),
      ('gibi', 'frames', Jeito.quadrinhos, Brilho.claro),
    ]) {
      SharedPreferences.setMockInitialValues({
        'tema': tema,
        'visual': '{"jeito":"$jeito"}',
      });
      final a = Aparencia();
      await a.carregar();
      expect(a.jeito, novoJeito);
      expect(a.brilho, brilho);
      a.dispose();
    }
  });
}
