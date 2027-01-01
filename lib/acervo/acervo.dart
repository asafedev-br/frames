import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show HSLColor, Color;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../arquivos/android.dart' show reduzirNoAndroid;
import '../arquivos/container.dart' show compareNatural;
import '../arquivos/fonte.dart';
import 'biblioteca.dart';
import 'diario.dart';
import 'nome.dart';
import 'organizacao.dart';
import '../estilos/textos.dart';

export 'biblioteca.dart';

/// Um quadrinho no acervo: um arquivo, ou uma pasta só de imagens.
class Obra {
  Obra(this.path, this.nome, this.modificado);

  final String path;
  final Nome nome;
  final DateTime modificado;
}

class Progresso {
  Progresso(
    this.pagina,
    this.total,
    this.quando, {
    this.lida = false,
    bool? noFim,
  }) : noFim = noFim ?? pagina >= total - 1;

  final int pagina; // primeira página na tela, contando do zero
  final int total;
  final DateTime quando;
  final bool lida;

  /// A última página estava na tela. Com duas lado a lado, [pagina] para uma
  /// antes do fim.
  final bool noFim;

  Map<String, Object> toJson() => {
    'p': pagina,
    't': total,
    'q': quando.millisecondsSinceEpoch,
    'l': lida,
    'f': noFim,
  };

  static Progresso fromJson(Map<String, dynamic> j) => Progresso(
    j['p'] as int,
    j['t'] as int,
    DateTime.fromMillisecondsSinceEpoch(j['q'] as int),
    lida: j['l'] as bool? ?? false,
    noFim: j['f'] as bool?,
  );
}

/// Capa já reduzida e a cor que ela empresta ao destaque.
class CapaPronta {
  const CapaPronta(this.arquivo, this.cor);

  /// Nulo quando o arquivo não abre.
  final File? arquivo;
  final Color cor;
}

/// Bibliotecas, quadrinhos e onde a pessoa parou em cada um. Nada é escrito nas
/// pastas dos quadrinhos.
class Acervo extends ChangeNotifier {
  static const _chavePastas = 'pastas';
  static const _chaveBibliotecas = 'bibliotecas';
  static const _chaveBibliotecasRuins = 'bibliotecas_ruim';
  static const _chaveAtual = 'biblioteca_atual';
  static const _chaveProgresso = 'progresso';
  static const _chaveDiario = 'diario';
  static const _chaveFavoritas = 'favoritas';
  static const _chaveOrganizacao = 'organizacao';
  static const _larguraDaCapa = 480;
  // Para capas vistas grandes: nitidez de tela densa.
  static const _larguraDaCapaGrande = 1200;
  static const corSemCapa = Color(0xFF34343A);

  static final _imagem = RegExp(
    r'\.(jpe?g|png|webp|gif|bmp|avif)$',
    caseSensitive: false,
  );

  /// Na ordem da tela.
  final bibliotecas = <Biblioteca>[];
  String? _atual;

  /// A biblioteca escolhida; nula é "Tudo".
  Biblioteca? get atual => _achar(_atual);

  /// Todas as pastas de todas as bibliotecas, sem repetir.
  List<String> get pastas =>
      {for (final b in bibliotecas) ...b.pastas}.toList();

  /// Pastas que a última varredura não encontrou.
  final sumidas = <String>[];

  /// Tudo o que está em alguma biblioteca, cada arquivo uma vez.
  List<Obra> get obras => obrasDe(null);
  List<Obra> _achadas = []; // o que a varredura achou

  // Refeitos só quando o acervo ou as bibliotecas mudam.
  final _obrasDe = <String?, List<Obra>>{};
  final _seriesDe = <String?, Map<String, List<Obra>>>{};
  final _progresso = <String, Progresso>{};

  /// O que foi lido em cada dia.
  final diario = Diario();
  final _favoritas = <String>{};
  final _organizacao = Organizacao();
  bool varrendo = false;
  int achados = 0;

  SharedPreferences? _guardado;
  AppLifecycleListener? _vigia;
  Timer? _adiada;
  Completer<void>? _aGravar;
  final _pendenteHa = Stopwatch();
  int _varredura = 0;
  Future<void>? _leitura;
  Future<void>? _carga;

  Future<void> carregar() => _carga ??= _carregar();

  /// Só o que está guardado (pastas e progresso), sem esperar a varredura.
  Future<void> lerGuardado() {
    unawaited(carregar());
    return _leitura!;
  }

  Future<void> _carregar() async {
    await (_leitura = _ler());
    await varrer();
  }

  Future<void> _ler() async {
    final guardado = _guardado = await SharedPreferences.getInstance();
    await _lerBibliotecas(guardado);
    try {
      final j = jsonDecode(guardado.getString(_chaveProgresso) ?? '{}');
      for (final e in (j as Map<String, dynamic>).entries) {
        // Uma entrada estragada não pode levar as outras junto.
        try {
          _progresso[e.key] = Progresso.fromJson(
            e.value as Map<String, dynamic>,
          );
        } catch (erro) {
          debugPrint('Progresso ilegível de ${e.key}: $erro');
        }
      }
    } catch (e) {
      debugPrint('Progresso guardado ilegível: $e');
    }
    try {
      diario.ler(jsonDecode(guardado.getString(_chaveDiario) ?? 'null'));
    } catch (e) {
      debugPrint('Diário guardado ilegível: $e');
    }
    _favoritas.addAll(guardado.getStringList(_chaveFavoritas) ?? const []);
    try {
      _organizacao.ler(
        jsonDecode(guardado.getString(_chaveOrganizacao) ?? 'null'),
      );
    } catch (e) {
      debugPrint('Organização guardada ilegível: $e');
    }
    _vigiarSaida();
    await _lerLista();
    notifyListeners();
  }

