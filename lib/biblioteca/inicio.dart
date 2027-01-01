import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../acervo/acervo.dart';
import '../aparencia.dart';
import '../aparencia/painel.dart';
import '../arquivos/android.dart' show fixarNaTelaDeInicio;
import '../arquivos/fonte.dart';
import '../estilos/controle.dart';
import '../estilos/estilo.dart';
import '../estilos/perfil.dart';
import '../estilos/textos.dart';
import '../leitor/leitor.dart';
import '../leitor/moldura.dart' show Segmentado;
import '../tema.dart';
import 'capa.dart';
import 'enfeites.dart';
import 'vazio.dart';
import 'icones.dart';
import 'icones_novos.dart';
import 'organizar.dart';
import 'sua_leitura.dart';

part '../estilos/frames/casca.dart';
part '../estilos/frames/telas.dart';
part 'bibliotecas.dart';

/// O app depois de aberto: guarda o estado e as funções; o desenho é do
/// tema escolhido em Configurações.
class Inicio extends StatefulWidget {
  const Inicio({super.key, required this.acervo});

  final Acervo acervo;

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> implements Controle {
  static const _chaveDaOrdem = 'ordem';

  Secao _secao = Secao.lendo;
  String? _serie;
  Filtro _filtro = Filtro.todas;
  Ordem _ordem = Ordem.nome;
  final _busca = TextEditingController();
  final _focoDaBusca = FocusNode();

  bool _aparenciaAberta = false;
  Obra? _ficha;
  String? _puxada; // lombada puxada na estante
  int _noCarrossel = 0;
  double _roda = 0;
  List<Color> _tintas = const [];
  List<File> _capasDoFundo = const [];
  String _tintasDe = '';

  late Aparencia _ap;

  /// Para quem monta a tela sem [ComAparencia], como os testes.
  final _padrao = Aparencia();

  @override
  Acervo get acervo => widget.acervo;
  List<Obra> get _obras => acervo.obrasDe(acervo.atual?.id);
  Map<String, List<Obra>> get _series => acervo.seriesDe(acervo.atual?.id);

  void _refazer(VoidCallback mudanca) => setState(mudanca);

  /// Troca de biblioteca sem sair da aba.
  void _trocar(String? id) {
    unawaited(acervo.escolher(id));
    setState(() {
      _serie = null;
      _ficha = null;
      _filtro = Filtro.todas;
      _busca.clear();
    });
  }

  /// A última árvore desenhada, reaproveitada enquanto há algo por cima.
  Widget? _arvore;

  @override
  void initState() {
    super.initState();
    unawaited(acervo.carregar());
    _arrastados.setMethodCallHandler((chamada) async {
      if (chamada.method == 'soltar') {
        await _soltar((chamada.arguments as List).cast<String>());
      }
    });
    unawaited(
      SharedPreferences.getInstance().then((g) {
        final nome = g.getString(_chaveDaOrdem);
        final guardada = Ordem.values.asNameMap()[nome];
        if (mounted && guardada != null) setState(() => _ordem = guardada);
      }),
    );
  }

  /// Arquivos e pastas soltos na janela (Windows e Linux).
  static const _arrastados = MethodChannel('frames/arrastar');

  /// Pastas entram na biblioteca; um arquivo só abre; vários trazem as pastas
  /// onde moram.
  Future<void> _soltar(List<String> caminhos) async {
    if (!mounted || !(ModalRoute.isCurrentOf(context) ?? true)) return;
    final pastas = <String>{};
    final arquivos = <String>[];
    for (final c in caminhos) {
      if (await FileSystemEntity.isDirectory(c)) {
        pastas.add(c);
      } else if (Fonte.extensoes.contains(
        p.extension(c).replaceFirst('.', '').toLowerCase(),
      )) {
        arquivos.add(c);
      }
    }
    if (pastas.isEmpty && arquivos.length == 1) return _ler(arquivos.single);
    pastas.addAll(arquivos.map(p.dirname));
    if (pastas.isEmpty) return;
    _ir(Secao.biblioteca);
    for (final pasta in pastas) {
      await acervo.adicionarPasta(pasta, biblioteca: acervo.atual?.id);
    }
  }

  void _ordenarPor(Ordem o) {
    setState(() => _ordem = o);
    unawaited(
      SharedPreferences.getInstance().then(
        (g) => g.setString(_chaveDaOrdem, o.name),
      ),
    );
  }

  @override
  void dispose() {
    _arrastados.setMethodCallHandler(null);
    _busca.dispose();
    _padrao.dispose();
    _focoDaBusca.dispose();
    super.dispose();
  }

  // O contrato dos estilos.

  @override
  Aparencia get aparencia => _ap;
  @override
  Secao get secao => _secao;
  @override
  String? get serie => _serie;
  @override
  TextEditingController get busca => _busca;
  @override
  FocusNode get focoDaBusca => _focoDaBusca;
  @override
  Filtro get filtro => _filtro;
  @override
  Ordem get ordem => _ordem;
  @override
  List<Obra> get obras => _obras;
  @override
  Map<String, List<Obra>> get series => _series;
  @override
  void ir(Secao secao, {String? serie}) => _ir(secao, serie: serie);
  @override
  void voltar() => _voltar();
  @override
  void trocar(String? id) => _trocar(id);
  @override
  void buscar() => _buscar();
  @override
  void limparBusca() => _refazer(_busca.clear);
  @override
  void filtrar(Filtro filtro) => _refazer(() => _filtro = filtro);
  @override
  void ordenarPor(Ordem ordem) => _ordenarPor(ordem);
  @override
  Future<void> ler(String path) => _ler(path);
  @override
  void organizar([String? colecao]) => unawaited(
    colecao == null
        ? abrirOrganizar(context, acervo, _ler)
        : abrirColecao(context, acervo, _ler, colecao),
  );
  @override
  Future<void> abrirArquivo() => _abrirArquivo();
  @override
  Future<void> adicionarPasta([String? biblioteca]) =>
      _adicionarPasta(biblioteca);
  @override
  Future<void> primeiraPasta(Direcao tipo) => _primeiraPasta(tipo);
  @override
  void marcar(List<Obra> obras, bool lida) => _marcar(obras, lida);
  @override
  Future<void> editarBiblioteca(Biblioteca? b) => _editarBiblioteca(b);
  @override
  bool lida(Obra obra) => _lida(obra);
  @override
  Obra continuar(List<Obra> edicoes) => _continuar(edicoes);
  @override
  List<Obra> aSeguir() => _aSeguir(acervo.lendoDe(acervo.atual?.id));
  @override
  Obra get destaque => _destaqueAtual;
  @override
  String nomeDaSerie(Obra obra) => _nomeDaSerie(obra);
  @override
  List<NaPrateleira> comFaltas(String serie, List<Obra> edicoes) =>
      _naPrateleira(serie, edicoes);
  @override
  List<Acao> acoesDaEdicao(Obra obra, {bool verSerie = true}) =>
      _acoesDaEdicao(obra, verSerie: verSerie);
  @override
  List<Acao> acoesDaSerie(String nome, List<Obra> edicoes) =>
      _acoesDaSerie(nome, edicoes);
  @override
  List<Acao> acoesDaBiblioteca(Biblioteca b) => _acoesDaBiblioteca(b);
  @override
  List<Acao> acoesDePastas() => _acoesDePastas();
  @override
  List<Obra> daSerie(List<Obra> edicoes) => _ordenar([
    for (final o in edicoes)
      if (_passa([o])) o,
  ], (o) => [o]);
  @override
  List<Acao> acoesDeOrdem({required bool naSerie}) => [
    for (final o in Ordem.values)
      Acao(
        o == _ordem ? Glifo.lida : Glifo.naoLida,
        naSerie ? o.naSerie : o.naBiblioteca,
        () => _ordenarPor(o),
        marcada: o == _ordem,
      ),
  ];

  @override
  Achados achar() {
    final termo = _simples(_busca.text.trim());
    // Cada palavra em qualquer lugar: "mary 3" acha "Mary Jane 3".
    final palavras = termo.split(RegExp(r'\s+'));
    bool casa(String texto) {
      final simples = _simples(texto);
      return palavras.every(simples.contains);
    }

    final achadas = _ordenar([
      for (final e in _series.entries)
        if (casa(e.key) && _passa(e.value)) e,
    ], (e) => e.value);
    // Edições: todas embaixo das séries; na busca, só quando pede número ou
    // não bate com série.
    final soltas =
        termo.isEmpty || achadas.isEmpty || termo.contains(RegExp(r'\d'))
        ? _ordenar([
            for (final o in _obras)
              if (casa(o.nome.titulo) && _passa([o])) o,
          ], (o) => [o])
        : const <Obra>[];
    return Achados(
      achadas,
      soltas,
      semFiltro: termo.isEmpty && _filtro == Filtro.todas,
    );
  }

  void _ir(Secao secao, {String? serie}) => setState(() {
    _secao = secao;
    _serie = serie;
    _ficha = null;
    _puxada = null;
    _aparenciaAberta = false;
    _filtro = Filtro.todas;
    _busca.clear();
  });

  /// A busca vive fora das telas: digitar ou focar leva à biblioteca.
  void _buscar() {
    if (_secao != Secao.biblioteca) {
      setState(() {
        _secao = Secao.biblioteca;
        _serie = null;
        _filtro = Filtro.todas;
      });
    } else {
      setState(() {});
    }
    // O campo muda de lugar no telefone; o foco volta depois do quadro.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focoDaBusca.requestFocus();
    });
  }

  bool get _temOQueFechar =>
      _aparenciaAberta ||
      _ficha != null ||
      _busca.text.isNotEmpty ||
      _serie != null;

  void _voltar() {
    if (_aparenciaAberta) {
      setState(() => _aparenciaAberta = false);
    } else if (_ficha != null) {
      setState(() => _ficha = null);
    } else if (_busca.text.isNotEmpty) {
      setState(_busca.clear);
    } else if (_serie != null) {
      _ir(Secao.biblioteca);
    } else {
      _ir(Secao.lendo);
    }
  }

  Future<void> _ler(String path, {List<Obra>? fila}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        // A leitura é escura em qualquer tema, com o destaque escolhido.
        builder: (rota) => Theme(
          data: temaDoLeitor(Estilo.de(rota)),
          child: Leitor(initialPath: path, acervo: acervo, fila: fila),
        ),
      ),
    );
  }

  void _abrirAparencia() => setState(() {
    _aparenciaAberta = !_aparenciaAberta;
    _ficha = null;
  });

  void _abrirFicha(Obra obra) => setState(() {
    _ficha = obra;
    _aparenciaAberta = false;
  });

  /// Em "Tudo" com mais de uma biblioteca, pergunta em qual entra.
  Future<void> _adicionarPasta([String? biblioteca]) async {
    final destino = biblioteca ?? acervo.atual?.id;
    if (destino == null && acervo.bibliotecas.length > 1) {
      return estiloDe(_ap.jeito).folha(context, tr('Adicionar pasta em'), [
        for (final b in acervo.bibliotecas)
          Acao(
            b.direcao.glifo,
            b.nome,
            () => unawaited(_adicionarPasta(b.id)),
            matiz: b.direcao.matiz,
          ),
      ]);
    }
    final pasta = await getDirectoryPath();
    if (pasta == null) return;
    _ir(Secao.biblioteca);
    await acervo.adicionarPasta(pasta, biblioteca: destino);
  }

  Future<void> _abrirArquivo() async {
    final tipos = XTypeGroup(
      label: tr('Quadrinhos'),
      extensions: Fonte.extensoes,
    );
    final arquivo = await openFile(acceptedTypeGroups: [tipos]);
    if (arquivo != null) await _ler(arquivo.path);
  }

  /// Cores e capas para o fundo; só recalcula quando as séries mudam.
  void _colherTintas() {
    final primeiras = [for (final e in _series.values.take(12)) e.first];
    final chave = primeiras.map((o) => o.path).join('|');
    if (chave == _tintasDe) return;
    _tintasDe = chave;
    unawaited(
      Future.wait(primeiras.map(acervo.capa)).then((prontas) {
        if (!mounted || chave != _tintasDe) return;
        setState(() {
          _tintas = [
            for (final c in prontas)
              if (c.cor != Acervo.corSemCapa) c.cor,
          ];
          _capasDoFundo = [for (final c in prontas) ?c.arquivo];
        });
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    _ap =
        context.dependOnInheritedWidgetOfExactType<ComAparencia>()?.notifier ??
        _padrao;
    final estilo = estiloDe(_ap.jeito);
    // Configurações aberta continua aberta quando o tema troca de formato.
    if (estilo.ajustesEmTela && _aparenciaAberta) {
      _secao = Secao.ajustes;
      _aparenciaAberta = false;
      _ficha = null;
    } else if (!estilo.ajustesEmTela && _secao == Secao.ajustes) {
      _secao = Secao.lendo;
      _aparenciaAberta = true;
    }
    // Com o leitor na frente, cada página virada não redesenha a biblioteca.
    final aFrente = ModalRoute.isCurrentOf(context) ?? true;
    final naRaiz = _secao == Secao.lendo && !_temOQueFechar;
    return PopScope(
      canPop: naRaiz,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) _voltar();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyO, control: true):
              _abrirArquivo,
          const SingleActivator(LogicalKeyboardKey.keyF, control: true):
              _buscar,
          const SingleActivator(LogicalKeyboardKey.keyR, control: true):
              _sortear,
          const SingleActivator(LogicalKeyboardKey.keyG, control: true):
              organizar,
          const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
              _ap.desfazer,
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (_temOQueFechar) _voltar();
          },
        },
        child: Focus(
          autofocus: true,
          child: ListenableBuilder(
            listenable: acervo,
            builder: (context, _) => !aFrente && _arvore != null
                ? _arvore!
                : _arvore = LayoutBuilder(
                    builder: (context, limites) {
                      _colherTintas();
                      return estilo.casca(context, this, limites.biggest);
                    },
                  ),
          ),
        ),
      ),
    );
  }

  static bool _ehLargo(Size tela) => tela.width >= 800 && tela.height >= 500;

  // Menus e folhas.

  /// Linhas agrupadas: dentro de um painel, no centro ou subindo de baixo.
  Future<void> _abrirFolha(
    BuildContext context,
    String titulo,
    List<Acao> acoes,
  ) async {
    final largo = _ehLargo(MediaQuery.sizeOf(context));
    Widget corpo(BuildContext folha) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 14),
            child: _NomeNoMeio(titulo, style: letra(22, 800, espaco: -.02)),
          ),
          for (final (i, a) in acoes.indexed) ...[
            if (i > 0) const SizedBox(height: 2),
            _linha(folha, a, _cantosDoGrupo(i, acoes.length)),
          ],
        ],
      ),
    );
    final fundo = Theme.of(context).colorScheme.surface;
    if (largo) {
      await showDialog<void>(
        context: context,
        builder: (folha) => Dialog(
          backgroundColor: fundo,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Raio.folha),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: corpo(folha),
            ),
          ),
        ),
      );
    } else {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: fundo,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Raio.folha)),
        ),
        builder: (folha) => SafeArea(child: corpo(folha)),
      );
    }
  }

  Widget _linha(BuildContext folha, Acao a, BorderRadius cantos) {
    return Material(
      color: _fundoDeGrupo(folha),
      borderRadius: cantos,
      child: InkWell(
        borderRadius: cantos,
        onTap: () {
          Navigator.pop(folha);
          a.fazer();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                _Bolinha(a.matiz ?? 212, IconeNovo(a.glifo), tamanho: 40),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.nome, style: letra(15.5, 650)),
                      if (a.detalhe != null)
                        Text(
                          a.detalhe!,
                          style: letra(12.5, 450).copyWith(
                            color: Theme.of(folha).colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Botão direito abre no cursor; toque longo sobe a folha.
  Future<void> _menu(
    BuildContext context,
    String titulo,
    List<Acao> acoes,
    Offset? onde,
  ) async {
    if (onde == null) return _abrirFolha(context, titulo, acoes);
    final tela = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final escolhida = await showMenu<Acao>(
      context: context,
      position: RelativeRect.fromRect(
        tela.globalToLocal(onde) & Size.zero,
        Offset.zero & tela.size,
      ),
      items: [
        for (final a in acoes)
          PopupMenuItem(
            value: a,
            child: Row(
              children: [
                IconeNovo(a.glifo, tamanho: 18),
                const SizedBox(width: 12),
                Flexible(child: Text(a.nome)),
              ],
            ),
          ),
      ],
    );
    escolhida?.fazer();
  }

  void _abrirPastas(BuildContext context) => unawaited(
    estiloDe(_ap.jeito)
        .folha(context, tr('Pastas e arquivos'), _acoesDePastas()),
  );

  List<Acao> _acoesDePastas() {
    final atual = acervo.atual;
    return [
      Acao(Glifo.arquivo, tr('Abrir um arquivo'), _abrirArquivo, matiz: 212),
      Acao(Glifo.adicionar, tr('Adicionar pasta'), _adicionarPasta, matiz: 150),
      Acao(
        Glifo.atualizar,
        tr('Procurar de novo'),
        () => unawaited(acervo.varrer()),
        matiz: 265,
      ),
      if (_obras.isNotEmpty) ...[
        Acao(Glifo.serie, tr('Organizar'), organizar, matiz: 265),
        Acao(Glifo.sorte, tr('Ler uma ao acaso'), _sortear, matiz: 320),
        Acao(Glifo.diario, tr('Sua leitura'), _verLeitura, matiz: 48),
      ],
      for (final b in atual == null ? acervo.bibliotecas : [atual])
        for (final pasta in b.pastas)
          Acao(
            Glifo.tirar,
            tr('Tirar {0} de {1}', [_nomeDaPasta(pasta), b.nome]),
            () => unawaited(acervo.removerPasta(pasta, biblioteca: b.id)),
            detalhe: tr('{0} (os arquivos continuam lá)', [pasta]),
            matiz: 8,
            perigo: true,
          ),
    ];
  }

  /// Uma unidade inteira (E:\) não tem nome de pasta.
  static String _nomeDaPasta(String pasta) {
    final nome = p.basename(pasta);
    return nome.isEmpty ? pasta : nome;
  }

  void _marcar(List<Obra> obras, bool lida) {
    final antes = acervo.marcarLidas(obras, lida);
    final quantas = _contar(
      obras.length,
      tr('edição marcada'),
      tr('edições marcadas'),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          width: math.min(420, MediaQuery.sizeOf(context).width - 24),
          persist: false,
          content: Text(
            trn(
              obras.length,
              lida ? tr('{0} como lida') : tr('{0} como não lida'),
              lida ? tr('{0} como lidas') : tr('{0} como não lidas'),
              [quantas],
            ),
          ),
          action: SnackBarAction(
            label: tr('Desfazer'),
            onPressed: () => acervo.restaurarProgresso(antes),
          ),
        ),
      );
  }

  List<Acao> _acoesDaEdicao(Obra obra, {bool verSerie = true}) {
    final andando = acervo.emAndamento(obra);
    final lida = _lida(obra);
    return [
      Acao(
        Glifo.ler,
        andando ? tr('Continuar lendo') : tr('Ler'),
        () => _ler(obra.path),
        matiz: 212,
      ),
      if (!lida || andando)
        Acao(
          Glifo.lida,
          tr('Marcar como lida'),
          () => _marcar([obra], true),
          matiz: 150,
        ),
      if (lida || andando)
        Acao(
          Glifo.naoLida,
          tr('Marcar como não lida'),
          () => _marcar([obra], false),
          matiz: 35,
        ),
      if (verSerie && _serie == null)
        Acao(
          Glifo.serie,
          tr('Ver a série'),
          () => _ir(Secao.biblioteca, serie: _nomeDaSerie(obra)),
          matiz: 265,
        ),
      _acaoDeFavorita([obra]),
      Acao(
        Glifo.adicionar,
        tr('Pôr numa coleção'),
        () => unawaited(porEmColecao(context, acervo, [obra])),
        matiz: 265,
      ),
      Acao(
        Glifo.editar,
        tr('Corrigir série e número'),
        () => unawaited(corrigirEdicao(context, acervo, obra)),
        matiz: 35,
      ),
      if (Platform.isAndroid)
        Acao(
          Glifo.telaInicial,
          tr('Pôr na tela de início'),
          () => unawaited(_fixar(obra)),
          matiz: 320,
        ),
    ];
  }

  List<Acao> _acoesDaSerie(String nome, List<Obra> edicoes) => [
    Acao(
      Glifo.serie,
      tr('Abrir a série'),
      () => _ir(Secao.biblioteca, serie: nome),
      matiz: 265,
    ),
    Acao(
      Glifo.lida,
      tr('Marcar todas como lidas'),
      () => _marcar(edicoes, true),
      matiz: 150,
    ),
    Acao(
      Glifo.naoLida,
      tr('Marcar todas como não lidas'),
      () => _marcar(edicoes, false),
      matiz: 35,
    ),
    _acaoDeFavorita(edicoes),
    Acao(
      Glifo.adicionar,
      tr('Pôr numa coleção'),
      () => unawaited(porEmColecao(context, acervo, edicoes)),
      matiz: 265,
    ),
    Acao(
      Glifo.editar,
      tr('Renomear ou juntar'),
      () => unawaited(_renomearSerie(edicoes)),
      matiz: 35,
    ),
  ];

  /// A tela da série acompanha o nome novo.
  Future<void> _renomearSerie(List<Obra> edicoes) async {
    final aberta = _serie != null;
    await renomearSerie(context, acervo, edicoes);
    if (!mounted || !aberta) return;
    final nova = _series.entries
        .where((e) => e.value.any((o) => o.path == edicoes.first.path))
        .firstOrNull;
    if (nova != null && nova.key != _serie) {
      _ir(Secao.biblioteca, serie: nova.key);
    }
  }

  /// Entra nas favoritas; quando todas já estão, sai.
  Acao _acaoDeFavorita(List<Obra> obras) {
    final todas = obras.every(acervo.favorita);
    final uma = obras.length == 1;
    return Acao(
      Glifo.estrela,
      switch ((todas, uma)) {
        (false, true) => tr('Pôr nas favoritas'),
        (true, true) => tr('Tirar das favoritas'),
        (false, false) => tr('Pôr todas nas favoritas'),
        (true, false) => tr('Tirar todas das favoritas'),
      },
      () => unawaited(acervo.favoritar(obras, !todas)),
      matiz: 48,
    );
  }

  Future<void> _fixar(Obra obra) async {
    final capa = await acervo.capa(obra);
    var deu = false;
    try {
      deu = await fixarNaTelaDeInicio(
        obra.path,
        obra.nome.titulo,
        capa.arquivo?.path,
      );
    } on PlatformException catch (erro) {
      debugPrint('Atalho recusado: $erro');
    }
    if (deu || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          tr('A tela de início deste aparelho não aceita atalhos.'),
        ),
      ),
    );
  }

  /// Uma não lida qualquer; com tudo lido, qualquer uma.
  void _sortear() {
    final novas = [
      for (final o in _obras)
        if (!_lida(o)) o,
    ];
    final urna = novas.isEmpty ? _obras : novas;
    if (urna.isEmpty) return;
    unawaited(_ler(urna[math.Random().nextInt(urna.length)].path));
  }

  void _verLeitura() => unawaited(abrirSuaLeitura(context, acervo));

  // Situação, filtro e ordem.

  bool _lida(Obra o) => acervo.progresso(o.path)?.lida ?? false;

  /// Uma série está lida quando todas estão, não lida quando nenhuma foi
  /// tocada, e sendo lida no meio do caminho.
  Filtro _situacao(List<Obra> obras) {
    var lidas = 0;
    for (final o in obras) {
      if (acervo.emAndamento(o)) return Filtro.lendo;
      if (_lida(o)) lidas++;
    }
    if (lidas == 0) return Filtro.naoLidas;
    return lidas == obras.length ? Filtro.lidas : Filtro.lendo;
  }

  bool _passa(List<Obra> obras) => switch (_filtro) {
    Filtro.todas => true,
    Filtro.favoritas => obras.any(acervo.favorita),
    _ => _situacao(obras) == _filtro,
  };

  int _lidaEm(Obra o) =>
      acervo.progresso(o.path)?.quando.millisecondsSinceEpoch ?? 0;

  /// Mantém a ordem de nome ou número no empate.
  List<T> _ordenar<T>(List<T> itens, List<Obra> Function(T) obras) {
    if (_ordem == Ordem.nome) return itens;
    int chave(T item) => obras(item).fold(
      0,
      (maior, o) => math.max(
        maior,
        _ordem == Ordem.lidas
            ? _lidaEm(o)
            : o.modificado.millisecondsSinceEpoch,
      ),
    );
    final pares = [
      for (final (i, item) in itens.indexed) (chave(item), i, item),
    ];
    pares.sort((a, b) => a.$1 != b.$1 ? b.$1.compareTo(a.$1) : a.$2 - b.$2);
    return [for (final par in pares) par.$3];
  }

  /// Sem acento nem maiúscula: "aranha" acha "Aranha".
  static String _simples(String texto) {
    const com = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const sem = 'aaaaaeeeeiiiiooooouuuucn';
    return texto.toLowerCase().replaceAllMapped(
      RegExp('[$com]'),
      (m) => sem[com.indexOf(m[0]!)],
    );
  }

  /// Onde a série continua: a começada por último, senão a primeira não lida
  /// depois da última lida.
  Obra _continuar(List<Obra> edicoes) {
    Obra? andando;
    for (final o in edicoes) {
      if (acervo.emAndamento(o) &&
          (andando == null || _lidaEm(o) > _lidaEm(andando))) {
        andando = o;
      }
    }
    if (andando != null) return andando;
    final ultima = edicoes.lastIndexWhere(_lida);
    return edicoes.skip(ultima + 1).firstOrNull ??
        edicoes.firstWhere((o) => !_lida(o), orElse: () => edicoes.first);
  }

  /// A edição seguinte de cada série que já foi começada.
  List<Obra> _aSeguir(List<Obra> lendo) {
    final saida = <Obra>[];
    for (final edicoes in _series.values) {
      final ultima = edicoes.lastIndexWhere(
        (o) => acervo.progresso(o.path) != null,
      );
      if (ultima < 0) continue;
      final proxima = edicoes
          .skip(ultima + 1)
          .where((o) => !_lida(o))
          .firstOrNull;
      if (proxima != null) saida.add(proxima);
    }
    return saida;
  }

  /// Pela edição, não pelo nome: em "Tudo" há séries homônimas.
  String _nomeDaSerie(Obra obra) => _series.entries
      .firstWhere((e) => e.value.any((o) => o.path == obra.path))
      .key;

  Widget _sumida(BuildContext context, String pasta) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              tr('A pasta {0} não está acessível. O progresso está guardado.', [
                p.basename(pasta),
              ]),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
          TextButton(
            onPressed: acervo.varrer,
            child: Text(tr('Tentar de novo')),
          ),
          TextButton(
            onPressed: () =>
                acervo.removerPasta(pasta, biblioteca: acervo.atual?.id),
            child: Text(tr('Tirar do app')),
          ),
        ],
      ),
    );
  }

  static String _contar(int n, String um, String varios) =>
      '$n ${n == 1 ? um : varios}';
}

