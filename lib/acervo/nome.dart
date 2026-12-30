/// Série e número deduzidos do nome do arquivo.
class Nome {
  const Nome(this.serie, this.numero, [this.proprio]);

  final String serie;
  final num? numero; // 1.1 existe: são as edições "ponto um"

  /// Nome do arquivo sem número, quando a série veio da pasta: sem ele as
  /// edições ficariam todas com o mesmo título.
  final String? proprio;

  String get titulo => numero == null ? proprio ?? serie : '$serie $numero';

  /// Uma pasta é uma série. Vale quando os nomes dos arquivos discordam; na
  /// pasta escolhida como biblioteca, só quando quase cada arquivo viraria uma
  /// série, a maioria começa pela mesma palavra e não há subpastas (senão são
  /// quadrinhos diferentes guardados juntos).
  static List<Nome> juntar(
    List<Nome> nomes,
    String pasta, {
    required bool raiz,
    required bool temSubpastas,
  }) {
    final series = {for (final n in nomes) n.serie.toLowerCase()}.length;
    if (series < 2) return nomes;
    if (raiz &&
        (temSubpastas || series * 2 <= nomes.length || !_parentes(nomes))) {
      return nomes;
    }
    return [
      for (final n in nomes)
        Nome(pasta, n.numero, n.numero == null ? n.titulo : null),
    ];
  }

  static final _idioma = RegExp(
    r'(?<=[\)\]])\s*[-_]?\s*(PT[-_ ]?BR|PTBR)\s*$',
    caseSensitive: false,
  );
  static final _marcasNoFim = RegExp(r'(\s*(\([^()]*\)|\[[^\[\]]*\]))+\s*$');
  static final _numero = RegExp(
    r'^(.*?)(?:^|[\s_\-])(?:#|v(?:ol)?\.?\s*|n[º°o]\.?\s*)?(\d{1,4}(?:\.\d{1,2})?)'
    r'(?:\s*(?:de|of)\s*\d+)?$',
    caseSensitive: false,
  );

  // "01 - Título" e "02 Título" são ordem de leitura, não parte do nome.
  // Sem zero à esquerda nem traço, o número fica ("100 Balas").
  static final _ordem = RegExp(
    r'^(?:0\d{0,2}\s*[\-.)]?|\d{1,3}\s*[\-)])\s+(?=.*[^\W\d_])'
    r'|^0\d{0,2}[\-)]\s*(?=.*[^\W\d_])',
  );

  static final _prefixo = RegExp(r'^(\d{1,3})\s+(?=\D*[^\W\d_])');

  /// "Capítulo 05" não diz de que quadrinho é: quem diz é a pasta. "c" e "v"
  /// só contam colados a um número, para "V de Vingança" continuar inteiro.
  static const _palavrasGenericas =
      r'(?:cap[ií]tulo|cap\.?|chapter|chap\.?|ch\.?|c(?=\.?\s*\d)|parte|part|'
      r'edição|issue|epis[oó]dio|episode|ep\.?|volume|vol\.?|v(?=\.?\s*\d)|tome)';

  static final _generico = RegExp(
    '^$_palavrasGenericas(?:\$|\\.?\\s*\\d)',
    caseSensitive: false,
  );

  /// Pasta "Volume 2" não dá nome a nada: vale a de cima.
  static final _pastaGenerica = RegExp(
    '^$_palavrasGenericas\\.?\\s*\\d{1,4}(?:\\.\\d{1,2})?\$',
    caseSensitive: false,
  );

  static final _extensaoRepetida = RegExp(
    r'\.(cbz|cbr|cb7|cbt|zip|rar|pdf|epub)$',
    caseSensitive: false,
  );

  // "2018", "Anuais" e "1 a 50" só fazem sentido junto da pasta de cima.
  static final _pastaVaga = RegExp(
    r'^(?:\(?(?:19\d\d|20[0-4]\d)\)?|anuais|anual|especiais|extras|'
    r'\d{1,3}(?:\s*a\s*\d{1,4})?)$',
    caseSensitive: false,
  );

  /// Nome que uma pasta empresta aos arquivos dela.
  static String daPasta(String pasta, String acima) {
    if (acima.isEmpty) return pasta;
    if (_pastaGenerica.hasMatch(pasta)) return acima;
    return _pastaVaga.hasMatch(pasta) ? '$acima $pasta' : pasta;
  }

  /// Numa pasta em que os arquivos começam por vários números diferentes,
  /// esses números são ordem de leitura. "100 Balas 1, 2, 3" repete o mesmo.
  static bool pastaOrdenada(Iterable<String> arquivos) =>
      {for (final a in arquivos) ?_prefixo.firstMatch(a)?[1]}.length >= 3;

  /// [arquivo] vem sem extensão; [pasta] vale quando o nome é só o número.
  static Nome de(String arquivo, {String pasta = '', bool ordenada = false}) {
    // O que vem entre parênteses no fim é ano, grupo de scan e afins.
    var limpo = arquivo
        // O idioma no fim esconderia o ano e o grupo que vêm antes.
        .replaceFirst(_idioma, '')
        .replaceFirst(_marcasNoFim, '')
        .replaceFirst(_extensaoRepetida, '')
        .trim();
    if (limpo.isEmpty) limpo = arquivo;
    if (!limpo.contains(' ')) {
      // O ponto entre dígitos é de "001.1" e fica.
      limpo = limpo.replaceAll(RegExp(r'_+|(?<!\d)\.+|\.+(?!\d)'), ' ').trim();
    }
    limpo = limpo.replaceAll(RegExp(r'\s{2,}'), ' ').replaceFirst(_ordem, '');
    if (ordenada) limpo = limpo.replaceFirst(_prefixo, '');
    final achado = _numero.firstMatch(limpo);
    if (pasta.isNotEmpty && _generico.hasMatch(limpo)) {
      final n =
          achado?[2] ?? RegExp(r'\d{1,4}(?:\.\d{1,2})?').firstMatch(limpo)?[0];
      return Nome(pasta, n == null ? null : _valor(n));
    }
    if (achado == null) return Nome(limpo, null);
    var serie = achado[1]!.replaceAll(RegExp(r'[\s_\-#]+$'), '').trim();
    if (serie.isEmpty) serie = pasta.isEmpty ? limpo : pasta;
    return Nome(serie, _valor(achado[2]!));
  }

  static final _palavra = RegExp(r'^\p{L}+', unicode: true);

  static bool _parentes(List<Nome> nomes) {
    if (nomes.length < 3) return false;
    final vezes = <String, int>{};
    for (final n in nomes) {
      final palavra = _palavra.firstMatch(n.serie.toLowerCase())?[0];
      if (palavra != null) vezes[palavra] = (vezes[palavra] ?? 0) + 1;
    }
    return vezes.values.any((v) => v * 2 > nomes.length);
  }

  static num _valor(String texto) {
    final n = double.parse(texto);
    return n == n.roundToDouble() ? n.toInt() : n;
  }
}