  // A última lista de obras, para a biblioteca abrir antes da varredura. Fica
  // no cache, fora das preferências, que são regravadas a cada página lida.

  String _listaGravada = '';
  Future<void> _gravandoLista = Future.value(); // uma gravação de cada vez

  Future<File> _arquivoDaLista() async {
    final base = await getApplicationCacheDirectory();
    return File(p.join(base.path, 'acervo.json'));
  }

  Future<void> _lerLista() async {
    if (pastas.isEmpty) return;
    try {
      final arquivo = await _arquivoDaLista();
      // Leitura direta: são poucos milissegundos e nada fica pela metade.
      if (!arquivo.existsSync()) return;
      final texto = arquivo.readAsStringSync();
      final raizes = pastas.map(_raiz).toList();
      final lidas = <Obra>[
        for (final o in jsonDecode(texto) as List)
          if (raizes.any(_raiz(o[0] as String).startsWith))
            Obra(
              o[0] as String,
              Nome(
                o[1] as String,
                o[2] as num?,
                o.length > 4 ? o[4] as String? : null,
              ),
              DateTime.fromMillisecondsSinceEpoch(o[3] as int),
            ),
      ];
      // Uma varredura que já começou tem a palavra final.
      if (_varredura != 0) return;
      _listaGravada = texto;
      _achadas = lidas;
      _esquecer();
    } catch (e) {
      debugPrint('Sem lista guardada: $e');
    }
  }

  Future<void> _guardarLista() =>
      _gravandoLista = _gravandoLista.then((_) => _gravarLista());

  Future<void> _gravarLista() async {
    final texto = jsonEncode([
      for (final o in _achadas)
        [
          o.path,
          o.nome.serie,
          o.nome.numero,
          o.modificado.millisecondsSinceEpoch,
          o.nome.proprio,
        ],
    ]);
    if (texto == _listaGravada) return;
    _listaGravada = texto;
    try {
      final arquivo = await _arquivoDaLista();
      // Grava ao lado e renomeia, como as capas.
      final parcial = File('${arquivo.path}.parcial');
      await parcial.writeAsString(texto, flush: true);
      await parcial.rename(arquivo.path);
    } catch (e) {
      debugPrint('Não guardei a lista: $e');
    }
  }

  // Bibliotecas.

  /// Na primeira vez, o que havia em `pastas` vira uma biblioteca só. A chave
  /// antiga continua lá, para dar para voltar à versão anterior.
  Future<void> _lerBibliotecas(SharedPreferences guardado) async {
    final texto = guardado.getString(_chaveBibliotecas);
    var ruim = false;
    if (texto != null) {
      try {
        final j = jsonDecode(texto) as Map<String, dynamic>;
        for (final item in j['lista'] as List) {
          try {
            bibliotecas.add(Biblioteca.fromJson(item as Map<String, dynamic>));
          } catch (e) {
            ruim = true;
            debugPrint('Biblioteca ilegível: $e');
          }
        }
      } catch (e) {
        ruim = true;
        debugPrint('Bibliotecas guardadas ilegíveis: $e');
      }
      final escolhida = guardado.getString(_chaveAtual);
      if (_achar(escolhida) != null) _atual = escolhida;
      if (!ruim) return;
      // Nada é sobrescrito sem antes guardar o que estava lá.
      await guardado.setString(_chaveBibliotecasRuins, texto);
    }
    final antigas = guardado.getStringList(_chavePastas) ?? const <String>[];
    if (bibliotecas.isEmpty && antigas.isNotEmpty) {
      bibliotecas.add(
        Biblioteca(_novoId(), tr('Minha biblioteca'), Direcao.ocidental, [
          ...antigas,
        ]),
      );
    }
    await _gravarBibliotecas();
  }

  Future<void> _gravarBibliotecas() async {
    final guardado = _guardado!;
    await guardado.setString(
      _chaveBibliotecas,
      jsonEncode({'v': 1, 'lista': bibliotecas}),
    );
    await guardado.setStringList(_chavePastas, pastas);
  }

  Biblioteca? _achar(String? id) {
    for (final b in bibliotecas) {
      if (b.id == id) return b;
    }
    return null;
  }

  int _criadas = 0;

  String _novoId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-'
      '${_criadas++}';

  /// Nomes repetidos ganham número, para a lista não ficar ambígua.
  String _nomeLivre(String nome, [String? menos]) {
    var livre = nome.trim();
    if (livre.isEmpty) livre = tr('Biblioteca');
    final usados = {
      for (final b in bibliotecas)
        if (b.id != menos) b.nome.toLowerCase(),
    };
    final base = livre;
    for (var n = 2; usados.contains(livre.toLowerCase()); n++) {
      livre = '$base $n';
    }
    return livre;
  }

