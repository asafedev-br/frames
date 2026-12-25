import 'dart:typed_data';

import 'package:archive/archive_io.dart';

/// Falha ao abrir ou ler um arquivo de quadrinhos.
class ContainerException implements Exception {
  ContainerException(this.path, this.reason);

  final String path;
  final String reason;

  @override
  String toString() => 'Não consegui abrir $path: $reason';
}

/// CBZ ou ZIP aberto sob demanda: só o índice é lido na abertura e cada
/// página é descompactada quando pedida.
class ComicZip {
  ComicZip._(this.path, this._input, this._pages);

  final String path;
  final InputFileStream _input;
  final List<ArchiveFile> _pages;

  static final _image = RegExp(
    r'\.(jpe?g|png|webp|gif|bmp|avif)$',
    caseSensitive: false,
  );

  static ComicZip open(String path) {
    InputFileStream? input;
    try {
      input = InputFileStream(path);
      final archive = ZipDecoder().decodeStream(input);
      final pages =
          archive.files
              .where(
                (f) => f.isFile && _image.hasMatch(f.name) && !ehLixo(f.name),
              )
              .toList()
            ..sort((a, b) => compareNatural(a.name, b.name));
      // ZIP cortado perde o índice do fim e o decodificador o vê como vazio.
      if (archive.files.isEmpty) {
        throw ContainerException(path, 'arquivo inválido ou incompleto');
      }
      if (pages.isEmpty) {
        throw ContainerException(path, 'nenhuma imagem dentro do arquivo');
      }
      return ComicZip._(path, input, pages);
    } on ContainerException {
      input?.closeSync();
      rethrow;
    } catch (error) {
      input?.closeSync();
      throw ContainerException(path, 'arquivo inválido ou incompleto ($error)');
    }
  }

  int get pageCount => _pages.length;

  String pageName(int index) => _pages[index].name;

  Uint8List readPage(int index) {
    final output = OutputMemoryStream();
    try {
      _pages[index].writeContent(output);
    } catch (error) {
      throw ContainerException(path, 'página ${index + 1} danificada ($error)');
    }
    return output.getBytes();
  }

  void close() => _input.closeSync();
}

/// Metadados que o macOS deixa junto das imagens: parecem página e não são.
bool ehLixo(String nome) =>
    nome.startsWith('__MACOSX/') ||
    nome.split(RegExp(r'[/\\]')).last.startsWith('._');

/// Ordem natural: "pag2" vem antes de "pag10". Compara trecho a trecho sem
/// montar listas: ordenar milhares de títulos travava a tela.
int compareNatural(String a, String b) {
  final x = _semAcento(a), y = _semAcento(b);
  var i = 0, j = 0;
  while (i < x.length && j < y.length) {
    final numeroX = _digito(x, i), numeroY = _digito(y, j);
    var fimX = i + 1, fimY = j + 1;
    while (fimX < x.length && _digito(x, fimX) == numeroX) {
      fimX++;
    }
    while (fimY < y.length && _digito(y, fimY) == numeroY) {
      fimY++;
    }
    var de = i, ate = j;
    if (numeroX && numeroY) {
      // Sem os zeros à esquerda, o número mais comprido é o maior.
      while (de < fimX - 1 && x.codeUnitAt(de) == 48) {
        de++;
      }
      while (ate < fimY - 1 && y.codeUnitAt(ate) == 48) {
        ate++;
      }
      final tamanhos = (fimX - de).compareTo(fimY - ate);
      if (tamanhos != 0) return tamanhos;
    }
    while (de < fimX && ate < fimY) {
      final d = x.codeUnitAt(de++) - y.codeUnitAt(ate++);
      if (d != 0) return d.sign;
    }
    final resto = (fimX - de).compareTo(fimY - ate);
    if (resto != 0) return resto;
    i = fimX;
    j = fimY;
  }
  return i < x.length ? 1 : (j < y.length ? -1 : 0);
}

bool _digito(String s, int i) {
  final c = s.codeUnitAt(i);
  return c >= 48 && c <= 57;
}

const _comAcento = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
const _lisas = 'aaaaaeeeeiiiiooooouuuucn';

/// Minúsculas sem acento, para "Última" não vir depois de "Zumbis".
String _semAcento(String texto) {
  final baixo = texto.toLowerCase();
  if (!baixo.codeUnits.any((c) => c > 127)) return baixo;
  return String.fromCharCodes([
    for (final c in baixo.codeUnits)
      switch (_comAcento.indexOf(String.fromCharCode(c))) {
        -1 => c,
        final i => _lisas.codeUnitAt(i),
      },
  ]);
}
