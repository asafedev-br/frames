import 'dart:async';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/services.dart';

/// Ponte com o lado Kotlin (MainActivity). Só usada no Android.
const _canal = MethodChannel('frames/android');

/// Troca o seletor de arquivos e de pastas pelo do app: a pasta vem como
/// caminho de verdade (com a permissão pedida antes) e o arquivo guarda o
/// mesmo caminho a cada vez, para o progresso não se perder.
void instalarSeletorAndroid() => FileSelectorPlatform.instance = _Seletor();

class _Seletor extends FileSelectorPlatform {
  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    final path = await _canal.invokeMethod<String>('escolherArquivo');
    return path == null ? null : XFile(path);
  }

  @override
  Future<String?> getDirectoryPathWithOptions(FileDialogOptions options) =>
      _canal.invokeMethod<String>('escolherPasta');
}

/// Avisa cada arquivo que o sistema mandou abrir, inclusive o que abriu o app.
Future<void> ouvirArquivosDoSistema(void Function(String path) abrir) async {
  _canal.setMethodCallHandler((chamada) async {
    if (chamada.method == 'abrir') abrir(chamada.arguments as String);
  });
  final inicial = await _canal.invokeMethod<String>('inicial');
  if (inicial != null) abrir(inicial);
}

/// Nomes das entradas de um RAR, 7Z ou TAR, na ordem do arquivo.
Future<List<String>> listarCompactado(String origem) async =>
    await _canal.invokeListMethod<String>('listar', {'origem': origem}) ??
    const [];

/// Extrai as imagens e o ComicInfo para [destino]; com [indices], só essas
/// entradas. Falso quando algum pedaço não saiu.
Future<bool> extrairCompactado(
  String origem,
  String destino, [
  List<int>? indices,
]) async =>
    await _canal.invokeMethod<bool>('extrair', {
      'origem': origem,
      'destino': destino,
      'indices': indices,
    }) ??
    false;