  /// Caminho pronto para comparar por começo de texto. No Windows, maiúscula e
  /// tipo de barra não contam.
  static String _raiz(String caminho) => _raizes[caminho] ??= _normal(caminho);

  // Normalizar milhares de caminhos a cada redesenho pesava no telefone.
  static final _raizes = <String, String>{};

  static String _normal(String caminho) {
    var c = p.normalize(caminho);
    if (Platform.isWindows) c = c.toLowerCase();
    return c.endsWith(p.separator) ? c : '$c${p.separator}';
  }

  static List<String> _semRepetir(Iterable<String> pastas) {
    final vistas = <String>{};
    return [
      for (final pasta in pastas)
        if (vistas.add(_raiz(pasta))) pasta,
    ];
  }

  /// Ganha a pasta mais funda; no empate, [preferida] e depois a ordem da lista.
  Biblioteca? _dona(String path, [String? preferida]) {
    final alvo = _raiz(path);
    Biblioteca? dona;
    var fundo = 0;
    for (final b in bibliotecas) {
      for (final pasta in b.pastas) {
        final raiz = _raiz(pasta);
        if (!alvo.startsWith(raiz)) continue;
        if (raiz.length > fundo ||
            (raiz.length == fundo && b.id == preferida)) {
          dona = b;
          fundo = raiz.length;
        }
      }
    }
    return dona;
  }

  /// A biblioteca em cuja pasta o arquivo está; nula se não está em nenhuma.
  Biblioteca? bibliotecaDe(String path) => _dona(path, _atual);

  /// O tipo (sentido de leitura) do arquivo. Fora das bibliotecas, HQ. Antes de
  /// usar num app recém-aberto, espere [lerGuardado].
  Direcao direcaoDe(String path) =>
      bibliotecaDe(path)?.direcao ?? Direcao.ocidental;

  Future<void> escolher(String? id) async {
    await lerGuardado();
    _atual = _achar(id)?.id;
    notifyListeners();
    await _guardado!.setString(_chaveAtual, _atual ?? '');
  }

  Future<Biblioteca> criar(
    String nome,
    Direcao direcao, [
    List<String> pastas = const [],
  ]) async {
    await lerGuardado();
    final nova = Biblioteca(
      _novoId(),
      _nomeLivre(nome),
      direcao,
      _semRepetir(pastas),
    );
    bibliotecas.add(nova);
    await _mudou(varrerDeNovo: nova.pastas.isNotEmpty);
    return nova;
  }

  /// Muda só o que for passado.
  Future<void> editar(
    String id, {
    String? nome,
    Direcao? direcao,
    List<String>? pastas,
  }) async {
    await lerGuardado();
    final b = _achar(id);
    if (b == null) return;
    if (nome != null && nome.trim().isNotEmpty) b.nome = _nomeLivre(nome, id);
    if (direcao != null) b.direcao = direcao;
    var outras = false;
    if (pastas != null) {
      final novas = _semRepetir(pastas);
      outras = !listEquals(novas, b.pastas);
      b.pastas = novas;
    }
    await _mudou(varrerDeNovo: outras);
  }

  Future<void> renomear(String id, String nome) => editar(id, nome: nome);

  /// Sobe (negativo) ou desce a biblioteca na lista.
  Future<void> reordenar(String id, int passos) async {
    await lerGuardado();
    final de = bibliotecas.indexWhere((b) => b.id == id);
    if (de < 0) return;
    final para = (de + passos).clamp(0, bibliotecas.length - 1);
    bibliotecas.insert(para, bibliotecas.removeAt(de));
    await _mudou();
  }

  /// Só tira do app: nenhum arquivo é apagado, e o progresso fica guardado.
  Future<void> remover(String id) async {
    await lerGuardado();
    bibliotecas.removeWhere((b) => b.id == id);
    if (_atual == id) {
      _atual = null;
      await _guardado!.setString(_chaveAtual, '');
    }
    await _mudou(varrerDeNovo: true);
  }

  /// Sem [biblioteca], vai para a escolhida ou a primeira. Sem nenhuma, cria
  /// uma de HQ com o nome da pasta.
  Future<void> adicionarPasta(String pasta, {String? biblioteca}) async {
    await lerGuardado();
    var b = _achar(biblioteca) ?? atual ?? bibliotecas.firstOrNull;
    if (b == null) {
      final nome = p.basename(pasta);
      b = Biblioteca(
        _novoId(),
        _nomeLivre(nome.isEmpty ? tr('Minha biblioteca') : nome),
        Direcao.ocidental,
      );
      bibliotecas.add(b);
    }
    final nova = _raiz(pasta);
    if (b.pastas.any((velha) => _raiz(velha) == nova)) return;
    b.pastas = [...b.pastas, pasta];
    await _mudou(varrerDeNovo: true);
  }

  /// Só tira do app; os arquivos ficam onde estão. Sem [biblioteca], sai de
  /// todas.
  Future<void> removerPasta(String pasta, {String? biblioteca}) async {
    await lerGuardado();
    for (final b in bibliotecas) {
      if (biblioteca != null && b.id != biblioteca) continue;
      b.pastas = [...b.pastas]..remove(pasta);
    }
    await _mudou(varrerDeNovo: true);
  }

