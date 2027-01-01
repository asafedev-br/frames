import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Uma entrada do ZIP: onde está e como foi guardada.
class EntradaZip {
  const EntradaZip(
    this.nome,
    this.onde,
    this.guardado,
    this.tamanho, {
    required this.comprimida,
  });

  final String nome;

  /// Posição do cabeçalho da entrada no arquivo.
  final int onde;

  /// Bytes no arquivo e bytes depois de descompactar.
  final int guardado;
  final int tamanho;
  final bool comprimida;

  /// Os primeiros [ate] bytes da entrada, ou ela inteira.
  Uint8List ler(String path, {int? ate}) {
    final arquivo = File(path).openSync();
    try {
      arquivo.setPositionSync(onde);
      final cabecalho = ByteData.sublistView(arquivo.readSync(30));
      if (cabecalho.lengthInBytes < 30 ||
          cabecalho.getUint32(0, Endian.little) != 0x04034b50) {
        throw const FormatException('entrada fora do lugar');
      }
      // O tamanho do nome e do extra aqui pode ser outro que o do índice.
      arquivo.setPositionSync(
        onde +
            30 +
            cabecalho.getUint16(26, Endian.little) +
            cabecalho.getUint16(28, Endian.little),
      );
      final parte = ate != null && ate < guardado;
      final dados = arquivo.readSync(parte ? ate : guardado);
      if (parte) return comprimida ? _comeco(dados) : dados;
      if (dados.length != guardado) {
        throw const FormatException('entrada cortada');
      }
      if (!comprimida) return dados;
      final saida = ZLibDecoder(raw: true).convert(dados);
      if (saida.length != tamanho) {
        throw const FormatException('entrada estragada');
      }
      return saida is Uint8List ? saida : Uint8List.fromList(saida);
    } finally {
      arquivo.closeSync();
    }
  }

  /// Descompacta o que der de um pedaço.
  static Uint8List _comeco(Uint8List dados) {
    final filtro = RawZLibFilter.inflateFilter(raw: true)
      ..process(dados, 0, dados.length);
    final saida = BytesBuilder(copy: false);
    while (true) {
      final pedaco = filtro.processed(flush: false);
      if (pedaco == null || pedaco.isEmpty) break;
      saida.add(pedaco);
    }
    return saida.takeBytes();
  }
}

/// O índice de um ZIP, lido direto do fim do arquivo. Nulo quando há algo fora
/// do comum (ZIP64, senha, outro método): aí quem abre é o pacote archive.
List<EntradaZip>? lerIndiceZip(String path) {
  final arquivo = File(path).openSync();
  try {
    final tamanho = arquivo.lengthSync();
    final sobra = tamanho < 65557 ? tamanho : 65557;
    if (sobra < 22) return null;
    arquivo.setPositionSync(tamanho - sobra);
    final fim = arquivo.readSync(sobra);
    final d = ByteData.sublistView(fim);
    var f = fim.length - 22;
    while (f >= 0 && d.getUint32(f, Endian.little) != 0x06054b50) {
      f--;
    }
    if (f < 0) return null;
    final quantas = d.getUint16(f + 10, Endian.little);
    final bytes = d.getUint32(f + 12, Endian.little);
    final inicio = d.getUint32(f + 16, Endian.little);
    if (d.getUint16(f + 4, Endian.little) != 0 ||
        quantas == 0 ||
        quantas == 0xffff ||
        inicio == 0xffffffff ||
        // Algo colado antes do ZIP desloca tudo.
        inicio + bytes != tamanho - sobra + f) {
      return null;
    }
    arquivo.setPositionSync(inicio);
    final indice = arquivo.readSync(bytes);
    if (indice.length != bytes) return null;
    final i = ByteData.sublistView(indice);
    final entradas = <EntradaZip>[];
    var p = 0;
    for (var n = 0; n < quantas; n++) {
      if (p + 46 > bytes || i.getUint32(p, Endian.little) != 0x02014b50) {
        return null;
      }
      final marcas = i.getUint16(p + 8, Endian.little);
      final metodo = i.getUint16(p + 10, Endian.little);
      final guardado = i.getUint32(p + 20, Endian.little);
      final inteiro = i.getUint32(p + 24, Endian.little);
      final nome = i.getUint16(p + 28, Endian.little);
      final resto =
          i.getUint16(p + 30, Endian.little) +
          i.getUint16(p + 32, Endian.little);
      final onde = i.getUint32(p + 42, Endian.little);
      if (marcas & 1 != 0 ||
          (metodo != 0 && metodo != 8) ||
          guardado == 0xffffffff ||
          inteiro == 0xffffffff ||
          onde == 0xffffffff ||
          p + 46 + nome > bytes) {
        return null;
      }
      final letras = Uint8List.sublistView(indice, p + 46, p + 46 + nome);
      String texto;
      try {
        texto = utf8.decode(letras);
      } on FormatException {
        texto = latin1.decode(letras);
      }
      if (!texto.endsWith('/')) {
        entradas.add(
          EntradaZip(texto, onde, guardado, inteiro, comprimida: metodo == 8),
        );
      }
      p += 46 + nome + resto;
    }
    return entradas;
  } finally {
    arquivo.closeSync();
  }
}
