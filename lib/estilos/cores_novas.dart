/// As cores de Banca, Cinema e Prancheta.
library;

import 'package:material_ui/material_ui.dart';

import '../aparencia.dart';
import '../tema.dart';

ColorScheme _claro({
  required Color fundo,
  required Color caixa,
  required Color tinta,
  required Color apagado,
  required Color destaque,
  required Color traco,
  required Color fio,
}) => ColorScheme.light(
  surface: fundo,
  surfaceContainer: caixa,
  onSurface: tinta,
  onSurfaceVariant: apagado,
  primary: destaque,
  outline: traco,
  outlineVariant: fio,
  error: const Color(0xFFA32A22),
);

ColorScheme _escuro({
  required Color fundo,
  required Color caixa,
  required Color tinta,
  required Color apagado,
  required Color destaque,
  required Color traco,
  required Color fio,
}) => ColorScheme.dark(
  surface: fundo,
  surfaceContainer: caixa,
  onSurface: tinta,
  onSurfaceVariant: apagado,
  primary: destaque,
  outline: traco,
  outlineVariant: fio,
  error: const Color(0xFFFF9488),
);

/// Esmalte verde de banca de rua, com a parede clara de dia e a luz acesa à
/// noite.
final _banca = (
  _claro(
    fundo: const Color(0xFFE9F1EE),
    caixa: const Color(0xFFFBFDFC),
    tinta: const Color(0xFF12231E),
    apagado: const Color(0xFF47584F),
    destaque: const Color(0xFF0F5B4A),
    traco: const Color(0xFF6B8279),
    fio: const Color(0xFFC3D4CD),
  ),
  _escuro(
    fundo: const Color(0xFF0E1A17),
    caixa: const Color(0xFF182823),
    tinta: const Color(0xFFEAF4F0),
    apagado: const Color(0xFFA9BDB5),
    destaque: const Color(0xFF7FD9BE),
    traco: const Color(0xFF688078),
    fio: const Color(0xFF2A3D37),
  ),
  _escuro(
    fundo: const Color(0xFF000000),
    caixa: const Color(0xFF0D1513),
    tinta: const Color(0xFFE3EDE9),
    apagado: const Color(0xFF9CB0A8),
    destaque: const Color(0xFF7FD9BE),
    traco: const Color(0xFF5E756D),
    fio: const Color(0xFF1E2C28),
  ),
);

/// A sala escura; de dia, a luz da sala acesa.
final _cinema = (
  _claro(
    fundo: const Color(0xFFEEF1F7),
    caixa: const Color(0xFFFFFFFF),
    tinta: const Color(0xFF10131B),
    apagado: const Color(0xFF454C5C),
    destaque: const Color(0xFF2B4C9B),
    traco: const Color(0xFF747D90),
    fio: const Color(0xFFCCD3E1),
  ),
  _escuro(
    fundo: const Color(0xFF0A0C12),
    caixa: const Color(0xFF141824),
    tinta: const Color(0xFFEEF2FB),
    apagado: const Color(0xFFB4BCCD),
    destaque: const Color(0xFFA9C7FF),
    traco: const Color(0xFF727B90),
    fio: const Color(0xFF2A3040),
  ),
  _escuro(
    fundo: const Color(0xFF000000),
    caixa: const Color(0xFF0B0D13),
    tinta: const Color(0xFFE8ECF5),
    apagado: const Color(0xFFA9B1C2),
    destaque: const Color(0xFFA9C7FF),
    traco: const Color(0xFF687085),
    fio: const Color(0xFF1E2330),
  ),
);

/// Papel de arte com o azul que a gráfica não enxerga.
final _prancheta = (
  _claro(
    fundo: const Color(0xFFF8FAFB),
    caixa: const Color(0xFFEAF2F7),
    tinta: const Color(0xFF22262B),
    apagado: const Color(0xFF4D5862),
    destaque: const Color(0xFF0B6C9E),
    traco: const Color(0xFF4A7F9C),
    fio: const Color(0xFF9CCFE8),
  ),
  _escuro(
    fundo: const Color(0xFF14202A),
    caixa: const Color(0xFF1B2A36),
    tinta: const Color(0xFFE6F0F6),
    apagado: const Color(0xFFA6BAC7),
    destaque: const Color(0xFF7CCBF0),
    traco: const Color(0xFF6C8CA0),
    fio: const Color(0xFF2C4353),
  ),
  _escuro(
    fundo: const Color(0xFF000000),
    caixa: const Color(0xFF0B1218),
    tinta: const Color(0xFFDFE9EF),
    apagado: const Color(0xFF9DB1BE),
    destaque: const Color(0xFF7CCBF0),
    traco: const Color(0xFF5F7F93),
    fio: const Color(0xFF1C2E3A),
  ),
);

ThemeData temaNovo(
  Jeito jeito, {
  required bool escuro,
  required bool preto,
  required Color? semente,
  required Estilo estilo,
}) {
  final (claro, noite, oled) = switch (jeito) {
    Jeito.cinema => _cinema,
    Jeito.prancheta => _prancheta,
    _ => _banca,
  };
  final cores = pintar(
    !escuro
        ? claro
        : preto
        ? oled
        : noite,
    semente,
  );
  final base = tema(cores, estilo: estilo);
  final parado = base.copyWith(
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final p in TargetPlatform.values)
          p: const FadeForwardsPageTransitionsBuilder(),
      },
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: cores.inverseSurface,
      contentTextStyle: letra(14, 550).copyWith(color: cores.onInverseSurface),
      actionTextColor: cores.inversePrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Raio.linha),
      ),
    ),
  );
  return parado;
}
