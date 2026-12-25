/// Atualização do app instalado, pelas releases do GitHub.
///
/// É a única conexão que o Frames faz sozinho: pergunta qual é a última versão,
/// sem enviar nada sobre o aparelho. No Windows baixa o instalador, confere o
/// SHA-256 publicado e instala quando a janela fecha. No Android e no Linux o
/// sistema não deixa instalar sozinho: o app abre o arquivo ou a página.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoio.dart';
import 'estilos/textos.dart';

/// A mesma do pubspec (um teste confere).
const versao = '1.0.0';

const _ultima =
    'https://api.github.com/repos/asafedev-br/frames/releases/latest';
const _origem = 'https://github.com/asafedev-br/frames/releases/download/';
const _pagina = 'https://github.com/asafedev-br/frames/releases/latest';
const _limite = 200 * 1024 * 1024;

/// Escolha da pessoa; ausente enquanto ninguém perguntou.
const _chave = 'atualizar_sozinho';

typedef Novidade = ({String versao, String url, String sha256});

/// Só a cópia do instalador do Windows se atualiza: tem o desinstalador ao lado.
bool get _instalado =>
    Platform.isWindows &&
    File('${File(Platform.resolvedExecutable).parent.path}\\unins000.exe')
        .existsSync();

bool maisNova(String remota, String local) {
  List<int> partes(String v) => [
    for (final p in v.replaceFirst('v', '').split('+').first.split('.'))
      int.tryParse(p) ?? 0,
  ];
  final a = partes(remota), b = partes(local);
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// O arquivo desta plataforma, se a release for mais nova que [instalada].
Novidade? acharNovidade(
  Map<String, dynamic> release,
  String instalada,
  String sufixo,
) {
  final nome = release['tag_name'];
  if (nome is! String || !maisNova(nome, instalada)) return null;
  for (final a in (release['assets'] as List? ?? const [])) {
    final url = '${a['browser_download_url']}';
    final resumo = '${a['digest']}';
    if (url.startsWith(_origem) &&
        url.endsWith(sufixo) &&
        resumo.startsWith('sha256:')) {
      return (
        versao: nome.replaceFirst('v', ''),
        url: url,
        sha256: resumo.substring(7),
      );
    }
  }
  return null;
}

Future<List<int>> _baixar(String url) async {
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final pedido = await cliente.getUrl(Uri.parse(url));
    pedido.headers.set(HttpHeaders.userAgentHeader, 'Frames');
    final resposta = await pedido.close();
    if (resposta.statusCode != 200) {
      throw HttpException('HTTP ${resposta.statusCode}');
    }
    final bytes = <int>[];
    await for (final parte in resposta.timeout(const Duration(seconds: 60))) {
      bytes.addAll(parte);
      if (bytes.length > _limite) throw const HttpException('grande demais');
    }
    return bytes;
  } finally {
    cliente.close(force: true);
  }
}

Future<Novidade?> _consultar() async {
  final release = jsonDecode(utf8.decode(await _baixar(_ultima)));
  return acharNovidade(
    release as Map<String, dynamic>,
    versao,
    Platform.isWindows
        ? '-instalar.exe'
        : Platform.isAndroid
        ? '.apk'
        : Platform.isIOS
        ? '.ipa'
        : '.tar.gz',
  );
}

File? _instalador;
String? _resumoEsperado;
AppLifecycleListener? _aoFechar;

Future<bool> _prepararWindows(Novidade n) async {
  final bytes = await _baixar(n.url);
  if ('${sha256.convert(bytes)}' != n.sha256) return false;
  final pasta = await Directory.systemTemp.createTemp('frames-atualizacao');
  _instalador = await File('${pasta.path}\\frames-instalar.exe')
      .writeAsBytes(bytes, flush: true);
  _resumoEsperado = n.sha256;
  _aoFechar ??= AppLifecycleListener(
    onExitRequested: () async {
      await _instalar(reabrir: false);
      return AppExitResponse.exit;
    },
  );
  return true;
}

Future<void> _instalar({required bool reabrir}) async {
  final arquivo = _instalador;
  if (arquivo == null) return;
  _instalador = null;
  // Confere de novo: o arquivo ficou no disco enquanto o app estava aberto.
  if ('${sha256.convert(await arquivo.readAsBytes())}' != _resumoEsperado) {
    return;
  }
  await Process.start(arquivo.path, [
    '/VERYSILENT',
    '/SUPPRESSMSGBOXES',
    '/NORESTART',
    '/CLOSEAPPLICATIONS',
    if (reabrir) '/REINICIAR=1',
  ], mode: ProcessStartMode.detached);
}

Future<bool?> _perguntar(
  BuildContext context,
  String titulo,
  String texto, {
  required String sim,
  String? nao,
}) => showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(titulo),
    content: Text(texto),
    actions: [
      if (nao != null)
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(nao),
        ),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: Text(sim),
      ),
    ],
  ),
);

Future<void> _oferecer(BuildContext context, Novidade n) async {
  final sim = await _perguntar(
    context,
    tr('Versão {0} disponível', [n.versao]),
    Platform.isWindows
        ? tr('O Frames fecha, atualiza e abre de novo.')
        : tr('O download abre no navegador; depois é só instalar.'),
    sim: tr('Atualizar'),
    nao: tr('Agora não'),
  );
  if (sim != true) return;
  if (_instalado) {
    if (_instalador == null && !await _prepararWindows(n)) return;
    await _instalar(reabrir: true);
    exit(0);
  }
  await abrirLink(Platform.isAndroid ? n.url : _pagina);
}

/// Na abertura: pergunta uma única vez se pode atualizar sozinho e, com o sim,
/// procura em silêncio. Sem rede ou sem release, nada aparece.
Future<void> atualizarNaAbertura(BuildContext context) async {
  if (!_instalado && !Platform.isAndroid) return;
  try {
    final guardado = await SharedPreferences.getInstance();
    var sozinho = guardado.getBool(_chave);
    if (sozinho == null) {
      if (!context.mounted) return;
      sozinho = await _perguntar(
        context,
        tr('Atualizações'),
        tr(
          'O Frames pode procurar versões novas sozinho? '
          'Só consulta o GitHub; nada seu é enviado.',
        ),
        sim: tr('Sim, atualizar'),
        nao: tr('Não'),
      );
      if (sozinho == null) return;
      await guardado.setBool(_chave, sozinho);
    }
    if (!sozinho) return;
    final n = await _consultar();
    if (n == null) return;
    if (Platform.isWindows) {
      await _prepararWindows(n);
    } else if (context.mounted) {
      await _oferecer(context, n);
    }
  } catch (e) {
    debugPrint('Não procurei atualização: $e');
  }
}

/// O botão das Configurações.
Future<void> procurarAtualizacao(BuildContext context) async {
  String aviso;
  try {
    final n = await _consultar();
    if (!context.mounted) return;
    if (n != null) return await _oferecer(context, n);
    aviso = tr('Você já está na versão mais nova ({0}).', [versao]);
  } catch (e) {
    debugPrint('Não procurei atualização: $e');
    aviso = tr('Não deu para consultar agora. Tente mais tarde.');
  }
  if (!context.mounted) return;
  await _perguntar(context, tr('Atualizações'), aviso, sim: 'OK');
}
