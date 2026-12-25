import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:pdfrx/pdfrx.dart';

import 'android.dart';
import 'container.dart';

/// De onde as páginas vêm: cada formato entrega os bytes de uma imagem.
abstract class Fonte {
  int get total;
  Future<Uint8List> ler(int index);
  Future<void> fechar() async {}

  /// Se o próprio quadrinho diz que se lê da direita para a esquerda. Lido só
  /// ao abrir, nunca na varredura.
  Future<bool> declaraManga() async => false;

  /// A página para uma miniatura de [largura] pontos. Quem sabe desenhar já
  /// pequeno poupa trabalho; os outros entregam a página inteira.
  Future<Uint8List> miniatura(int index, int largura) => ler(index);

  /// Se a página é deitada, quando dá para saber sem ler; nulo se não.
  bool? deitada(int index) => null;

  static const extensoes = [
    'cbz', 'zip', 'cbr', 'rar', 'cb7', '7z', 'cbt', 'tar', 'pdf', 'epub', //
  ];

  /// O tipo é decidido pelo começo do arquivo, não pela extensão: muito CBR
  /// por aí é um ZIP renomeado.
  static Future<Fonte> abrir(String path) async {
    if (FileSystemEntity.isDirectorySync(path)) return _Pasta.abrir(path);
    final inicio = await _inicio(path);
    if (_comeca(inicio, '%PDF'.codeUnits)) return _Pdf.abrir(path);
    if (_compactado(inicio)) return _Pasta.extrair(path);
    return _Zip.abrir(path);
  }

  /// Só a primeira página de um RAR, 7Z ou TAR, sem extrair o resto. Nulo
  /// quando não é um desses ou o atalho falha: aí vale [abrir].
  static Future<Uint8List?> primeiraPagina(String path) async {
    if (FileSystemEntity.isDirectorySync(path)) return null;
    if (!_compactado(await _inicio(path))) return null;
    return _Pasta.primeira(path);
  }

  static Future<Uint8List> _inicio(String path) async {
    try {
      final arquivo = await File(path).open();
      final inicio = await arquivo.read(265);
      await arquivo.close();
      return inicio;
    } on FileSystemException {
      throw ContainerException(path, 'não consegui ler o arquivo');
    }
  }

  static bool _comeca(Uint8List inicio, List<int> marca, [int de = 0]) {
    if (inicio.length < de + marca.length) return false;
    for (var i = 0; i < marca.length; i++) {
      if (inicio[de + i] != marca[i]) return false;
    }
    return true;
  }

  static bool _compactado(Uint8List inicio) =>
      _comeca(inicio, 'Rar!'.codeUnits) ||
      _comeca(inicio, [0x37, 0x7a, 0xbc, 0xaf]) ||
      _comeca(inicio, 'ustar'.codeUnits, 257);
}

/// CBZ, ZIP e EPUB de imagens.
class _Zip extends Fonte {
  _Zip(this.path, this.ordem);

  final String path;

  /// Posição de cada página na ordem natural do ZIP.
  final List<int> ordem;

  @override
  int get total => ordem.length;

  static Future<_Zip> abrir(String path) async {
    final epub = p.extension(path).toLowerCase() == '.epub';
    final ordem = await Isolate.run(() {
      final comic = ComicZip.open(path);
      try {
        final natural = List.generate(comic.pageCount, (i) => i);
        if (!epub) return natural;
        final nomes = [for (final i in natural) comic.pageName(i)];
        final doLivro = _ordemDoEpub(path);
        final achadas = [
          for (final nome in doLivro)
            if (nomes.contains(nome)) nomes.indexOf(nome),
        ];
        return achadas.isEmpty ? natural : achadas;
      } finally {
        comic.close();
      }
    });
    return _Zip(path, ordem);
  }

  @override
  Future<Uint8List> ler(int index) => _extrair(path, ordem[index]);

  @override
  Future<bool> declaraManga() => _lerDeclaracao(path);

  // O ComicInfo manda; sem ele, o EPUB pode declarar no OPF.
  static Future<bool> _lerDeclaracao(String path) {
    final epub = p.extension(path).toLowerCase() == '.epub';
    return Isolate.run(() {
      final entrada = InputFileStream(path);
      try {
        final zip = ZipDecoder().decodeStream(entrada);
        ArchiveFile? info;
        for (final f in zip.files) {
          // O mais perto da raiz vale.
          if (f.isFile &&
              !ehLixo(f.name) &&
              p.posix.basename(f.name).toLowerCase() == 'comicinfo.xml' &&
              (info == null || f.name.length < info.name.length)) {
            info = f;
          }
        }
        if (info != null) return comicInfoPedeManga(_texto(info.content));
        if (!epub) return false;
        for (final f in zip.files) {
          if (f.isFile && f.name.toLowerCase().endsWith('.opf')) {
            if (opfPedeManga(_texto(f.content))) return true;
          }
        }
        return false;
      } finally {
        entrada.closeSync();
      }
    });
  }

