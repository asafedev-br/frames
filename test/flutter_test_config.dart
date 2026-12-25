import 'dart:async';

import 'package:nexusreader/estilos/textos.dart';

/// Os testes esperam português, seja qual for o idioma da máquina.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  idiomaDoAparelhoNoTeste = 'pt';
  await testMain();
}
