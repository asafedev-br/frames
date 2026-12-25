/// Cores e formas do tema Pixel Style (Material 3, com cor dinâmica).
library;

import 'package:material_ui/material_ui.dart';

import '../../tema.dart';

/// Sem cor escolhida nem do aparelho.
const _sementePadrao = Color(0xFF6750A4);

ColorScheme coresPixel(Color? semente, Brightness brilho) =>
    ColorScheme.fromSeed(
      seedColor: semente ?? _sementePadrao,
      brightness: brilho,
    );

ThemeData temaPixel({
  required bool escuro,
  required bool preto,
  required Color? semente,
  required Estilo estilo,
}) {
  var cores = coresPixel(semente, escuro ? Brightness.dark : Brightness.light);
  if (preto) {
    cores = cores.copyWith(
      surface: const Color(0xFF000000),
      surfaceContainerLowest: const Color(0xFF000000),
      surfaceContainerLow: const Color(0xFF0A0A0B),
      surfaceContainer: const Color(0xFF111113),
    );
  }
  return temaPixelDe(cores, estilo);
}

/// Separado para a série poder se tingir com a cor da capa.
ThemeData temaPixelDe(ColorScheme cores, Estilo estilo) {
  final base = ThemeData(colorScheme: cores, fontFamily: 'Figtree');
  TextStyle t(double tam, int peso) =>
      letra(tam, peso).copyWith(color: cores.onSurface);
  return base.copyWith(
    extensions: [estilo],
    scaffoldBackgroundColor: cores.surface,
    textTheme: base.textTheme.apply(
      bodyColor: cores.onSurface,
      displayColor: cores.onSurface,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: cores.surface,
      surfaceTintColor: cores.surfaceTint,
      titleTextStyle: t(22, 600),
    ),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final plataforma in TargetPlatform.values)
          plataforma: const FadeForwardsPageTransitionsBuilder(),
      },
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cores.surfaceContainer,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (e) => t(12, e.contains(WidgetState.selected) ? 750 : 500),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: cores.surface,
      indicatorColor: cores.secondaryContainer,
      selectedLabelTextStyle: t(13, 750),
      unselectedLabelTextStyle: t(
        13,
        500,
      ).copyWith(color: cores.onSurfaceVariant),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: letra(15, 700),
      ),
    ),
    // Estilos que herdam, como os dos outros temas: os botões que ficam na
    // tela durante a troca conseguem animar de um para o outro.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: letra(14, 700)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(textStyle: letra(14, 700)),
    ),
    chipTheme: ChipThemeData(
      labelStyle: t(14, 600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