  // Estático para o isolate não capturar o objeto.
  static Future<Uint8List> _extrair(String path, int posicao) {
    return Isolate.run(() {
      final comic = ComicZip.open(path);
      try {
        return comic.readPage(posicao);
      } finally {
        comic.close();
      }
    });
  }

  /// Imagens na ordem de leitura que o EPUB declara (manifesto e espinha).
  static List<String> _ordemDoEpub(String path) {
    final entrada = InputFileStream(path);
    try {
      final zip = ZipDecoder().decodeStream(entrada);
      String? texto(String nome) {
        final f = zip.findFile(nome);
        return f == null ? null : utf8.decode(f.content, allowMalformed: true);
      }

      // As aspas que fecham são as que abriram: "homem's.png" é um nome só.
      String? atributo(String marca, String nome) {
        final m = RegExp('$nome\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\')')
            .firstMatch(marca);
        return m?[1] ?? m?[2];
      }

      // Só os trechos %XX são decodificados: "página.png" e "100%.png" vêm
      // como estão.
      String junto(String base, String alvo) => p.posix.normalize(
        p.posix.join(
          p.posix.dirname(base),
          alvo.replaceAllMapped(RegExp(r'(%[0-9A-Fa-f]{2})+'), (m) {
            try {
              return Uri.decodeComponent(m[0]!);
            } on FormatException {
              return m[0]!;
            }
          }),
        ),
      );

      final opf = atributo(texto('META-INF/container.xml') ?? '', 'full-path');
      final pacote = opf == null ? null : texto(opf);
      if (opf == null || pacote == null) return const [];
      final itens = {
        for (final m in RegExp(r'<item\s[^>]*>').allMatches(pacote))
          atributo(m[0]!, 'id'): atributo(m[0]!, 'href'),
      };
      final imagens = <String>[];
      for (final m in RegExp(r'<itemref\s[^>]*>').allMatches(pacote)) {
        final href = itens[atributo(m[0]!, 'idref')];
        if (href == null) continue;
        final folha = junto(opf, href);
        for (final img in RegExp(
          r'<(?:img|image)\s[^>]*>',
        ).allMatches(texto(folha) ?? '')) {
          final src =
              atributo(img[0]!, 'src') ?? atributo(img[0]!, 'xlink:href');
          if (src == null) continue;
          final nome = junto(folha, src);
          if (!imagens.contains(nome)) imagens.add(nome);
        }
      }
      return imagens;
    } finally {
      entrada.closeSync();
    }
  }
}

/// Pasta de imagens. CBR, CB7 e CBT são extraídos para uma pasta temporária.
class _Pasta extends Fonte {
  _Pasta(this.arquivos, [this.temporaria]);

  final List<String> arquivos;
  final Directory? temporaria;

  static const _prefixo = 'nexusreader_';
  static final _imagem = RegExp(
    r'\.(jpe?g|png|webp|gif|bmp|avif)$',
    caseSensitive: false,
  );

  @override
  int get total => arquivos.length;

  @override
  Future<Uint8List> ler(int index) => File(arquivos[index]).readAsBytes();

  /// Onde estava o ComicInfo.xml mais perto da raiz, achado junto das imagens.
  String? _comicInfo;

  @override
  Future<bool> declaraManga() async {
    final caminho = _comicInfo;
    if (caminho == null) return false;
    return comicInfoPedeManga(_texto(await File(caminho).readAsBytes()));
  }

  @override
  Future<void> fechar() async {
    try {
      await temporaria?.delete(recursive: true);
    } on FileSystemException {
      // Fica para a limpeza da próxima vez.
    }
  }

  static Future<_Pasta> abrir(String path, [Directory? temporaria]) async {
    final achados = <String>[];
    String? info;
    await for (final item in Directory(
      path,
    ).list(recursive: true, followLinks: false)) {
      if (item is! File ||
          item.path.contains('__MACOSX') ||
          p.basename(item.path).startsWith('._')) {
        continue;
      }
      if (_imagem.hasMatch(item.path)) {
        achados.add(item.path);
      } else if (p.basename(item.path).toLowerCase() == 'comicinfo.xml' &&
          (info == null || item.path.length < info.length)) {
        info = item.path;
      }
    }
    achados.sort(compareNatural);
    if (achados.isEmpty) {
      throw ContainerException(path, 'nenhuma imagem dentro');
    }
    return _Pasta(achados, temporaria).._comicInfo = info;
  }

