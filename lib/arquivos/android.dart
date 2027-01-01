import 'dart:async';
import 'dart:io';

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
    if (chamada.method == 'volume') {
      aoApertarVolume?.call(chamada.arguments as int);
    }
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

/// Interrompe a extração que grava em [destino]: o quadrinho foi fechado.
Future<void> pararExtracao(String destino) =>
    _canal.invokeMethod('parar', destino);

/// Capa ou página já reduzida, em JPEG gravado em [destino], feita com os
/// decodificadores do próprio Android. Falso quando o arquivo não colabora.
Future<bool> reduzirNoAndroid(
  String origem,
  String destino,
  int indice,
  int largura,
) async =>
    await _canal.invokeMethod<bool>('reduzir', {
      'origem': origem,
      'destino': destino,
      'indice': indice,
      'largura': largura,
    }) ??
    false;

/// Pede à tela de início um atalho com a capa. Falso quando ela não aceita.
Future<bool> fixarNaTelaDeInicio(
  String caminho,
  String titulo,
  String? capa,
) async =>
    await _canal.invokeMethod<bool>('fixar', {
      'caminho': caminho,
      'titulo': titulo,
      'capa': capa,
    }) ??
    false;

/// Quem está na tela e quer os botões de volume: 1 avança, -1 volta.
void Function(int sentido)? aoApertarVolume;

bool _volumeEmUso = false;

/// Enquanto em uso, os botões de volume não mexem no som.
void usarBotoesDeVolume(bool usar) {
  if (usar == _volumeEmUso || !Platform.isAndroid) return;
  _volumeEmUso = usar;
  unawaited(_canal.invokeMethod<void>('volume', usar));
}

Future<void> manterTelaAcesa(bool acesa) =>
    _canal.invokeMethod<void>('acesa', acesa);
