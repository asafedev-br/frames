/// Organizar: coleções na ordem que a pessoa quiser, séries com outro nome ou
/// juntas, cópias repetidas e números que faltam. Nenhum arquivo é tocado.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../acervo/acervo.dart';
import '../acervo/organizacao.dart';
import '../estilos/comum.dart' show contar;
import '../estilos/textos.dart';
import '../tema.dart';
import 'capa.dart';
import 'icones.dart';
import 'icones_novos.dart';

/// Abre uma edição; com fila, a próxima segue a coleção.
typedef Ler = Future<void> Function(String path, {List<Obra>? fila});

enum AbaDeOrganizar {
  colecoes('Coleções'),
  series('Séries'),
  repetidas('Repetidas'),
  faltando('Faltando');

  const AbaDeOrganizar(this._nome);
  final String _nome;
  String get nome => tr(_nome);
}

Future<void> abrirOrganizar(
  BuildContext context,
  Acervo acervo,
  Ler ler, {
  AbaDeOrganizar aba = AbaDeOrganizar.colecoes,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<void>(
    builder: (_) => Organizar(acervo: acervo, ler: ler, aba: aba),
  ),
);

Future<void> abrirColecao(
  BuildContext context,
  Acervo acervo,
  Ler ler,
  String id,
) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<void>(
    builder: (_) => TelaDaColecao(acervo: acervo, ler: ler, id: id),
  ),
);

double _margem(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 800 ? 40 : 20;

/// Pergunta um texto; nulo é desistir.
Future<String?> perguntarNome(
  BuildContext context, {
  required String titulo,
  required String rotulo,
  required String confirmar,
  String inicial = '',
  String? ajuda,
}) => showDialog<String>(
  context: context,
  builder: (_) => _Pergunta(titulo, rotulo, confirmar, inicial, ajuda),
);

class _Pergunta extends StatefulWidget {
  const _Pergunta(
    this.titulo,
    this.rotulo,
    this.confirmar,
    this.inicial,
    this.ajuda,
  );

  final String titulo, rotulo, confirmar, inicial;
  final String? ajuda;

  @override
  State<_Pergunta> createState() => _PerguntaState();
}

class _PerguntaState extends State<_Pergunta> {
  late final _texto = TextEditingController(text: widget.inicial)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.inicial.length,
    );

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _pronto() {
    final t = _texto.text.trim();
    if (t.isNotEmpty) Navigator.of(context).pop(t);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.titulo),
    scrollable: true,
    content: SizedBox(
      width: 380,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _texto,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: widget.rotulo,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _pronto(),
          ),
          if (widget.ajuda != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(widget.ajuda!, style: letra(13, 450, altura: 1.4)),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(tr('Cancelar')),
      ),
      FilledButton(onPressed: _pronto, child: Text(widget.confirmar)),
    ],
  );
}

Future<void> renomearSerie(
  BuildContext context,
  Acervo acervo,
  List<Obra> edicoes,
) async {
  final atual = edicoes.first.nome.serie;
  final novo = await perguntarNome(
    context,
    titulo: tr('Renomear a série'),
    rotulo: tr('Nome da série'),
    confirmar: tr('Renomear'),
    inicial: atual,
    ajuda: tr(
      'Com o nome de outra série, as duas viram uma. Os arquivos não mudam.',
    ),
  );
  if (novo != null && novo != atual) await acervo.renomearSeries([atual], novo);
}

/// Série e número de uma edição que o nome do arquivo enganou.
Future<void> corrigirEdicao(BuildContext context, Acervo acervo, Obra o) =>
    showDialog<void>(context: context, builder: (_) => _Correcao(acervo, o));

class _Correcao extends StatefulWidget {
  const _Correcao(this.acervo, this.obra);

  final Acervo acervo;
  final Obra obra;

  @override
  State<_Correcao> createState() => _CorrecaoState();
}

