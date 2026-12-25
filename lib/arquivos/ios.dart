import 'dart:io';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// O iOS não deixa o app ler pastas de fora: os quadrinhos ficam na pasta do
/// próprio Frames, que aparece no app Arquivos (No iPhone > Frames).
Future<void> prepararIOS() async {
  final documentos = (await getApplicationDocumentsDirectory()).path;
  await reancorar(await SharedPreferences.getInstance(), documentos);
  FileSelectorPlatform.instance = _Seletor(
    FileSelectorPlatform.instance,
    documentos,
  );
}

final _container = RegExp(
  r'(/private)?/var/mobile/Containers/Data/Application/[0-9A-Fa-f-]{36}',
);

/// O iOS troca o endereço da pasta do app quando ele é reinstalado. Os
/// caminhos guardados passam a apontar para o endereço de agora, para não
/// perder biblioteca nem progresso.
Future<void> reancorar(SharedPreferences guardado, String documentos) async {
  final agora = _container.stringMatch(documentos);
  if (agora == null) return;
  String novo(String texto) => texto.replaceAll(_container, agora);
  for (final chave in guardado.getKeys()) {
    final valor = guardado.get(chave);
    if (valor is String) {
      if (novo(valor) != valor) await guardado.setString(chave, novo(valor));
    } else if (valor is List) {
      final lista = valor.cast<String>();
      final trocada = [for (final item in lista) novo(item)];
      if (trocada.join('\n') != lista.join('\n')) {
        await guardado.setStringList(chave, trocada);
      }
    }
  }
}

class _Seletor extends FileSelectorPlatform {
  _Seletor(this._sistema, this._documentos);

  final FileSelectorPlatform _sistema;
  final String _documentos;

  /// O seletor do sistema entrega uma cópia temporária; ela vai para a pasta
  /// do app, para o progresso valer da próxima vez.
  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    final imagem = (acceptedTypeGroups ?? const <XTypeGroup>[]).any(
      (g) => g.extensions?.contains('png') ?? false,
    );
    final escolhido = await _sistema.openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          uniformTypeIdentifiers: [imagem ? 'public.image' : 'public.data'],
        ),
      ],
    );
    if (escolhido == null || imagem) return escolhido;
    final destino = p.join(_documentos, p.basename(escolhido.path));
    if (!p.equals(destino, escolhido.path)) {
      await File(escolhido.path).copy(destino);
    }
    return XFile(destino);
  }

  @override
  Future<String?> getDirectoryPathWithOptions(
    FileDialogOptions options,
  ) async => _documentos;
}
