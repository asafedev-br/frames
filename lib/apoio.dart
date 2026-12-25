import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Único lugar do link de doação.
const linkDeApoio = 'https://ko-fi.com/asafedevbr';

/// Abre o navegador sem pacote extra.
Future<void> apoiar() => abrirLink(linkDeApoio);

Future<void> abrirLink(String endereco) async {
  try {
    if (Platform.isWindows) {
      await Process.start('rundll32', [
        'url.dll,FileProtocolHandler',
        endereco,
      ]);
    } else if (Platform.isLinux) {
      await Process.start('xdg-open', [endereco]);
    } else {
      // Android: quem abre é o MainActivity.
      await const MethodChannel('frames/android')
          .invokeMethod<void>('abrirLink', endereco);
    }
  } on Exception catch (e) {
    // Sem navegador, o endereço fica copiado.
    debugPrint('Não abriu o link: $e');
    await Clipboard.setData(ClipboardData(text: endereco));
  }
}