  /// Usa o bsdtar (libarchive): no Windows ele já vem, com o nome tar.exe; no
  /// Linux é o pacote libarchive-tools.
  static String get _programa => Platform.isWindows
      ? p.join(
          Platform.environment['SystemRoot'] ?? r'C:\Windows',
          'System32',
          'tar.exe',
        )
      : 'bsdtar';

  /// No Linux, garante nomes em UTF-8 mesmo com o sistema em locale "C".
  static Map<String, String>? get _ambiente =>
      Platform.isLinux ? const {'LC_ALL': 'C.UTF-8'} : null;

  /// Lista o arquivo e extrai só a primeira imagem na ordem de leitura.
  static Future<Uint8List?> primeira(String path) async {
    if (Platform.isAndroid) return _primeiraNoAndroid(path);
    Directory? destino;
    try {
      final lista = await Process.run(
        _programa,
        ['-tf', path],
        environment: _ambiente,
        stdoutEncoding: latin1,
        stderrEncoding: null,
      );
      if (lista.exitCode != 0) return null;
      final nomes = [
        for (final n in const LineSplitter().convert(lista.stdout as String))
          if (_imagem.hasMatch(n) &&
              !n.contains('__MACOSX') &&
              !p.posix.basename(n).startsWith('._'))
            n,
      ]..sort(compareNatural);
      if (nomes.isEmpty) return null;
      // O tar lê o nome como padrão. Letra fora do ASCII vira curinga, porque
      // a página de código do sistema pode não levá-la de volta intacta.
      final padrao = nomes.first
          .replaceAllMapped(RegExp(r'[\[\]*?\\]'), (m) => '\\${m[0]}')
          .replaceAll(RegExp(r'[^\x20-\x7e]+'), '*');
      destino = await Directory.systemTemp.createTemp(_prefixo);
      await Process.run(
        _programa,
        ['-xqf', path, '-C', destino.path, padrao],
        environment: _ambiente,
        stdoutEncoding: null,
        stderrEncoding: null,
      );
      final achada = await abrir(destino.path);
      return await achada.ler(0);
    } on ContainerException {
      return null;
    } on ProcessException {
      return null;
    } on FileSystemException {
      return null;
    } finally {
      try {
        await destino?.delete(recursive: true);
      } on FileSystemException {
        // Fica para a limpeza.
      }
    }
  }

  /// O mesmo atalho no Android, onde não há bsdtar: a libarchive vem no app.
  static Future<Uint8List?> _primeiraNoAndroid(String path) async {
    Directory? destino;
    try {
      final nomes = await listarCompactado(path);
      final paginas = [
        for (final (i, n) in nomes.indexed)
          if (_imagem.hasMatch(n) &&
              !n.contains('__MACOSX') &&
              !p.posix.basename(n).startsWith('._'))
            (i, n),
      ]..sort((a, b) => compareNatural(a.$2, b.$2));
      if (paginas.isEmpty) return null;
      destino = await Directory.systemTemp.createTemp(_prefixo);
      await extrairCompactado(path, destino.path, [paginas.first.$1]);
      return await (await abrir(destino.path)).ler(0);
    } on ContainerException {
      return null;
    } on PlatformException {
      return null;
    } on FileSystemException {
      return null;
    } finally {
      try {
        await destino?.delete(recursive: true);
      } on FileSystemException {
        // Fica para a limpeza.
      }
    }
  }

  // Varrer a pasta temporária do sistema uma vez por execução basta.
  static Future<void>? _limpeza;

  static Future<_Pasta> extrair(String path) async {
    final programa = _programa;
    await (_limpeza ??= _limparSobras());
    final destino = await Directory.systemTemp.createTemp(_prefixo);
    try {
      Future<int> extrairDe(String origem) async {
        if (Platform.isAndroid) {
          return await extrairCompactado(origem, destino.path) ? 0 : 1;
        }
        final r = await Process.run(
          programa,
          ['-xf', origem, '-C', destino.path],
          environment: _ambiente,
          stdoutEncoding: null,
          stderrEncoding: null,
        );
        return r.exitCode;
      }

      var saida = await extrairDe(path);
      // O tar do Windows não abre caminho com letra fora da página de código
      // do sistema (★, japonês). Uma cópia de nome simples resolve.
      if (saida != 0 &&
          !Platform.isAndroid &&
          path.codeUnits.any((c) => c > 127) &&
          await destino.list().isEmpty) {
        final copia = await File(path).copy(p.join(destino.path, 'origem.bin'));
        saida = await extrairDe(copia.path);
        await copia.delete();
      }
      // Arquivo com um pedaço estragado ainda pode ter páginas boas.
      final pasta = await abrir(destino.path, destino);
      if (saida != 0 && pasta.total == 0) {
        throw ContainerException(path, 'arquivo inválido ou com senha');
      }
      return pasta;
    } on ContainerException {
      await destino.delete(recursive: true);
      throw ContainerException(path, 'arquivo inválido, vazio ou com senha');
    } on PlatformException {
      await destino.delete(recursive: true);
      throw ContainerException(path, 'arquivo inválido, vazio ou com senha');
    } on ProcessException {
      await destino.delete(recursive: true);
      throw ContainerException(
        path,
        Platform.isLinux
            ? 'para abrir RAR, 7Z e TAR instale o pacote libarchive-tools '
                  '(programa bsdtar)'
            : 'este aparelho ainda não abre RAR e 7Z',
      );
    }
  }

