/// A arrumação feita à mão: coleções, séries renomeadas, edições corrigidas e
/// cópias escondidas. Mora só no app; os arquivos não são tocados.
library;

import 'dart:io';

import 'acervo.dart';
import 'nome.dart';

/// Uma lista de leitura com a ordem que a pessoa quis.
class Colecao {
  Colecao(this.id, this.nome, [List<String>? caminhos])
    : caminhos = caminhos ?? [];

  final String id;
  String nome;
  final List<String> caminhos;
}

class Organizacao {
  final colecoes = <Colecao>[];

  /// Nome achado nos arquivos, em minúsculas, para o nome escolhido. Duas
  /// séries com o mesmo destino viram uma.
  final series = <String, String>{};

  /// Edições corrigidas uma a uma, pelo caminho.
  final edicoes = <String, ({String serie, num? numero})>{};

  final escondidas = <String>{};

  bool get vazia =>
      colecoes.isEmpty &&
      series.isEmpty &&
      edicoes.isEmpty &&
      escondidas.isEmpty;

  static String _chave(String serie) => serie.trim().toLowerCase();

  /// A obra como a pessoa a arrumou. Sem arrumação, a própria.
  Obra arrumar(Obra o) {
    final certa = edicoes[o.path];
    if (certa != null) {
      return Obra(
        o.path,
        Nome(
          certa.serie,
          certa.numero,
          certa.numero == null ? o.nome.proprio ?? o.nome.titulo : null,
        ),
        o.modificado,
      );
    }
    final nova = series[_chave(o.nome.serie)];
    if (nova == null) return o;
    return Obra(
      o.path,
      Nome(nova, o.nome.numero, o.nome.proprio),
      o.modificado,
    );
  }

  /// [de] são os nomes achados nos arquivos ou já escolhidos antes.
  void renomear(Iterable<String> de, String para) {
    final alvo = para.trim();
    if (alvo.isEmpty) return;
    for (final nome in de) {
      final chave = _chave(nome);
      for (final k in series.keys.toList()) {
        if (_chave(series[k]!) == chave) _trocar(k, alvo);
      }
      _trocar(chave, alvo);
      for (final e in edicoes.entries.toList()) {
        if (_chave(e.value.serie) == chave) {
          edicoes[e.key] = (serie: alvo, numero: e.value.numero);
        }
      }
    }
  }

  void _trocar(String chave, String alvo) {
    // Igual ao do arquivo, não precisa de regra; só muda maiúscula, precisa.
    series[chave] = alvo;
  }

  /// Volta aos nomes dos arquivos tudo o que hoje aparece como [nome].
  void desfazerNome(String nome) {
    final chave = _chave(nome);
    series.removeWhere((_, para) => _chave(para) == chave);
    edicoes.removeWhere((_, e) => _chave(e.serie) == chave);
  }

  bool renomeada(String nome) {
    final chave = _chave(nome);
    return series.values.any((v) => _chave(v) == chave) ||
        edicoes.values.any((e) => _chave(e.serie) == chave);
  }

  Map<String, Object> toJson() => {
    'colecoes': [
      for (final c in colecoes)
        {'id': c.id, 'nome': c.nome, 'caminhos': c.caminhos},
    ],
    'series': series,
    'edicoes': {
      for (final e in edicoes.entries) e.key: [e.value.serie, e.value.numero],
    },
    'escondidas': escondidas.toList(),
  };

  /// Um pedaço estragado não leva os outros junto.
  void ler(Object? j) {
    if (j is! Map) return;
    final c = j['colecoes'];
    for (final item in c is List ? c : const <Object?>[]) {
      if (item is! Map || item['id'] is! String || item['nome'] is! String) {
        continue;
      }
      final caminhos = item['caminhos'];
      colecoes.add(
        Colecao(item['id'] as String, item['nome'] as String, [
          if (caminhos is List) ...caminhos.whereType<String>(),
        ]),
      );
    }
    final s = j['series'];
    if (s is Map) {
      for (final e in s.entries) {
        if (e.value is String) series['${e.key}'] = e.value as String;
      }
    }
    final ed = j['edicoes'];
    if (ed is Map) {
      for (final e in ed.entries) {
        final v = e.value;
        if (v is! List || v.length != 2 || v[0] is! String) continue;
        final n = v[1];
        edicoes['${e.key}'] = (
          serie: v[0] as String,
          numero: n is num ? n : null,
        );
      }
    }
    final es = j['escondidas'];
    if (es is List) escondidas.addAll(es.whereType<String>());
  }
}

/// Edições com a mesma série e o mesmo número (ou o mesmo título).
List<List<Obra>> repetidas(Map<String, List<Obra>> series) {
  final saida = <List<Obra>>[];
  for (final edicoes in series.values) {
    final iguais = <String, List<Obra>>{};
    for (final o in edicoes) {
      (iguais['${o.nome.numero ?? o.nome.titulo.toLowerCase()}'] ??= []).add(o);
    }
    saida.addAll(iguais.values.where((g) => g.length > 1));
  }
  return saida;
}

/// Os números inteiros que faltam entre a primeira e a última edição.
List<int> faltando(List<Obra> edicoes) {
  final tem = {
    for (final o in edicoes)
      if (o.nome.numero case final num n) n.floor(),
  };
  if (tem.length < 2) return const [];
  final ordem = tem.toList()..sort();
  // Um ano no lugar do número abriria um buraco de milhares.
  if (ordem.last - ordem.first > tem.length * 10 + 20) return const [];
  return [
    for (var n = ordem.first + 1; n < ordem.last; n++)
      if (!tem.contains(n)) n,
  ];
}

/// "3, 5 a 8, 12".
String emFaixas(List<int> numeros, String Function(int, int) faixa) {
  final partes = <String>[];
  for (var i = 0; i < numeros.length;) {
    var j = i;
    while (j + 1 < numeros.length && numeros[j + 1] == numeros[j] + 1) {
      j++;
    }
    if (j - i >= 2) {
      partes.add(faixa(numeros[i], numeros[j]));
    } else {
      for (var k = i; k <= j; k++) {
        partes.add('${numeros[k]}');
      }
    }
    i = j + 1;
  }
  return partes.join(', ');
}

/// Tamanho no disco; nulo quando é pasta ou sumiu.
int? tamanhoDe(Obra o) {
  final s = FileStat.statSync(o.path);
  return s.type == FileSystemEntityType.file ? s.size : null;
}