class _CorrecaoState extends State<_Correcao> {
  late final _serie = TextEditingController(text: widget.obra.nome.serie);
  late final _numero = TextEditingController(
    text: '${widget.obra.nome.numero ?? ''}',
  );
  String? _erro;

  @override
  void dispose() {
    _serie.dispose();
    _numero.dispose();
    super.dispose();
  }

  void _pronto() {
    final serie = _serie.text.trim();
    final texto = _numero.text.trim().replaceAll(',', '.');
    final numero = texto.isEmpty ? null : num.tryParse(texto);
    if (serie.isEmpty) return;
    if (texto.isNotEmpty && (numero == null || !numero.isFinite)) {
      setState(() => _erro = tr('Use só números, como 12 ou 12.1'));
      return;
    }
    unawaited(widget.acervo.corrigir(widget.obra, serie, numero));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Corrigir série e número')),
    scrollable: true,
    content: SizedBox(
      width: 380,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            p.basename(widget.obra.path),
            style: letra(
              13,
              450,
            ).copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _serie,
            decoration: InputDecoration(
              labelText: tr('Nome da série'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _numero,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: tr('Número (pode ficar vazio)'),
              errorText: _erro,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _pronto(),
          ),
        ],
      ),
    ),
    actions: [
      if (widget.acervo.corrigida(widget.obra))
        TextButton(
          onPressed: () {
            unawaited(widget.acervo.descorrigir(widget.obra));
            Navigator.of(context).pop();
          },
          child: Text(tr('Usar o nome do arquivo')),
        ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(tr('Cancelar')),
      ),
      FilledButton(onPressed: _pronto, child: Text(tr('Corrigir'))),
    ],
  );
}

/// Em qual coleção entram estas edições; a última opção cria uma.
Future<void> porEmColecao(
  BuildContext context,
  Acervo acervo,
  List<Obra> obras,
) async {
  const nova = '';
  String? id = nova;
  if (acervo.colecoes.isNotEmpty) {
    id = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('Pôr numa coleção')),
        children: [
          for (final c in acervo.colecoes)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(c.id),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36),
                child: Row(
                  children: [
                    Expanded(child: Text(c.nome, style: letra(15.5, 600))),
                    const SizedBox(width: 12),
                    Text('${acervo.daColecao(c).length}'),
                  ],
                ),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(nova),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36),
              child: Row(
                children: [
                  const IconeNovo(Glifo.adicionar),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(tr('Nova coleção'), style: letra(15.5, 600)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (id == null) return;
  }
  if (id == nova) {
    if (!context.mounted) return;
    id = await _novaColecao(context, acervo);
    if (id == null) return;
  }
  final quantas = await acervo.porNaColecao(id, obras);
  if (!context.mounted) return;
  final nome = acervo.colecoes.firstWhere((c) => c.id == id).nome;
  _dizer(
    context,
    quantas == 0
        ? tr('Já estava em {0}', [nome])
        : tr('{0} em {1}', [
            contar(quantas, tr('edição'), tr('edições')),
            nome,
          ]),
  );
}

Future<String?> _novaColecao(BuildContext context, Acervo acervo) async {
  final nome = await perguntarNome(
    context,
    titulo: tr('Nova coleção'),
    rotulo: tr('Nome da coleção'),
    confirmar: tr('Criar'),
    ajuda: tr('Um evento, um autor, a ordem de leitura de uma saga.'),
  );
  return nome == null ? null : (await acervo.criarColecao(nome)).id;
}

void _dizer(BuildContext context, String texto, {VoidCallback? desfazer}) =>
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          persist: false,
          content: Text(texto),
          action: desfazer == null
              ? null
              : SnackBarAction(label: tr('Desfazer'), onPressed: desfazer),
        ),
      );

/// Largura de leitura: numa janela larga, o botão da linha não foge do nome.
class _Folha extends StatelessWidget {
  const _Folha({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980),
        child: child,
      ),
    ),
  );
}

class _Cabeca extends StatelessWidget {
  const _Cabeca(this.nome, {this.acoes = const []});

