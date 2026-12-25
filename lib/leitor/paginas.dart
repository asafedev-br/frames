import 'dart:typed_data';

import '../arquivos/fonte.dart';

/// Guarda só as páginas da vizinhança.
/// A ideia da janela de páginas prontas vem do YACReader (GPL-3.0).
class Paginas {
  Paginas._(this.path, this._fonte);

  final String path;
  final Fonte _fonte;
  final _cache = <int, Future<Uint8List>>{};

  static const atras = 2;
  static const adiante = 3;

  int get total => _fonte.total;

  static Future<Paginas> abrir(String path) async =>
      Paginas._(path, await Fonte.abrir(path));

  /// Índices a manter prontos, na ordem de prioridade.
  /// Com duas páginas na tela a vizinhança é o dobro.
  List<int> janela(int atual, {bool dupla = false}) => [
    atual,
    for (var i = 1; i <= adiante * (dupla ? 2 : 1); i++) ...[
      atual + i,
      if (i <= atras * (dupla ? 2 : 1)) atual - i,
    ],
  ].where((i) => i >= 0 && i < total).toList();

  Future<Uint8List> ler(int index) => _cache[index] ??= _fonte.ler(index);

  void descartarLongeDe(int atual, {bool dupla = false}) {
    final n = dupla ? 2 : 1;
    _cache.removeWhere(
      (i, _) => i < atual - atras * n || i > atual + adiante * n,
    );
  }

  /// Esquece o pedido de uma página, para uma nova tentativa ler de verdade.
  void esquecer(int index) => _cache.remove(index);

  bool? deitada(int index) => _fonte.deitada(index);

  /// Lê sem guardar, só para saber o tamanho.
  Future<Uint8List> medir(int index) => _cache[index] ?? _fonte.ler(index);

  /// Nunca falha: um ComicInfo estragado não impede a leitura.
  Future<bool> declaraManga() async {
    try {
      return await _fonte.declaraManga();
    } catch (_) {
      return false;
    }
  }

  Future<void> fechar() => _fonte.fechar();
}