  /// Apaga extrações de mais de um dia, deixadas quando o app foi fechado.
  static Future<void> _limparSobras() async {
    final limite = DateTime.now().subtract(const Duration(days: 1));
    try {
      await for (final item in Directory.systemTemp.list(followLinks: false)) {
        if (item is Directory &&
            p.basename(item.path).startsWith(_prefixo) &&
            (await item.stat()).modified.isBefore(limite)) {
          await item.delete(recursive: true);
        }
      }
    } on FileSystemException {
      // Limpeza é só cortesia.
    }
  }
}

/// PDF: cada página é desenhada e entregue como BMP, que não custa compactar.
class _Pdf extends Fonte {
  _Pdf(this.path, this.documento);

  final String path;
  final PdfDocument documento;

  static const _ladoMaior = 2400.0;

  @override
  int get total => documento.pages.length;

  // Sem isto, medir um PDF obrigaria a desenhar todas as páginas.
  @override
  bool? deitada(int index) =>
      documento.pages[index].width > documento.pages[index].height;

  static Future<_Pdf> abrir(String path) async {
    try {
      await pdfrxFlutterInitialize();
      final documento = await PdfDocument.openFile(path);
      return _Pdf(path, documento);
    } catch (e) {
      throw ContainerException(path, 'PDF inválido ou com senha');
    }
  }

  @override
  Future<Uint8List> ler(int index) {
    final pagina = documento.pages[index];
    return _desenhar(index, _ladoMaior / math.max(pagina.width, pagina.height));
  }

  @override
  Future<Uint8List> miniatura(int index, int largura) =>
      _desenhar(index, largura / documento.pages[index].width);

  Future<Uint8List> _desenhar(int index, double escala) async {
    final pagina = documento.pages[index];
    final imagem = await pagina.render(
      fullWidth: pagina.width * escala,
      fullHeight: pagina.height * escala,
      backgroundColor: 0xffffffff,
    );
    if (imagem == null) {
      throw ContainerException(path, 'página ${index + 1} danificada');
    }
    try {
      return bmp(imagem.width, imagem.height, imagem.pixels);
    } finally {
      imagem.dispose();
    }
  }

  @override
  Future<void> fechar() => documento.dispose();
}

String _texto(List<int> bytes) => utf8.decode(bytes, allowMalformed: true);

final _comentarioXml = RegExp(r'<!--.*?-->', dotAll: true);

/// Só "YesAndRightToLeft" diz o sentido: "Yes" não diz, e há catalogador que
/// grava "No" sem a pessoa pedir.
bool comicInfoPedeManga(String xml) => RegExp(
  r'<Manga>\s*YesAndRightToLeft\s*</Manga>',
  caseSensitive: false,
).hasMatch(xml.replaceAll(_comentarioXml, ''));

/// A "spine" do EPUB declara a ordem de passar as páginas.
bool opfPedeManga(String opf) => RegExp(
  r'''<(?:\w+:)?spine\b[^>]*\bpage-progression-direction\s*=\s*["']rtl["']''',
).hasMatch(opf.replaceAll(_comentarioXml, ''));

/// Embrulha pixels BGRA num cabeçalho BMP de cima para baixo.
Uint8List bmp(int largura, int altura, Uint8List bgra) {
  const cabecalho = 54;
  final saida = Uint8List(cabecalho + bgra.length);
  final d = ByteData.sublistView(saida);
  d.setUint16(0, 0x4d42, Endian.little);
  d.setUint32(2, saida.length, Endian.little);
  d.setUint32(10, cabecalho, Endian.little);
  d.setUint32(14, 40, Endian.little);
  d.setInt32(18, largura, Endian.little);
  d.setInt32(22, -altura, Endian.little);
  d.setUint16(26, 1, Endian.little);
  d.setUint16(28, 32, Endian.little);
  saida.setRange(cabecalho, saida.length, bgra);
  return saida;
}