  final String nome;
  final List<Widget> acoes;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      _margem(context) - 12,
      8,
      _margem(context) - 12,
      4,
    ),
    child: Row(
      children: [
        IconButton(
          tooltip: tr('Voltar'),
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icone(Desenho.voltar),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              nome,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: letra(26, 800, altura: 1.1),
            ),
          ),
        ),
        ...acoes,
      ],
    ),
  );
}

/// Título, explicação e um botão, para quando não há nada.
class _Nada extends StatelessWidget {
  const _Nada(this.titulo, this.texto, {this.botao});

  final String titulo, texto;
  final Widget? botao;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(_margem(context), 32, _margem(context), 32),
    child: Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: letra(20, 750, altura: 1.2)),
            const SizedBox(height: 8),
            Text(
              texto,
              style: letra(
                15,
                450,
                altura: 1.45,
              ).copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            if (botao != null) ...[const SizedBox(height: 20), botao!],
          ],
        ),
      ),
    ),
  );
}

Widget _capinha(Acervo acervo, Obra? o, {double largura = 48}) => SizedBox(
  width: largura,
  height: largura * 1.5,
  child: o == null
      ? null
      : ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: CapaCheia(key: ValueKey(o.path), acervo, o),
        ),
);

class Organizar extends StatefulWidget {
  const Organizar({
    super.key,
    required this.acervo,
    required this.ler,
    this.aba = AbaDeOrganizar.colecoes,
  });

  final Acervo acervo;
  final Ler ler;
  final AbaDeOrganizar aba;

  @override
  State<Organizar> createState() => _OrganizarState();
}

class _OrganizarState extends State<Organizar> {
  late AbaDeOrganizar _aba = widget.aba;
  final _escolhidas = <String>{}; // séries para juntar