  Future<void> _mudou({bool varrerDeNovo = false}) async {
    _esquecer();
    notifyListeners();
    await _gravarBibliotecas();
    if (varrerDeNovo) await varrer();
  }

  void _esquecer() {
    _obrasDe.clear();
    _seriesDe.clear();
  }

  /// Pastas sumidas de uma biblioteca; nula é todas.
  List<String> sumidasDe(String? id) {
    final b = _achar(id);
    if (b == null) return sumidas;
    final dela = b.pastas.map(_raiz).toSet();
    return [
      for (final pasta in sumidas)
        if (dela.contains(_raiz(pasta))) pasta,
    ];
  }

  Future<void> varrer() async {
    final vez = ++_varredura;
    varrendo = true;
    achados = 0;
    // Capa que falhou ganha outra chance: o arquivo ou o disco pode ter voltado.
    _semCapa
      ..forEach(_capas.remove)
      ..clear();
    _quadros.clear();
    notifyListeners();
    final novas = <String, Obra>{};
    final fora = <String>[];
    // Por tempo, não por contagem: milhares de arquivos davam centenas de
    // redesenhos da biblioteca.
    final desdeOAviso = Stopwatch()..start();
    // Pasta repetida em duas bibliotecas é lida uma vez.
    for (final pasta in _semRepetir(pastas)) {
      if (!await Directory(pasta).exists()) {
        fora.add(pasta);
        continue;
      }
      await for (final obra in _procurar(Directory(pasta))) {
        if (vez != _varredura) return;
        novas[obra.path] = obra;
        achados = novas.length;
        if (desdeOAviso.elapsedMilliseconds >= 200) {
          desdeOAviso.reset();
          notifyListeners();
        }
      }
    }
    if (vez != _varredura) return;
    _achadas = novas.values.toList()
      ..sort((a, b) => compareNatural(a.nome.titulo, b.nome.titulo));
    sumidas
      ..clear()
      ..addAll(fora);
    _esquecer();
    varrendo = false;
    notifyListeners();
    unawaited(_guardarLista());
  }

  Stream<Obra> _procurar(Directory pasta, {bool raiz = true}) async* {
    final arquivos = <File>[];
    final subpastas = <Directory>[];
    var imagens = 0;
    try {
      await for (final item in pasta.list(followLinks: false)) {
        final nome = p.basename(item.path);
        if (nome.startsWith('.') || nome == '__MACOSX') continue;
        if (item is Directory) {
          subpastas.add(item);
        } else if (item is File) {
          final ext = p.extension(nome).toLowerCase();
          if (ext.length > 1 && Fonte.extensoes.contains(ext.substring(1))) {
            arquivos.add(item);
          } else if (_imagem.hasMatch(nome)) {
            imagens++;
          }
        }
      }
    } on FileSystemException {
      return; // Pasta sem permissão não derruba a varredura.
    }
    final acima = Nome.daPasta(
      p.basename(pasta.path),
      p.basename(pasta.parent.path),
    );
    // Pasta só de imagens é um quadrinho; capa solta ao lado de arquivos, não.
    if (arquivos.isEmpty && subpastas.isEmpty && imagens > 1) {
      yield Obra(
        pasta.path,
        Nome.de(
          p.basename(pasta.path),
          pasta: Nome.daPasta(
            p.basename(pasta.parent.path),
            p.basename(pasta.parent.parent.path),
          ),
        ),
        (await pasta.stat()).modified,
      );
    }
    final ordenada = Nome.pastaOrdenada(
      arquivos.map((a) => p.basenameWithoutExtension(a.path)),
    );
    // Os dados dos arquivos da pasta são pedidos todos de uma vez.
    final dados = await Future.wait([for (final a in arquivos) a.stat()]);
    final nomes = Nome.juntar(
      [
        for (final a in arquivos)
          Nome.de(
            p.basenameWithoutExtension(a.path),
            pasta: acima,
            ordenada: ordenada,
          ),
      ],
      acima,
      raiz: raiz,
      temSubpastas: subpastas.isNotEmpty,
    );
    for (final (i, a) in arquivos.indexed) {
      yield Obra(a.path, nomes[i], dados[i].modified);
    }
    for (final s in subpastas) {
      yield* _procurar(s, raiz: false);
    }
  }

  // Leitura.

  Progresso? progresso(String path) => _progresso[path];

  Future<void> marcar(String path, int pagina, int total, {int visiveis = 1}) {
    final antes = _progresso[path];
    final noFim = pagina + visiveis >= total;
    final lida = noFim || (antes?.lida ?? false);
    diario.anotar(
      path,
      de: antes?.pagina,
      para: pagina,
      terminou: noFim && !(antes?.lida ?? false),
    );
    _progresso[path] = Progresso(
      pagina,
      total,
      DateTime.now(),
      lida: lida,
      noFim: noFim,
    );
    notifyListeners();
    return _salvar();
  }

