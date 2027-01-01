/// O que todo estilo recebe: os dados, a navegação e as funções do app.
/// Quem implementa é o estado de [Inicio]; o estilo só desenha.
library;

import 'package:material_ui/material_ui.dart';

import '../acervo/acervo.dart';
import '../aparencia.dart';
import '../biblioteca/enfeites.dart' show NaPrateleira;
import '../biblioteca/icones_novos.dart';
import 'textos.dart';

/// As telas do app. [ajustes] (Configurações) é tela cheia só nos estilos que
/// a têm; no Frames o painel abre ao lado.
enum Secao { lendo, biblioteca, estante, recentes, ajustes }

enum Filtro {
  todas('Todas'),
  lendo('Lendo'),
  naoLidas('Não lidas'),
  lidas('Lidas'),
  favoritas('Favoritas');

  const Filtro(this._nome);
  final String _nome;
  String get nome => tr(_nome);
}

enum Ordem {
  nome('Nome', 'Número'),
  adicionadas('Adicionadas por último', 'Adicionadas por último'),
  lidas('Lidas por último', 'Lidas por último');

  const Ordem(this._naBiblioteca, this._naSerie);
  final String _naBiblioteca;
  final String _naSerie;
  String get naBiblioteca => tr(_naBiblioteca);
  String get naSerie => tr(_naSerie);
}

/// Uma linha de menu ou de folha. Cada estilo desenha do seu jeito.
class Acao {
  const Acao(
    this.glifo,
    this.nome,
    this.fazer, {
    this.detalhe,
    this.matiz,
    this.perigo = false,
    this.marcada = false,
  });

  final Glifo glifo;
  final String nome;
  final String? detalhe;
  final VoidCallback fazer;

  /// Cor do círculo do ícone, em graus.
  final double? matiz;

  /// Tira ou remove alguma coisa.
  final bool perigo;

  /// A escolha atual, em listas de opções.
  final bool marcada;
}

/// Como cada tipo de biblioteca aparece na tela.
extension TipoDaBiblioteca on Direcao {
  String get nome => switch (this) {
    Direcao.ocidental => tr('HQ'),
    Direcao.manga => tr('Mangá'),
    Direcao.webtoon => tr('Webtoon'),
  };

  String get sentido => switch (this) {
    Direcao.ocidental => tr('Da esquerda para a direita'),
    Direcao.manga => tr('Da direita para a esquerda'),
    Direcao.webtoon => tr('Rolagem vertical'),
  };

  Glifo get glifo => switch (this) {
    Direcao.ocidental => Glifo.hq,
    Direcao.manga => Glifo.manga,
    Direcao.webtoon => Glifo.webtoon,
  };

  double get matiz => switch (this) {
    Direcao.ocidental => 212,
    Direcao.manga => 8,
    Direcao.webtoon => 150,
  };
}

/// O que a biblioteca mostra com a busca, o filtro e a ordem atuais.
class Achados {
  const Achados(this.series, this.soltas, {required this.semFiltro});

  /// Séries (nome e edições).
  final List<MapEntry<String, List<Obra>>> series;

  /// Edições soltas, para a segunda grade.
  final List<Obra> soltas;

  /// Sem busca nem filtro.
  final bool semFiltro;

  bool get vazio => series.isEmpty && soltas.isEmpty;
}

abstract class Controle {
  Acervo get acervo;
  Aparencia get aparencia;

  // Onde o app está.
  Secao get secao;
  String? get serie;
  TextEditingController get busca;
  FocusNode get focoDaBusca;
  Filtro get filtro;
  Ordem get ordem;

  // Dados da biblioteca escolhida.
  List<Obra> get obras;
  Map<String, List<Obra>> get series;

  // Navegação.
  void ir(Secao secao, {String? serie});
  void voltar();

  /// Troca de biblioteca sem sair da aba; nulo é "Tudo".
  void trocar(String? id);

  /// Leva à biblioteca e foca o campo de busca.
  void buscar();
  void limparBusca();
  void filtrar(Filtro filtro);
  void ordenarPor(Ordem ordem);

  // Funções.
  Future<void> ler(String path);
  Future<void> abrirArquivo();

  /// A tela de organizar, ou uma coleção aberta.
  void organizar([String? colecao]);
  Future<void> adicionarPasta([String? biblioteca]);
  Future<void> primeiraPasta(Direcao tipo);
  void marcar(List<Obra> obras, bool lida);

  /// Criar (nulo) ou editar uma biblioteca.
  Future<void> editarBiblioteca(Biblioteca? biblioteca);

  // Perguntas sobre os dados.
  bool lida(Obra obra);

  /// Onde a série continua.
  Obra continuar(List<Obra> edicoes);

  /// A edição seguinte de cada série já começada.
  List<Obra> aSeguir();

  /// A que está sendo lida; sem nenhuma, a primeira não lida.
  Obra get destaque;
  String nomeDaSerie(Obra obra);
  Achados achar();

  /// As edições da série que passam no filtro, na ordem escolhida.
  List<Obra> daSerie(List<Obra> edicoes);

  /// A série por número, com as vagas do que falta no acervo.
  List<NaPrateleira> comFaltas(String serie, List<Obra> edicoes);

  // Listas de ações, para menus e folhas.
  List<Acao> acoesDaEdicao(Obra obra, {bool verSerie = true});
  List<Acao> acoesDaSerie(String nome, List<Obra> edicoes);
  List<Acao> acoesDaBiblioteca(Biblioteca biblioteca);
  List<Acao> acoesDePastas();
  List<Acao> acoesDeOrdem({required bool naSerie});
}