  Acervo get _a => widget.acervo;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cores.surface,
      body: _Folha(
        child: ListenableBuilder(
          listenable: _a,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Cabeca(tr('Organizar')),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(
                  horizontal: _margem(context) - 14,
                ),
                child: Row(
                  children: [
                    for (final aba in AbaDeOrganizar.values) _nome(aba),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: cores.outlineVariant),
              Expanded(
                child: switch (_aba) {
                  AbaDeOrganizar.colecoes => _colecoes(context),
                  AbaDeOrganizar.series => _series(context),
                  AbaDeOrganizar.repetidas => _repetidas(context),
                  AbaDeOrganizar.faltando => _faltando(context),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nome(AbaDeOrganizar aba) {
    final cores = Theme.of(context).colorScheme;
    final atual = aba == _aba;
    return Semantics(
      selected: atual,
      button: true,
      child: InkWell(
        onTap: () => setState(() {
          _aba = aba;
          _escolhidas.clear();
        }),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                width: 3,
                color: atual ? cores.primary : Colors.transparent,
              ),
            ),
          ),
          child: Text(
            aba.nome,
            style: letra(
              15,
              atual ? 750 : 550,
            ).copyWith(color: atual ? cores.onSurface : cores.onSurfaceVariant),
          ),
        ),
      ),
    );
  }

  Widget _lista(int quantas, IndexedWidgetBuilder item, {String? topo}) =>
      ListView.builder(
        key: PageStorageKey(_aba),
        padding: EdgeInsets.fromLTRB(
          _margem(context) - 12,
          12,
          _margem(context) - 12,
          40,
        ),
        itemCount: quantas + (topo == null ? 0 : 1),
        itemBuilder: (context, i) {
          if (topo == null) return item(context, i);
          if (i > 0) return item(context, i - 1);
          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            child: Text(
              topo,
              style: letra(
                14,
                450,
                altura: 1.45,
              ).copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          );
        },
      );

  Widget _linha({
    required String titulo,
    required String detalhe,
    Widget? antes,
    Widget? fim,
    VoidCallback? aoTocar,
  }) => InkWell(
    onTap: aoTocar,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            if (antes != null) ...[antes, const SizedBox(width: 16)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: letra(16, 650, altura: 1.25),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detalhe,
                    style: letra(13.5, 450, altura: 1.4).copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            ?fim,
          ],
        ),
      ),
    ),
  );

  Widget _colecoes(BuildContext context) {
    final botao = FilledButton.icon(
      onPressed: () async {
        final id = await _novaColecao(context, _a);
        if (id != null && context.mounted) {
          await abrirColecao(context, _a, widget.ler, id);
        }
      },
      icon: const IconeNovo(Glifo.adicionar),
      label: Text(tr('Nova coleção')),
    );
    if (_a.colecoes.isEmpty) {
      return _Nada(
        tr('Nenhuma coleção ainda'),
        tr(
          'Junte edições de séries diferentes na ordem em que quer ler: uma saga, um evento, um autor.',
        ),
        botao: botao,
      );
    }
    final lista = _a.colecoes;
    return _lista(lista.length + 1, (context, i) {
      if (i == lista.length) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 20, 12, 0),
          child: Align(alignment: Alignment.centerLeft, child: botao),
        );
      }
      final c = lista[i];
      final obras = _a.daColecao(c);
      return _linha(
        titulo: c.nome,
        detalhe: _andamento(_a, obras),
        antes: _capinha(_a, _a.seguirNaColecao(c)),
        aoTocar: () => unawaited(abrirColecao(context, _a, widget.ler, c.id)),
      );
    });
  }

  Widget _series(BuildContext context) {
    final series = _a.series.entries.toList();
    if (series.isEmpty) {
      return _Nada(
        tr('Nenhuma série ainda'),
        tr('Adicione uma pasta de quadrinhos para arrumar as séries aqui.'),
      );
    }
    _escolhidas.removeWhere((n) => !_a.series.containsKey(n));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _lista(
            series.length,
            (context, i) {
              final MapEntry(key: nome, value: edicoes) = series[i];
              final marcada = _escolhidas.contains(nome);
              void alternar() => setState(
                () =>
                    marcada ? _escolhidas.remove(nome) : _escolhidas.add(nome),
              );
              final mudada = _a.serieRenomeada(edicoes.first.nome.serie);
              return _linha(
                titulo: nome,
                detalhe: [
                  contar(edicoes.length, tr('edição'), tr('edições')),
                  if (mudada) tr('nome mudado por você'),
                ].join(', '),
                antes: Checkbox(value: marcada, onChanged: (_) => alternar()),
                aoTocar: alternar,
                fim: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (mudada)
                      IconButton(
                        tooltip: tr('Voltar aos nomes dos arquivos'),
                        onPressed: () => unawaited(
                          _a.desfazerNome(edicoes.first.nome.serie),
                        ),
                        icon: const IconeNovo(Glifo.atualizar),
                      ),
                    IconButton(
                      tooltip: tr('Renomear a série'),
                      onPressed: () =>
                          unawaited(renomearSerie(context, _a, edicoes)),
                      icon: const IconeNovo(Glifo.editar),
                    ),
                  ],
                ),
              );
            },
            topo: tr(
              'Marque duas ou mais para virarem uma só. O nome muda no app, os arquivos ficam como estão.',
            ),
          ),
        ),
        if (_escolhidas.length >= 2)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: _margem(context),
                vertical: 12,
              ),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => setState(_escolhidas.clear),
                    child: Text(tr('Cancelar')),
                  ),
                  FilledButton(
                    onPressed: _juntar,
                    child: Text(tr('Juntar {0} séries', [_escolhidas.length])),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _juntar() async {
    final series = _a.series;
    final grupos = [for (final n in _escolhidas) ?series[n]]
      ..sort((a, b) => b.length - a.length);
    final nome = await perguntarNome(
      context,
      titulo: tr('Juntar {0} séries', [grupos.length]),
      rotulo: tr('Nome da série'),
      confirmar: tr('Juntar'),
      inicial: grupos.first.first.nome.serie,
    );
    if (nome == null || !mounted) return;
    setState(_escolhidas.clear);
    await _a.renomearSeries([for (final g in grupos) g.first.nome.serie], nome);
  }

  Widget _repetidas(BuildContext context) {
    final grupos = repetidas(_a.series);
    final fora = _a.escondidas;
    if (grupos.isEmpty && fora.isEmpty) {
      return _Nada(
        tr('Nada repetido'),
        tr(
          'Quando duas edições tiverem a mesma série e o mesmo número, elas aparecem aqui.',
        ),
      );
    }
    return _lista(
      grupos.length + (fora.isEmpty ? 0 : 1),
      (context, i) {
        if (i == grupos.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(tr('Escondidas'), style: letra(18, 750)),
                ),
                for (final o in fora)
                  _linha(
                    titulo: o.nome.titulo,
                    detalhe: o.path,
                    fim: TextButton(
                      onPressed: () => unawaited(_a.esconder([o], false)),
                      child: Text(tr('Mostrar')),
                    ),
                  ),
              ],
            ),
          );
        }
        final grupo = grupos[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Text(grupo.first.nome.titulo, style: letra(17, 750)),
              ),
              for (final o in grupo)
                _linha(
                  antes: _capinha(_a, o, largura: 40),
                  titulo: p.basename(o.path),
                  detalhe: [
                    _peso(tamanhoDe(o)),
                    p.dirname(o.path),
                  ].where((t) => t.isNotEmpty).join('\n'),
                  aoTocar: () => unawaited(widget.ler(o.path)),
                  fim: TextButton(
                    onPressed: () => unawaited(_a.esconder([o], true)),
                    child: Text(tr('Esconder')),
                  ),
                ),
            ],
          ),
        );
      },
      topo: tr(
        'Esconder tira a cópia da biblioteca do app. O arquivo continua na pasta.',
      ),
    );
  }

  static String _peso(int? bytes) => bytes == null
      ? ''
      : '${(bytes / (1024 * 1024)).toStringAsFixed(bytes < 10 << 20 ? 1 : 0)} MB';

  Widget _faltando(BuildContext context) {
    final faltas = [
      for (final e in _a.series.entries)
        if (faltando(e.value) case final n when n.isNotEmpty) (e.key, n),
    ];
    if (faltas.isEmpty) {
      return _Nada(
        tr('Nenhum buraco'),
        tr(
          'Todas as séries estão sem falhas entre a primeira e a última edição.',
        ),
      );
    }
    String faixas(List<int> n) =>
        emFaixas(n, (a, b) => tr('{0} a {1}', [a, b]));
    final total = faltas.fold(0, (s, f) => s + f.$2.length);
    return _lista(faltas.length + 1, (context, i) {
      if (i == 0) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                tr('{0} em {1}', [
                  contar(total, tr('edição'), tr('edições')),
                  contar(faltas.length, tr('série'), tr('séries')),
                ]),
                style: letra(16, 650),
              ),
              OutlinedButton(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(
                      text: [
                        for (final (nome, n) in faltas) '$nome: ${faixas(n)}',
                      ].join('\n'),
                    ),
                  );
                  if (context.mounted) _dizer(context, tr('Lista copiada'));
                },
                child: Text(tr('Copiar a lista')),
              ),
            ],
          ),
        );
      }
      final (nome, n) = faltas[i - 1];
      return _linha(titulo: nome, detalhe: faixas(n));
    });
  }
}