  /// No Windows, gravar as preferências reescreve o arquivo inteiro na linha da
  /// tela. Por isso só grava quando a pessoa para de virar, ou a cada dez
  /// segundos de leitura corrida.
  Future<void> _salvar() {
    final espera = _aGravar ??= Completer<void>();
    if (!_pendenteHa.isRunning) _pendenteHa.start();
    _adiada?.cancel();
    if (_pendenteHa.elapsed >= const Duration(seconds: 10)) {
      unawaited(salvarAgora());
    } else {
      _adiada = Timer(const Duration(milliseconds: 800), salvarAgora);
    }
    return espera.future;
  }

  /// Grava o que estiver pendente, sem esperar.
  Future<void> salvarAgora() async {
    final espera = _aGravar;
    if (espera == null) return;
    _aGravar = null;
    _adiada?.cancel();
    _pendenteHa
      ..stop()
      ..reset();
    try {
      final guardado = _guardado ??= await SharedPreferences.getInstance();
      await guardado.setString(_chaveProgresso, jsonEncode(_progresso));
      await guardado.setString(_chaveDiario, jsonEncode(diario));
      espera.complete();
    } catch (e, pilha) {
      debugPrint('Não guardei o progresso: $e');
      espera.completeError(e, pilha);
    }
  }

  /// Fechar a janela ou sair do app não pode perder a última página.
  void _vigiarSaida() {
    try {
      _vigia ??= AppLifecycleListener(
        onInactive: salvarAgora,
        onExitRequested: () async {
          await salvarAgora();
          return ui.AppExitResponse.exit;
        },
      );
    } catch (_) {
      // Sem interface (testes de unidade) não há saída para vigiar.
    }
  }

  @override
  void dispose() {
    unawaited(salvarAgora());
    _vigia?.dispose();
    super.dispose();
  }

  /// Marca à mão, sem abrir. Devolve o que havia antes, para desfazer. Quem é
  /// marcada como não lida perde também a página em que parou.
  Map<String, Progresso?> marcarLidas(Iterable<Obra> obras, bool lida) {
    final antes = <String, Progresso?>{};
    for (final o in obras) {
      final velho = antes[o.path] = _progresso[o.path];
      if (lida) {
        // Data zero quando nunca foi aberta: marcar não conta como leitura.
        _progresso[o.path] = Progresso(
          0,
          velho?.total ?? 0,
          velho?.quando ?? DateTime.fromMillisecondsSinceEpoch(0),
          lida: true,
        );
      } else {
        _progresso.remove(o.path);
      }
    }
    notifyListeners();
    unawaited(_salvar());
    return antes;
  }

  bool favorita(Obra o) => _favoritas.contains(o.path);

  Future<void> favoritar(Iterable<Obra> obras, bool sim) async {
    for (final o in obras) {
      sim ? _favoritas.add(o.path) : _favoritas.remove(o.path);
    }
    notifyListeners();
    final guardado = _guardado ??= await SharedPreferences.getInstance();
    await guardado.setStringList(_chaveFavoritas, _favoritas.toList());
  }

  /// Desfaz [marcarLidas].
  void restaurarProgresso(Map<String, Progresso?> antes) {
    for (final e in antes.entries) {
      final valor = e.value;
      if (valor == null) {
        _progresso.remove(e.key);
      } else {
        _progresso[e.key] = valor;
      }
    }
    notifyListeners();
    unawaited(_salvar());
  }

  // Marcadores: páginas marcadas em cada quadrinho.

  static const _chaveMarcadores = 'marcadores';

  Future<Map<String, dynamic>> _lerMarcadores() async {
    final guardado = _guardado ??= await SharedPreferences.getInstance();
    try {
      final j = jsonDecode(guardado.getString(_chaveMarcadores) ?? '{}');
      return j as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Marcadores guardados ilegíveis: $e');
      return {};
    }
  }

  Future<Set<int>> marcadores(String path) async {
    final paginas = (await _lerMarcadores())[path];
    return paginas is List ? paginas.whereType<int>().toSet() : <int>{};
  }

  Future<void> guardarMarcadores(String path, Set<int> paginas) async {
    final todos = await _lerMarcadores();
    if (paginas.isEmpty) {
      todos.remove(path);
    } else {
      todos[path] = paginas.toList()..sort();
    }
    await _guardado!.setString(_chaveMarcadores, jsonEncode(todos));
  }

  bool emAndamento(Obra o) {
    final m = _progresso[o.path];
    return m != null && m.pagina > 0 && !m.noFim;
  }

  /// Os quadrinhos de uma biblioteca; nula é tudo.
  List<Obra> obrasDe(String? id) => _obrasDe[id] ??= () {
    final b = _achar(id);
    final raizes = [for (final pasta in b?.pastas ?? pastas) _raiz(pasta)];
    final arrumadas =
        _organizacao.series.isNotEmpty || _organizacao.edicoes.isNotEmpty;
    final saida = [
      for (final o in _achadas)
        if (raizes.any(_raiz(o.path).startsWith) &&
            !_organizacao.escondidas.contains(o.path))
          arrumadas ? _organizacao.arrumar(o) : o,
    ];
    if (arrumadas) {
      saida.sort((a, b) => compareNatural(a.nome.titulo, b.nome.titulo));
    }
    return saida;
  }();

  // Organização. Nada daqui chega aos arquivos.

  List<Colecao> get colecoes => _organizacao.colecoes;

