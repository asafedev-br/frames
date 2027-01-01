/// Sua leitura: o que foi lido em cada dia e as conquistas. Os dias são pontos
/// de retícula, como os da impressão dos gibis: quanto mais páginas, maior o
/// ponto.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../acervo/acervo.dart';
import '../acervo/diario.dart';
import '../estilos/comum.dart' show contar;
import '../estilos/textos.dart';
import '../tema.dart';
import 'icones.dart';
import 'icones_novos.dart';

Future<void> abrirSuaLeitura(BuildContext context, Acervo acervo) =>
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => SuaLeitura(acervo: acervo)));

class SuaLeitura extends StatelessWidget {
  const SuaLeitura({super.key, required this.acervo, this.hoje});

  final Acervo acervo;

  /// Para os testes.
  final DateTime? hoje;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final largura = MediaQuery.sizeOf(context).width;
    final margem = largura >= 800 ? 40.0 : 20.0;
    return Scaffold(
      backgroundColor: cores.surface,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: acervo,
          builder: (context, _) {
            final d = acervo.diario;
            final dia = hoje ?? DateTime.now();
            final seguidos = d.sequencia(dia);
            final metas = conquistas(acervo);
            final ganhas = metas.where((m) => m.ganha).length;
            Widget titulo(String nome, [String? lado]) => Padding(
              padding: const EdgeInsets.only(top: 36, bottom: 14),
              child: Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  Semantics(
                    header: true,
                    child: Text(nome, style: letra(20, 750)),
                  ),
                  if (lado != null)
                    Text(
                      lado,
                      style: letra(
                        14,
                        500,
                      ).copyWith(color: cores.onSurfaceVariant),
                    ),
                ],
              ),
            );
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(margem, 8, margem, 48),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: tr('Voltar'),
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icone(Desenho.voltar),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tr('Sua leitura'),
                              style: letra(28, 800, altura: 1.1),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        d.paginas == 0
                            ? tr(
                                'Os dias de leitura aparecem aqui a partir de agora.',
                              )
                            : tr('{0} até agora.', [
                                contar(d.paginas, tr('página'), tr('páginas')),
                              ]),
                        style: letra(18, 600, altura: 1.35),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        switch (seguidos) {
                          0 => tr('Leia hoje para começar uma sequência.'),
                          1 => tr('Um dia seguido. Amanhã continua.'),
                          _ => tr(
                            '{0} dias seguidos lendo. A maior sequência foi de {1}.',
                            [seguidos, math.max(seguidos, d.maiorSequencia)],
                          ),
                        },
                        style: letra(
                          15,
                          450,
                          altura: 1.45,
                        ).copyWith(color: cores.onSurfaceVariant),
                      ),
                      titulo(tr('Dia a dia')),
                      _Calendario(d, dia),
                      titulo(
                        tr('Conquistas'),
                        tr('{0} de {1}', [ganhas, metas.length]),
                      ),
                      LayoutBuilder(
                        builder: (context, caixa) {
                          final colunas = caixa.maxWidth >= 640 ? 2 : 1;
                          final l =
                              (caixa.maxWidth - 32 * (colunas - 1)) / colunas;
                          return Wrap(
                            spacing: 32,
                            children: [
                              for (final m in metas)
                                SizedBox(
                                  width: l.floorToDouble(),
                                  child: _Meta(m),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      Text(
                        tr('Tudo isto fica só neste aparelho.'),
                        style: letra(
                          13,
                          450,
                        ).copyWith(color: cores.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.meta);

  final Conquista meta;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final m = meta;
    final feito = math.min(m.feito, m.meta);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: IconeNovo(
                Glifo.estrela,
                ativo: m.ganha,
                cor: m.ganha ? cores.primary : cores.outline,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(m.nome), style: letra(16, 700)),
                  const SizedBox(height: 2),
                  Text(
                    tr(m.frase),
                    style: letra(
                      14,
                      450,
                      altura: 1.4,
                    ).copyWith(color: cores.onSurfaceVariant),
                  ),
                  if (!m.ganha && m.meta > 1) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: feito / m.meta,
                        minHeight: 4,
                        color: cores.primary,
                        backgroundColor: cores.outlineVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('{0} de {1}', [feito, m.meta]),
                      style: letra(
                        13,
                        500,
                      ).copyWith(color: cores.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _meses = [
  'jan', 'fev', 'mar', 'abr', 'mai', 'jun', //
  'jul', 'ago', 'set', 'out', 'nov', 'dez',
];

/// Uma coluna por semana, da mais antiga à atual; passar o mouse ou tocar diz o
/// que foi lido no dia.
class _Calendario extends StatefulWidget {
  const _Calendario(this.diario, this.hoje);

  final Diario diario;
  final DateTime hoje;

  @override
  State<_Calendario> createState() => _CalendarioState();
}

class _CalendarioState extends State<_Calendario> {
  static const _passo = 18.0;
  static const _topo = 22.0;

  DateTime? _dia;

  String _frase(DateTime d) {
    final lido = widget.diario.dia(d);
    final quando = '${d.day} ${tr(_meses[d.month - 1])} ${d.year}';
    final partes = [
      if (lido.paginas > 0) contar(lido.paginas, tr('página'), tr('páginas')),
      if (lido.edicoes > 0)
        contar(lido.edicoes, tr('edição terminada'), tr('edições terminadas')),
    ];
    return '$quando: ${partes.isEmpty ? tr('sem leitura') : partes.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final hoje = widget.hoje;
    return LayoutBuilder(
      builder: (context, caixa) {
        final semanas = (caixa.maxWidth / _passo).floor().clamp(4, 53);
        final passo = caixa.maxWidth / semanas;
        final inicio = DateTime(
          hoje.year,
          hoje.month,
          hoje.day - (hoje.weekday - 1) - (semanas - 1) * 7,
        );
        DateTime? em(Offset p) {
          final s = (p.dx / passo).floor(),
              l = ((p.dy - _topo) / passo).floor();
          if (s < 0 || s >= semanas || l < 0 || l > 6) return null;
          final d = DateTime(inicio.year, inicio.month, inicio.day + s * 7 + l);
          return d.isAfter(hoje) ? null : d;
        }

        void olhar(Offset p) {
          final d = em(p);
          if (d != _dia) setState(() => _dia = d);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: tr('Leitura por dia'),
              child: MouseRegion(
                onHover: (e) => olhar(e.localPosition),
                onExit: (_) => setState(() => _dia = null),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (e) => olhar(e.localPosition),
                  child: CustomPaint(
                    size: Size(caixa.maxWidth, _topo + passo * 7),
                    painter: _Reticula(
                      diario: widget.diario,
                      inicio: inicio,
                      hoje: hoje,
                      semanas: semanas,
                      escolhido: _dia,
                      cheio: cores.primary,
                      vazio: cores.outlineVariant,
                      texto: cores.onSurfaceVariant,
                      meses: [for (final m in _meses) tr(m)],
                      paginas: widget.diario.paginas,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                _frase(_dia ?? hoje),
                style: letra(14, 550).copyWith(color: cores.onSurface),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Reticula extends CustomPainter {
  _Reticula({
    required this.diario,
    required this.inicio,
    required this.hoje,
    required this.semanas,
    required this.escolhido,
    required this.cheio,
    required this.vazio,
    required this.texto,
    required this.meses,
    required this.paginas,
  });

  final Diario diario;
  final DateTime inicio;
  final DateTime hoje;
  final int semanas;
  final DateTime? escolhido;
  final Color cheio;
  final Color vazio;
  final Color texto;
  final List<String> meses;
  final int paginas;

  @override
  void paint(Canvas canvas, Size size) {
    final passo = size.width / semanas;
    final topo = size.height - passo * 7;
    final lido = Paint()..color = cheio;
    final nada = Paint()..color = vazio;
    var mes = -1;
    var livre = 0.0;
    for (var s = 0; s < semanas; s++) {
      for (var l = 0; l < 7; l++) {
        final d = DateTime(inicio.year, inicio.month, inicio.day + s * 7 + l);
        if (d.isAfter(hoje)) return;
        final centro = Offset((s + .5) * passo, topo + (l + .5) * passo);
        if (l == 0 && d.month != mes) {
          // O nome do mês na primeira semana dele, se couber.
          if ((mes != -1 || d.day < 15) && s * passo >= livre) {
            final t = TextPainter(
              text: TextSpan(
                text: meses[d.month - 1],
                style: letra(12, 550).copyWith(color: texto),
              ),
              textDirection: TextDirection.ltr,
            )..layout();
            if (s * passo + t.width <= size.width) {
              t.paint(canvas, Offset(s * passo, 0));
              livre = s * passo + t.width + 8;
            }
            t.dispose();
          }
          mes = d.month;
        }
        final v = diario.dia(d);
        // Trinta páginas já são um gibi inteiro: ponto cheio.
        final quanto = math.min(
          1.0,
          math.max(v.paginas / 30, v.edicoes > 0 ? .5 : 0),
        );
        v.paginas == 0 && v.edicoes == 0
            ? canvas.drawCircle(centro, passo * .11, nada)
            : canvas.drawCircle(centro, passo * (.2 + .27 * quanto), lido);
        if (d == escolhido) {
          canvas.drawCircle(
            centro,
            passo * .48,
            Paint()
              ..color = texto
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Reticula a) =>
      a.paginas != paginas ||
      a.escolhido != escolhido ||
      a.semanas != semanas ||
      a.hoje.day != hoje.day ||
      a.cheio != cheio ||
      a.vazio != vazio;
}
