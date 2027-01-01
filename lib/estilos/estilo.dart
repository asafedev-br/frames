/// Um tema é um estilo completo: casca, navegação e telas próprias.
/// Para plugar um novo, leia `COMO.md` nesta pasta.
library;

import 'package:material_ui/material_ui.dart';

import '../aparencia.dart';
import 'banca/banca.dart';
import 'cinema/cinema.dart';
import 'controle.dart';
import 'frames/estilo_frames.dart';
import 'ios/ios.dart';
import 'pixel/pixel.dart';
import 'prancheta/prancheta.dart';
import 'quadrinhos/quadrinhos.dart';

abstract class EstiloDoApp {
  const EstiloDoApp();

  /// Configurações é uma tela própria; falso quando abre ao lado.
  bool get ajustesEmTela;

  /// A casca inteira: navegação e o que estiver aberto.
  Widget casca(BuildContext context, Controle c, Size tela);

  Widget inicio(BuildContext context, Controle c);
  Widget biblioteca(BuildContext context, Controle c);
  Widget serie(BuildContext context, Controle c, String nome);
  Widget ajustes(BuildContext context, Controle c);

  /// Nenhuma biblioteca ainda.
  Widget vazio(BuildContext context, Controle c);

  /// Uma lista de ações no jeito do estilo (folha, painel ou diálogo).
  Future<void> folha(BuildContext context, String titulo, List<Acao> acoes);
}

EstiloDoApp estiloDe(Jeito jeito) => switch (jeito) {
  // Usa as telas do Frames; o que muda é a tinta, a letra e o canto.
  Jeito.frames || Jeito.nanquim => const EstiloFrames(),
  Jeito.ios => const EstiloIos(),
  Jeito.pixel => const EstiloPixel(),
  Jeito.quadrinhos => const EstiloQuadrinhos(),
  Jeito.banca => const EstiloBanca(),
  Jeito.cinema => const EstiloCinema(),
  Jeito.prancheta => const EstiloPrancheta(),
};
