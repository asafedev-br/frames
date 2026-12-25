import 'package:flutter/foundation.dart';

import 'traducoes.dart';

/// Idiomas da interface; 'sistema' segue o do aparelho.
const idiomas = <(String, String)>[
  ('sistema', 'Do sistema'),
  ('pt', 'Português'),
  ('en', 'English'),
  ('es', 'Español'),
];

/// O idioma em uso: 'pt', 'en' ou 'es'.
String idiomaAtual = 'pt';

/// Os testes fixam o idioma do aparelho aqui.
@visibleForTesting
String? idiomaDoAparelhoNoTeste;

/// Aplica a escolha guardada. Sem idioma conhecido no aparelho, vale o inglês.
void usarIdioma(String escolha) {
  const conhecidos = {'pt', 'en', 'es'};
  if (conhecidos.contains(escolha)) {
    idiomaAtual = escolha;
    return;
  }
  idiomaAtual =
      idiomaDoAparelhoNoTeste ??
      PlatformDispatcher.instance.locales
          .map((l) => l.languageCode)
          .firstWhere(conhecidos.contains, orElse: () => 'en');
}

/// A frase em português, no idioma em uso, com `{0}`, `{1}` preenchidos.
String tr(String pt, [List<Object?> partes = const []]) {
  final t = traducoes[pt];
  // O que vem depois de '|' só separa sentidos diferentes da mesma palavra.
  final frase = switch (idiomaAtual) {
    'en' when t != null => t.$1,
    'es' when t != null => t.$2,
    _ => pt.split('|').first,
  };
  if (partes.isEmpty) return frase;
  return frase.replaceAllMapped(
    RegExp(r'\{(\d)\}'),
    (m) => '${partes[int.parse(m[1]!)]}',
  );
}

/// Singular ou plural (nos três idiomas, só o 1 é singular).
String trn(
  int n,
  String um,
  String varios, [
  List<Object?> partes = const [],
]) => tr(n == 1 ? um : varios, partes);

/// Motivos de arquivo que não abre nascem em português, às vezes fora do
/// isolate principal: a tradução acontece na hora de mostrar.
String trMotivo(String motivo) {
  final pagina = RegExp(r'^página (\d+) danificada').firstMatch(motivo);
  if (pagina != null) return tr('página {0} danificada', [pagina[1]]);
  final detalhe = motivo.indexOf(' (');
  if (traducoes.containsKey(motivo) || detalhe < 0) return tr(motivo);
  return '${tr(motivo.substring(0, detalhe))}${motivo.substring(detalhe)}';
}

/// Frases repetidas em vários temas.
abstract final class Textos {
  static String get configuracoes => tr('Configurações');
  static String get aparencia => tr('Aparência');
  static String get tema => tr('Tema');
  static String get temaFrase =>
      tr('Muda o desenho de tudo: menus, telas e gestos.');
  static String get claroEscuro => tr('Claro ou escuro');
  static String get corDeDestaque => tr('Cor de destaque');
  static String get corFrase =>
      tr('Botões, barra de progresso e item selecionado.');
  static String get corDoTema => tr('Cor do tema');
  static String get corDoSistema => tr('Cor do sistema');
  static String get bibliotecas => tr('Bibliotecas');
  static String get capasELeitura => tr('Capas e leitura');
  static String get perfil => tr('Perfil');
  static String get seuNome => tr('Seu nome');
  static String get escolherFoto => tr('Escolher foto');
  static String get trocarFoto => tr('Trocar foto');
  static String get removerFoto => tr('Remover foto');
  static String get fotoFalhou => tr('Não deu para usar a foto');
  static String get imagens => tr('Imagens');
  static String get inicio => tr('Início');
  static String get biblioteca => tr('Biblioteca');
  static String get buscar => tr('Buscar');
  static String get continuar => tr('Continuar');
  static String get continuarLendo => tr('Continuar lendo');
  static String get naSequencia => tr('Na sequência');
  static String get aSeguir => tr('A seguir');
  static String get suasSeries => tr('Suas séries');
  static String get series => tr('Séries');
  static String get emAndamento => tr('Também em andamento');
  static String get todasAsEdicoes => tr('Todas as edições');
  static String get edicoes => tr('Edições');
  static String get tudo => tr('Tudo');
  static String get novaBiblioteca => tr('Nova biblioteca');
  static String get adicionarPasta => tr('Adicionar pasta');
  static String get abrirArquivo => tr('Abrir um arquivo');
  static String get pastasEArquivos => tr('Pastas e arquivos');
  static String get procurarDeNovo => tr('Procurar de novo');
  static String get apoiar => tr('Apoiar o Frames');
  static String get cancelar => tr('Cancelar');
  static String get ordenar => tr('Ordenar');
  static String get maisOpcoes => tr('Mais opções');
  static String get semQuadrinhos => tr('Sua estante começa numa pasta');
  static String get semQuadrinhosFrase => tr(
    'Arraste arquivos ou pastas para cá, ou escolha onde estão seus quadrinhos. Nada é copiado nem alterado.',
  );
  static String get semQuadrinhosNoToque => tr(
    'Escolha a pasta onde estão seus quadrinhos. Nada é copiado nem alterado.',
  );
  static String get oQueGuardar => tr('O que você vai guardar');
}
