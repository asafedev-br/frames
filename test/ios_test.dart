import 'package:flutter_test/flutter_test.dart';
import 'package:nexusreader/arquivos/ios.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const antes =
      '/var/mobile/Containers/Data/Application/11111111-1111-1111-1111-111111111111';
  const depois =
      '/var/mobile/Containers/Data/Application/22222222-2222-2222-2222-222222222222';

  test('caminhos guardados acompanham a pasta nova do app', () async {
    SharedPreferences.setMockInitialValues({
      'pastas': <String>['$antes/Documents'],
      'progresso': '{"$antes/Documents/a.cbz":{"p":3}}',
      'pagina': 4,
    });
    final guardado = await SharedPreferences.getInstance();

    await reancorar(guardado, '$depois/Documents');

    expect(guardado.getStringList('pastas'), ['$depois/Documents']);
    expect(
      guardado.getString('progresso'),
      '{"$depois/Documents/a.cbz":{"p":3}}',
    );
    expect(guardado.getInt('pagina'), 4);
  });
}