/// Nome longo corta no meio, para o número ou o ano no fim continuarem à vista.
class _NomeNoMeio extends StatelessWidget {
  const _NomeNoMeio(this.nome, {required this.style, this.linhas = 2});

  final String nome;
  final TextStyle style;
  final int linhas;

  @override
  Widget build(BuildContext context) {
    final estilo = DefaultTextStyle.of(context).style.merge(style);
    final escala = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, limites) {
        final medida = TextPainter(
          textDirection: TextDirection.ltr,
          textScaler: escala,
          maxLines: linhas,
        );
        bool cabe(String texto) {
          medida
            ..text = TextSpan(text: texto, style: estilo)
            ..layout(maxWidth: limites.maxWidth);
          return !medida.didExceedMaxLines;
        }

        var mostrado = nome;
        if (!cabe(nome)) {
          // O fim começa numa palavra inteira quando dá ("Volume 9"); sem
          // lugar para ele, fica só a última palavra, que leva o número.
          var longo = nome.substring(math.max(0, nome.length - 12));
          final espaco = longo.indexOf(' ');
          if (espaco >= 0) longo = longo.substring(espaco + 1);
          procura:
          for (final fim in [longo, nome.split(' ').last]) {
            for (var i = nome.length - fim.length - 1; i >= 1; i--) {
              var comeco = nome.substring(0, i);
              final corte = comeco.lastIndexOf(' ');
              if (nome[i] != ' ' && corte >= 4) {
                comeco = comeco.substring(0, corte);
              }
              comeco = comeco.replaceFirst(RegExp(r'[\s\-,:]+$'), '');
              final tentativa = '$comeco\u2026 $fim';
              if (cabe(tentativa)) {
                mostrado = tentativa;
                break procura;
              }
            }
          }
        }
        medida.dispose();
        return Text(
          mostrado,
          maxLines: linhas,
          overflow: TextOverflow.ellipsis,
          semanticsLabel: nome,
          style: style,
        );
      },
    );
  }
}

/// Fundo das linhas agrupadas, sem cor fixa para seguir a cor do sistema.
Color _fundoDeGrupo(BuildContext context) {
  final cores = Theme.of(context).colorScheme;
  return Color.alphaBlend(
    cores.onSurface.withValues(alpha: .08),
    cores.surfaceContainer,
  );
}

/// Cantos grandes por fora do grupo, pequenos entre as linhas.
BorderRadius _cantosDoGrupo(int i, int total) {
  const fora = Radius.circular(24);
  const dentro = Radius.circular(6);
  return BorderRadius.vertical(
    top: i == 0 ? fora : dentro,
    bottom: i == total - 1 ? fora : dentro,
  );
}

/// Ícone num círculo de cor suave.
class _Bolinha extends StatelessWidget {
  const _Bolinha(this.matiz, this.icone, {this.tamanho = 36});

  final double matiz;
  final Widget icone;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final claro = Theme.of(context).brightness == Brightness.light;
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: HSLColor.fromAHSL(1, matiz, .65, claro ? .9 : .82).toColor(),
      ),
      child: IconTheme(
        data: IconThemeData(
          color: HSLColor.fromAHSL(1, matiz, .7, .22).toColor(),
        ),
        child: icone,
      ),
    );
  }
}