String _andamento(Acervo a, List<Obra> obras) {
  if (obras.isEmpty) return tr('Vazia');
  final lidas = obras.where((o) => a.progresso(o.path)?.lida ?? false).length;
  return tr('{0} de {1}', [
    lidas,
    contar(obras.length, tr('edição lida'), tr('edições lidas')),
  ]);
}

class TelaDaColecao extends StatelessWidget {
  const TelaDaColecao({
    super.key,
    required this.acervo,
    required this.ler,
    required this.id,
  });

  final Acervo acervo;
  final Ler ler;
  final String id;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Theme.of(context).colorScheme.surface,
    body: _Folha(
      child: ListenableBuilder(
        listenable: acervo,
        builder: (context, _) {
          final c = acervo.colecoes.where((c) => c.id == id).firstOrNull;
          // Apagada: a tela já está de saída.
          if (c == null) return const SizedBox.shrink();
          return _corpo(context, c);
        },
      ),
    ),
  );

  Widget _corpo(BuildContext context, Colecao c) {
    final cores = Theme.of(context).colorScheme;
    final obras = acervo.daColecao(c);
    final seguir = acervo.seguirNaColecao(c);
    final m = _margem(context);
    Future<void> escolher() async {
      final novas = await Navigator.of(context).push(
        MaterialPageRoute<List<Obra>>(
          builder: (_) => _Escolher(acervo, {...c.caminhos}),
        ),
      );
      if (novas != null) await acervo.porNaColecao(c.id, novas);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Cabeca(
          c.nome,
          acoes: [
            IconButton(
              tooltip: tr('Renomear a coleção'),
              onPressed: () async {
                final nome = await perguntarNome(
                  context,
                  titulo: tr('Renomear a coleção'),
                  rotulo: tr('Nome da coleção'),
                  confirmar: tr('Renomear'),
                  inicial: c.nome,
                );
                if (nome != null) await acervo.renomearColecao(c.id, nome);
              },
              icon: const IconeNovo(Glifo.editar),
            ),
            IconButton(
              tooltip: tr('Apagar a coleção'),
              onPressed: () {
                final mensagens = ScaffoldMessenger.maybeOf(context);
                unawaited(acervo.apagarColecao(c.id));
                Navigator.of(context).pop();
                mensagens?.showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    persist: false,
                    content: Text(tr('Coleção {0} apagada', [c.nome])),
                    action: SnackBarAction(
                      label: tr('Desfazer'),
                      onPressed: () => unawaited(acervo.devolverColecao(c)),
                    ),
                  ),
                );
              },
              icon: const IconeNovo(Glifo.tirar),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(m, 4, m, 16),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (seguir != null)
                FilledButton.icon(
                  onPressed: () => unawaited(ler(seguir.path, fila: obras)),
                  icon: const IconeNovo(Glifo.ler, ativo: true),
                  label: Text(tr('Ler {0}', [seguir.nome.titulo])),
                ),
              OutlinedButton.icon(
                onPressed: () => unawaited(escolher()),
                icon: const IconeNovo(Glifo.adicionar),
                label: Text(tr('Adicionar edições')),
              ),
              if (obras.isNotEmpty)
                Text(
                  _andamento(acervo, obras),
                  style: letra(14, 500).copyWith(color: cores.onSurfaceVariant),
                ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: cores.outlineVariant),
        Expanded(
          child: obras.isEmpty
              ? _Nada(
                  tr('Coleção vazia'),
                  tr(
                    'Adicione edições e arraste para deixar na ordem de leitura.',
                  ),
                )
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  padding: EdgeInsets.fromLTRB(m - 12, 8, m - 12, 40),
                  itemCount: obras.length,
                  onReorderItem: (de, para) =>
                      unawaited(acervo.moverNaColecao(c.id, de, para)),
                  itemBuilder: (context, i) => _item(context, c, obras, i),
                ),
        ),
      ],
    );
  }

  Widget _item(BuildContext context, Colecao c, List<Obra> obras, int i) {
    final cores = Theme.of(context).colorScheme;
    final o = obras[i];
    final lida = acervo.progresso(o.path)?.lida ?? false;
    return Material(
      key: ValueKey(o.path),
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => unawaited(ler(o.path, fila: obras)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              // Tocar e arrastar pela alça; a lista continua rolando.
              ReorderableDragStartListener(
                index: i,
                child: Semantics(
                  label: tr('Arrastar para mudar a ordem'),
                  child: SizedBox(
                    width: 48,
                    height: 72,
                    child: Icon(
                      Icons.drag_handle_rounded,
                      color: cores.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 34,
                child: Text(
                  '${i + 1}',
                  textAlign: TextAlign.center,
                  style: numeral(15).copyWith(color: cores.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: 8),
              _capinha(acervo, o),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.nome.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: letra(15.5, 650, altura: 1.25),
                    ),
                    Text(
                      lida
                          ? tr('Lida')
                          : acervo.emAndamento(o)
                          ? tr('Lendo')
                          : tr('Não lida'),
                      style: letra(13.5, 450).copyWith(
                        color: lida || acervo.emAndamento(o)
                            ? cores.primary
                            : cores.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: tr('Tirar da coleção'),
                onPressed: () => unawaited(acervo.tirarDaColecao(c.id, o)),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Escolha de edições, com busca; devolve na ordem em que foram marcadas.
class _Escolher extends StatefulWidget {
  const _Escolher(this.acervo, this.dentro);

  final Acervo acervo;
  final Set<String> dentro;

  @override
  State<_Escolher> createState() => _EscolherState();
}

class _EscolherState extends State<_Escolher> {
  final _busca = TextEditingController();
  final _marcadas = <Obra>[];

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palavras = _busca.text.toLowerCase().trim().split(RegExp(r'\s+'));
    final obras = [
      for (final edicoes in widget.acervo.series.values)
        for (final o in edicoes)
          if (!widget.dentro.contains(o.path) &&
              palavras.every(o.nome.titulo.toLowerCase().contains))
            o,
    ];
    final m = _margem(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: _Folha(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Cabeca(tr('Adicionar edições')),
            Padding(
              padding: EdgeInsets.fromLTRB(m, 4, m, 8),
              child: TextField(
                controller: _busca,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: tr('Buscar no acervo'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            Expanded(
              child: obras.isEmpty
                  ? _Nada(
                      tr('Nada encontrado'),
                      tr('Tente outro nome ou número.'),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.symmetric(horizontal: m - 12),
                      itemCount: obras.length,
                      itemBuilder: (context, i) {
                        final o = obras[i];
                        final ordem = _marcadas.indexOf(o);
                        return CheckboxListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                          ),
                          value: ordem >= 0,
                          onChanged: (_) => setState(
                            () => ordem >= 0
                                ? _marcadas.removeAt(ordem)
                                : _marcadas.add(o),
                          ),
                          secondary: _capinha(widget.acervo, o, largura: 34),
                          title: Text(o.nome.titulo, style: letra(15, 600)),
                        );
                      },
                    ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(m, 12, m, 12),
              child: Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _marcadas.isEmpty
                      ? null
                      : () => Navigator.of(context).pop(_marcadas),
                  child: Text(
                    _marcadas.isEmpty
                        ? tr('Marque o que entra')
                        : tr('Adicionar {0}', [
                            contar(
                              _marcadas.length,
                              tr('edição'),
                              tr('edições'),
                            ),
                          ]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// As coleções na tela da biblioteca, em qualquer tema.
class FaixaDeColecoes extends StatelessWidget {
  const FaixaDeColecoes(
    this.acervo, {
    super.key,
    required this.margem,
    required this.abrir,
  });

  final Acervo acervo;
  final double margem;
  final void Function(String id) abrir;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(margem, 10, margem, 4),
        child: Row(
          children: [
            for (final c in acervo.colecoes)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Material(
                  color: cores.surfaceContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: cores.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => abrir(c.id),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _capinha(
                          acervo,
                          acervo.seguirNaColecao(c),
                          largura: 40,
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 6, 16, 6),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.nome,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: letra(
                                    14.5,
                                    700,
                                  ).copyWith(color: cores.onSurface),
                                ),
                                Text(
                                  _andamento(acervo, acervo.daColecao(c)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: letra(
                                    13,
                                    450,
                                  ).copyWith(color: cores.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
