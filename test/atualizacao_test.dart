import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexusreader/atualizacao.dart';

void main() {
  Map<String, dynamic> release(String tag, {String? url, String? resumo}) => {
    'tag_name': tag,
    'assets': [
      {
        'browser_download_url':
            url ??
            'https://github.com/asafedev-br/frames/releases/download/$tag/frames-instalar.exe',
        'digest': resumo ?? 'sha256:abc',
      },
    ],
  };

  test('a versão do código é a do pubspec', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: $versao+'),
    );
  });

  test('só versão mais nova, do repositório certo e com SHA-256', () {
    Object? achar(Map<String, dynamic> r) =>
        acharNovidade(r, '1.0.0', '-instalar.exe');
    expect(achar(release('v1.0.1')), isNotNull);
    expect(achar(release('v1.0.0')), isNull);
    expect(achar(release('v0.9.9')), isNull);
    expect(achar(release('v2.0.0', resumo: 'null')), isNull);
    expect(
      achar(release('v2.0.0', url: 'https://x.test/frames-instalar.exe')),
      isNull,
    );
    expect(maisNova('1.10.0', '1.9.0'), isTrue);
  });
}