  /// As cópias que a pessoa tirou da vista e continuam nas pastas.
  List<Obra> get escondidas => [
    for (final o in _achadas)
      if (_organizacao.escondidas.contains(o.path)) o,
  ];

  bool serieRenomeada(String serie) => _organizacao.renomeada(serie);

  bool corrigida(Obra o) => _organizacao.edicoes.containsKey(o.path);

  Future<void> renomearSeries(Iterable<String> de, String para) =>
      _organizar(() => _organizacao.renomear(de, para));

  Future<void> desfazerNome(String serie) =>
      _organizar(() => _organizacao.desfazerNome(serie));

  Future<void> corrigir(Obra o, String serie, num? numero) => _organizar(
    () => _organizacao.edicoes[o.path] = (serie: serie, numero: numero),
  );

  Future<void> descorrigir(Obra o) =>
      _organizar(() => _organizacao.edicoes.remove(o.path));

  Future<void> esconder(Iterable<Obra> obras, bool sim) => _organizar(() {
    for (final o in obras) {
      sim
          ? _organizacao.escondidas.add(o.path)
          : _organizacao.escondidas.remove(o.path);
    }
  });

  Future<Colecao> criarColecao(String nome) async {
    final nova = Colecao(_novoId(), nome.trim());
    await _organizar(() => colecoes.add(nova));
    return nova;
  }

  Future<void> renomearColecao(String id, String nome) =>
      _naColecao(id, (c) => c.nome = nome.trim());

  Future<void> apagarColecao(String id) =>
      _organizar(() => colecoes.removeWhere((c) => c.id == id));

  /// Desfaz [apagarColecao].
  Future<void> devolverColecao(Colecao c) => _organizar(() {
    if (!colecoes.any((outra) => outra.id == c.id)) colecoes.add(c);
  });

  /// Quantas entraram: o que já estava fica onde está.
  Future<int> porNaColecao(String id, Iterable<Obra> obras) async {
    var novas = 0;
    await _naColecao(id, (c) {
      for (final o in obras) {
        if (c.caminhos.contains(o.path)) continue;
        c.caminhos.add(o.path);
        novas++;
      }
    });
    return novas;
  }

  Future<void> tirarDaColecao(String id, Obra o) =>
      _naColecao(id, (c) => c.caminhos.remove(o.path));

  /// As posições são as da tela, que não mostra o que sumiu da pasta.
  Future<void> moverNaColecao(String id, int de, int para) =>
      _naColecao(id, (c) {
        final visiveis = daColecao(c);
        if (de == para || de >= visiveis.length || para >= visiveis.length) {
          return;
        }
        final quem = visiveis[de].path, alvo = visiveis[para].path;
        c.caminhos.remove(quem);
        final lugar = c.caminhos.indexOf(alvo);
        c.caminhos.insert(de < para ? lugar + 1 : lugar, quem);
      });

  /// Na ordem da pessoa, só o que existe agora: uma pasta fora do ar não
  /// apaga a edição da coleção.
  List<Obra> daColecao(Colecao c) {
    final aqui = {for (final o in obras) o.path: o};
    return [for (final caminho in c.caminhos) ?aqui[caminho]];
  }

  /// Onde a coleção continua: a aberta no meio, senão a primeira não lida.
  Obra? seguirNaColecao(Colecao c) {
    final lista = daColecao(c);
    return lista.where(emAndamento).firstOrNull ??
        lista.where((o) => !(_progresso[o.path]?.lida ?? false)).firstOrNull ??
        lista.firstOrNull;
  }

  Future<void> _naColecao(String id, void Function(Colecao) mudanca) =>
      _organizar(() => colecoes.where((c) => c.id == id).forEach(mudanca));

  Future<void> _organizar(void Function() mudanca) async {
    await lerGuardado();
    mudanca();
    _esquecer();
    notifyListeners();
    await _guardado!.setString(_chaveOrganizacao, jsonEncode(_organizacao));
  }

  /// Os começados, do mais recente ao mais antigo.
  List<Obra> get lendo => lendoDe(null);

  List<Obra> lendoDe(String? id) => obrasDe(id).where(emAndamento).toList()
    ..sort(
      (a, b) =>
          _progresso[b.path]!.quando.compareTo(_progresso[a.path]!.quando),
    );

  /// Série em ordem alfabética, edições em ordem de número.
  Map<String, List<Obra>> get series => seriesDe(null);

  /// Em "Tudo" (nula), séries de mesmo nome em bibliotecas diferentes não se
  /// misturam: a segunda em diante leva o nome da biblioteca.
  Map<String, List<Obra>> seriesDe(String? id) =>
      _seriesDe[id] ??= _agrupar(_achar(id)?.id);

  Map<String, List<Obra>> _agrupar(String? id) {
    final grupos = <(String, String), List<Obra>>{};
    for (final o in obrasDe(id)) {
      final dona = id ?? _dona(o.path)?.id ?? '';
      (grupos[(o.nome.serie.toLowerCase(), dona)] ??= []).add(o);
    }
    final vezes = <String, int>{};
    for (final (serie, _) in grupos.keys) {
      vezes[serie] = (vezes[serie] ?? 0) + 1;
    }
    final nomeados = <String, List<Obra>>{};
    for (final e in grupos.entries) {
      final (serie, dona) = e.key;
      var nome = e.value.first.nome.serie;
      if (vezes[serie]! > 1) nome = '$nome (${_achar(dona)?.nome})';
      while (nomeados.containsKey(nome)) {
        nome = '$nome ';
      }
      nomeados[nome] = e.value;
    }
    final ordem = nomeados.keys.toList()..sort(compareNatural);
    return {for (final k in ordem) k: nomeados[k]!};
  }

