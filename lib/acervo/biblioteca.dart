/// Sentido de leitura: é o "tipo" escolhido para a biblioteca.
enum Direcao { ocidental, manga, webtoon }

/// Uma estante separada, com tipo e pastas próprias. Progresso e marcadores
/// continuam por caminho do arquivo e não dependem dela.
class Biblioteca {
  Biblioteca(this.id, this.nome, this.direcao, [List<String>? pastas])
    : pastas = pastas ?? [];

  /// Gerado uma vez; nunca o nome nem o caminho.
  final String id;
  String nome;
  Direcao direcao;
  List<String> pastas;

  Map<String, Object> toJson() => {
    'id': id,
    'nome': nome,
    'direcao': direcao.name,
    'pastas': pastas,
  };

  /// Tipo desconhecido (versão mais nova) vira HQ; o resto precisa estar certo.
  static Biblioteca fromJson(Map<String, dynamic> j) => Biblioteca(
    j['id'] as String,
    j['nome'] as String,
    Direcao.values.asNameMap()[j['direcao']] ?? Direcao.ocidental,
    [...(j['pastas'] as List).cast<String>()],
  );
}
