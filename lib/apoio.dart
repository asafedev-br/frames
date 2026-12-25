import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Único lugar do link de doação (provisório: o dono vai mandar o dele).
const linkDeApoio = 'https://ko-fi.com/asafedevbr';

/// Abre o navegador sem pacote extra.
Future<void> apoiar() async {
  try {
    if (Platform.isWindows) {
      await Process.start('rundll32', [
        'url.dll,FileProtocolHandler',
        linkDeApoio,
      ]);
    } else if (Platform.isLinux) {
      await Process.start('xdg-open', [linkDeApoio]);
    } else {
      // Android: quem abre é o MainActivity.
      await const MethodChannel('frames/android')
          .invokeMethod<void>('abrirLink', linkDeApoio);
    }
  } on Exception catch (e) {
    // Sem navegador, o endereço fica copiado.
    debugPrint('Não abriu o link de apoio: $e');
    await Clipboard.setData(const ClipboardData(text: linkDeApoio));
  }
}