  // Capas.

  final _capas = <String, Future<CapaPronta>>{};
  final _semCapa = <String>{};
  final _fila = <Future<void> Function()>[];
  int _trabalhando = 0;

  final _capasProntas = <String, CapaPronta>{};

  String _chaveDaCapa(Obra obra, bool grande) =>
      // Arquivo trocado no mesmo lugar tem outra data e, com ela, outra capa.
      '${obra.path}|${obra.modificado.millisecondsSinceEpoch}|$grande';

  /// A capa já feita nesta execução, para desenhar sem esperar um quadro.
  CapaPronta? capaJa(Obra obra, {bool grande = false}) =>
      _capasProntas[_chaveDaCapa(obra, grande)];

  /// Com [descartavel], o pedido cai da fila se ninguém mais estiver
  /// mostrando a obra (veja [querer]): rolar milhares de capas não deixa uma
  /// fila de gerações para trás.
  Future<CapaPronta> capa(
    Obra obra, {
    bool grande = false,
    bool descartavel = false,
  }) {
    final chave = _chaveDaCapa(obra, grande);
    if (!descartavel) _presas.add(chave);
    return _capas[chave] ??= _naFila(
      () async {
        final pronta = await _fazerCapa(
          obra,
          grande ? _larguraDaCapaGrande : _larguraDaCapa,
        );
        if (pronta.arquivo == null) _semCapa.add(chave);
        return _capasProntas[chave] = pronta;
      },
      desistir: () {
        if (_presas.contains(chave) || _querem.containsKey(obra.path)) {
          return false;
        }
        _capas.remove(chave);
        return true;
      },
    );
  }

  final _presas = <String>{};
  final _querem = <String, int>{};

  /// A capa está na tela; a função devolvida avisa que saiu.
  void Function() querer(Obra obra) {
    final path = obra.path;
    _querem.update(path, (n) => n + 1, ifAbsent: () => 1);
    return () {
      final n = (_querem[path] ?? 1) - 1;
      if (n > 0) {
        _querem[path] = n;
      } else {
        _querem.remove(path);
      }
    };
  }

  /// A página onde a pessoa parou, para o quadro ao lado do destaque.
  Future<File?> pagina(Obra obra, int indice) {
    // A biblioteca pede de novo a cada redesenho.
    final chave =
        '${obra.path}|${obra.modificado.millisecondsSinceEpoch}|$indice';
    return _quadros[chave] ??= _naFila(() => _reduzir(obra, indice, 900));
  }

  final _quadros = <String, Future<File?>>{};

  static final _maximoDeUmaVez = Platform.isAndroid
      ? 3
      : (Platform.numberOfProcessors ~/ 4).clamp(2, 4);

  /// Poucas de cada vez: abrir dezenas de arquivos juntos trava a tela. A
  /// última pedida sai primeiro, porque é a que está à vista.
  Future<T> _naFila<T>(
    Future<T> Function() tarefa, {
    bool Function()? desistir,
  }) {
    final feito = Completer<T>();
    _fila.add(() async {
      // Quem desistiu não tem mais ninguém esperando: o futuro fica em aberto.
      if (desistir?.call() ?? false) return;
      try {
        feito.complete(await tarefa());
      } catch (e, pilha) {
        feito.completeError(e, pilha);
      }
    });
    if (_trabalhando < _maximoDeUmaVez) unawaited(_trabalhar());
    return feito.future;
  }

  Future<void> _trabalhar() async {
    _trabalhando++;
    while (_fila.isNotEmpty) {
      await _fila.removeLast()();
    }
    _trabalhando--;
  }

  Future<CapaPronta> _fazerCapa(Obra obra, int largura) async {
    try {
      final arquivo = await _reduzir(obra, 0, largura);
      if (arquivo == null) return const CapaPronta(null, corSemCapa);
      // A cor fica guardada ao lado: não decodifica a capa a cada abertura.
      final guardada = File('${arquivo.path}.cor');
      if (await guardada.exists()) {
        final valor = int.tryParse(await guardada.readAsString());
        if (valor != null) return CapaPronta(arquivo, Color(valor));
      }
      final cor = await corDaCapa(await arquivo.readAsBytes());
      await guardada.writeAsString('${cor.toARGB32()}');
      return CapaPronta(arquivo, cor);
    } catch (e) {
      debugPrint('Sem capa para ${obra.path}: $e');
      return const CapaPronta(null, corSemCapa);
    }
  }

