/// O que a pessoa leu em cada dia, e as conquistas que saem daí. Só números:
/// nada sai do aparelho.
library;

import 'acervo.dart';

/// Páginas viradas e edições terminadas num dia.
typedef Dia = ({int paginas, int edicoes});

class Diario {
  final _dias = <String, Dia>{};

  /// Até onde cada quadrinho já foi contado: ir e voltar não conta de novo.
  final _ate = <String, int>{};

  /// Salto maior que isto é busca na régua, não leitura.
  static const _passo = 3;

  static String chave(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Meia-noite do dia, sem tropeçar no horário de verão.
  static DateTime _antes(DateTime d, [int dias = 1]) =>
      DateTime(d.year, d.month, d.day - dias);

  Dia dia(DateTime d) => _dias[chave(d)] ?? (paginas: 0, edicoes: 0);

  int get paginas => _dias.values.fold(0, (s, d) => s + d.paginas);
  int get maisEdicoesNumDia =>
      _dias.values.fold(0, (m, d) => d.edicoes > m ? d.edicoes : m);

  /// Verdadeiro quando contou alguma coisa.
  bool anotar(
    String path, {
    required int? de,
    required int para,
    required bool terminou,
    DateTime? agora,
  }) {
    final hoje = agora ?? DateTime.now();
    // Voltar ao começo é releitura: conta do zero.
    if (para == 0) _ate.remove(path);
    final ate = _ate[path] ?? de ?? para;
    var novas = para - (de ?? para);
    if (novas > _passo || para <= ate) novas = 0;
    if (novas > para - ate) novas = para - ate;
    if (para > ate || !_ate.containsKey(path)) {
      _ate[path] = para > ate ? para : ate;
    }
    if (novas <= 0 && !terminou) return false;
    final d = dia(hoje);
    _dias[chave(hoje)] = (
      paginas: d.paginas + (novas > 0 ? novas : 0),
      edicoes: d.edicoes + (terminou ? 1 : 0),
    );
    return true;
  }

  /// Dias seguidos até hoje. Hoje ainda sem leitura não quebra a sequência.
  int sequencia([DateTime? agora]) {
    var d = agora ?? DateTime.now();
    if (!_leu(d)) d = _antes(d);
    var n = 0;
    while (_leu(d)) {
      n++;
      d = _antes(d);
    }
    return n;
  }

  bool _leu(DateTime d) => _dias.containsKey(chave(d));

  int get maiorSequencia {
    var maior = 0;
    for (final k in _dias.keys) {
      final d = DateTime.tryParse(k);
      // Só conta a partir do fim de cada sequência.
      if (d == null || _leu(DateTime(d.year, d.month, d.day + 1))) continue;
      final n = sequencia(d);
      if (n > maior) maior = n;
    }
    return maior;
  }

  Map<String, Object> toJson() => {
    for (final e in _dias.entries) e.key: [e.value.paginas, e.value.edicoes],
  };

  /// Um dia estragado não leva os outros junto.
  void ler(Object? j) {
    if (j is! Map) return;
    for (final e in j.entries) {
      final v = e.value;
      if (DateTime.tryParse('${e.key}') == null ||
          v is! List ||
          v.length != 2 ||
          v.any((n) => n is! int || n < 0)) {
        continue;
      }
      final antes = _dias['${e.key}'];
      // O que foi lido enquanto o disco respondia soma com o guardado.
      _dias['${e.key}'] = (
        paginas: (v[0] as int) + (antes?.paginas ?? 0),
        edicoes: (v[1] as int) + (antes?.edicoes ?? 0),
      );
    }
  }
}

/// Uma meta; [feito] passa de [meta] quando já foi ganha há tempo.
class Conquista {
  const Conquista(this.nome, this.frase, this.feito, this.meta);

  /// Em português, para traduzir na hora de mostrar.
  final String nome;
  final String frase;
  final int feito;
  final int meta;

  bool get ganha => feito >= meta;
}

List<Conquista> conquistas(Acervo a) {
  final d = a.diario;
  bool lida(Obra o) => a.progresso(o.path)?.lida ?? false;
  final lidas = a.obras.where(lida).length;
  var series = 0;
  for (final e in a.series.values) {
    if (e.length >= 3 && e.every(lida)) series++;
  }
  final tipos = {
    for (final o in a.obras)
      if (lida(o)) a.direcaoDe(o.path),
  }.length;
  return [
    Conquista('Primeira edição', 'Termine um quadrinho.', lidas, 1),
    Conquista('Pilha vencida', 'Termine 10 quadrinhos.', lidas, 10),
    Conquista('Caixa longa', 'Termine 100 quadrinhos.', lidas, 100),
    Conquista(
      'Série completa',
      'Leia todas as edições de uma série com três ou mais.',
      series,
      1,
    ),
    Conquista('Mil páginas', 'Vire 1000 páginas.', d.paginas, 1000),
    Conquista('Dez mil páginas', 'Vire 10000 páginas.', d.paginas, 10000),
    Conquista('Semana cheia', 'Leia sete dias seguidos.', d.maiorSequencia, 7),
    Conquista('Mês cheio', 'Leia trinta dias seguidos.', d.maiorSequencia, 30),
    Conquista(
      'Maratona',
      'Termine cinco quadrinhos no mesmo dia.',
      d.maisEdicoesNumDia,
      5,
    ),
    Conquista(
      'Três mundos',
      'Termine uma HQ, um mangá e um webtoon.',
      tipos,
      3,
    ),
  ];
}