  Future<File?> _reduzir(Obra obra, int indice, int largura) async {
    try {
      final pasta = await (_pastaDeCapas ??= getApplicationCacheDirectory()
          .then((b) => Directory(p.join(b.path, 'capas')).create()));
      final chave = _resumo(
        '${obra.path}|${obra.modificado.millisecondsSinceEpoch}|$indice|$largura',
      );
      final destino = File(p.join(pasta.path, '$chave.png'));
      if (await destino.exists() && await destino.length() > 0) return destino;
      // O EPUB tem ordem própria, que só o lado Dart conhece.
      if (Platform.isAndroid && !obra.path.toLowerCase().endsWith('.epub')) {
        final nativa = File(p.join(pasta.path, '$chave.jpg'));
        if (await nativa.exists() && await nativa.length() > 0) return nativa;
        if (await reduzirNoAndroid(obra.path, nativa.path, indice, largura)) {
          return nativa;
        }
      }
      // A primeira página de um RAR ou 7Z sai sem extrair o arquivo todo.
      var bytes = indice == 0 ? await Fonte.primeiraPagina(obra.path) : null;
      if (bytes == null) {
        final fonte = await Fonte.abrir(obra.path);
        try {
          if (indice >= fonte.total) return null;
          bytes = await fonte.miniatura(indice, largura);
        } finally {
          await fonte.fechar();
        }
      }
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: largura,
        allowUpscaling: false,
      );
      final ByteData? png;
      try {
        final quadro = await codec.getNextFrame();
        png = await quadro.image.toByteData(format: ui.ImageByteFormat.png);
        quadro.image.dispose();
      } finally {
        codec.dispose();
      }
      // Grava ao lado e renomeia: app fechado no meio não deixa capa cortada.
      final parcial = File('${destino.path}.parcial');
      await parcial.writeAsBytes(png!.buffer.asUint8List(), flush: true);
      return await parcial.rename(destino.path);
    } catch (e) {
      debugPrint('Não reduzi ${obra.path}: $e');
      return null;
    }
  }

  Future<Directory>? _pastaDeCapas;

  /// FNV-1a: nome curto e estável para o arquivo de cache.
  static String _resumo(String texto) {
    var h = 0xcbf29ce484222325;
    for (final c in texto.codeUnits) {
      h = (h ^ c) * 0x100000001b3;
    }
    return h.toUnsigned(63).toRadixString(16);
  }

  // Sentido da leitura escolhido à mão em cada quadrinho.

  static const _chaveDirecoes = 'direcoes';

  Future<Map<String, dynamic>> _lerDirecoes() async {
    final guardado = _guardado ??= await SharedPreferences.getInstance();
    try {
      final j = jsonDecode(guardado.getString(_chaveDirecoes) ?? '{}');
      return j as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Sentidos guardados ilegíveis: $e');
      return {};
    }
  }

  /// A série de um arquivo: pasta mais o nome sem o número.
  static String _chaveDaSerie(String path) =>
      'serie|${p.dirname(path)}|'
      '${Nome.de(p.basenameWithoutExtension(path)).serie}';

  /// Nome do sentido escolhido; nulo é o automático. O do arquivo, se houver,
  /// vale sobre o da série.
  Future<String?> sentidoDe(String path) async {
    final todos = await _lerDirecoes();
    final valor = todos[path] ?? todos[_chaveDaSerie(path)];
    return valor is String ? valor : null;
  }

  /// Por padrão vale para a série inteira; [porArquivo] muda só este.
  Future<void> guardarSentido(
    String path,
    String? nome, {
    bool porArquivo = false,
  }) async {
    final todos = await _lerDirecoes();
    final chave = porArquivo ? path : _chaveDaSerie(path);
    if (!porArquivo) todos.remove(path);
    if (nome == null) {
      todos.remove(chave);
    } else {
      todos[chave] = nome;
    }
    await _guardado!.setString(_chaveDirecoes, jsonEncode(todos));
  }
}

/// A cor mais viva da capa, escurecida para texto branco por cima. Laranja e
/// amarelo escurecidos viram marrom, então ficam de fora.
Future<Color> corDaCapa(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: 32);
  final quadro = await codec.getNextFrame();
  final dados = await quadro.image.toByteData();
  quadro.image.dispose();
  codec.dispose();
  if (dados == null) return Acervo.corSemCapa;
  final pesos = List.filled(24, 0.0);
  final saturacoes = List.filled(24, 0.0);
  for (var i = 0; i + 3 < dados.lengthInBytes; i += 4) {
    final c = HSLColor.fromColor(
      Color.fromARGB(
        255,
        dados.getUint8(i),
        dados.getUint8(i + 1),
        dados.getUint8(i + 2),
      ),
    );
    if (c.lightness < .12 || c.lightness > .85 || c.saturation < .25) continue;
    if (c.hue > 18 && c.hue < 68) continue;
    final faixa = c.hue ~/ 15 % 24;
    final peso = c.saturation * (1 - (c.lightness - .5).abs());
    pesos[faixa] += peso;
    saturacoes[faixa] += c.saturation * peso;
  }
  var melhor = 0;
  for (var i = 1; i < 24; i++) {
    if (pesos[i] > pesos[melhor]) melhor = i;
  }
  if (pesos[melhor] == 0) return Acervo.corSemCapa;
  final saturacao = (saturacoes[melhor] / pesos[melhor]).clamp(.35, .6);
  return HSLColor.fromAHSL(1, melhor * 15 + 7.5, saturacao, .23).toColor();
}
