/// Cores, letra e formas do tema iOS.
library;

import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoPageTransitionsBuilder,
        CupertinoThemeData,
        CupertinoTextThemeData;
import 'package:material_ui/material_ui.dart';

import '../../tema.dart';

const _claro = ColorScheme.light(
  surface: Color(0xFFF2F2F7),
  surfaceContainer: Color(0xFFFFFFFF),
  onSurface: Color(0xFF111113),
  onSurfaceVariant: Color(0xFF55555B),
  primary: Color(0xFF0066CC),
  onPrimary: Color(0xFFFFFFFF),
  outline: Color(0xFF85858B),
  outlineVariant: Color(0xFFDCDCE1),
  error: Color(0xFFB8241A),
);

const _escuro = ColorScheme.dark(
  surface: Color(0xFF0B0B0D),
  surfaceContainer: Color(0xFF1C1C1E),
  onSurface: Color(0xFFF5F5F7),
  onSurfaceVariant: Color(0xFFAEAEB4),
  primary: Color(0xFF409CFF),
  onPrimary: Color(0xFF000000),
  outline: Color(0xFF6C6C72),
  outlineVariant: Color(0xFF343438),
  error: Color(0xFFFF6961),
);

ThemeData temaIos({
  required bool escuro,
  required bool preto,
  required Color? semente,
  required Estilo estilo,
}) {
  final base = !escuro
      ? _claro
      : preto
      ? _escuro.copyWith(
          surface: const Color(0xFF000000),
          surfaceContainer: const Color(0xFF111113),
        )
      : _escuro;
  final cores = pintar(base, semente);
  final geral = tema(cores, estilo: estilo);
  TextStyle t(double tam, int peso, [Color? cor]) => letra(
    tam,
    peso,
    espaco: tam >= 28 ? -.02 : -.01,
  ).copyWith(color: cor ?? cores.onSurface);
  return geral.copyWith(
    splashFactory: NoSplash.splashFactory,
    highlightColor: cores.onSurface.withValues(alpha: .06),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final plataforma in TargetPlatform.values)
          plataforma: const CupertinoPageTransitionsBuilder(),
      },
    ),
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: cores.brightness,
      primaryColor: cores.primary,
      scaffoldBackgroundColor: cores.surface,
      barBackgroundColor: cores.surface.withValues(alpha: .82),
      textTheme: CupertinoTextThemeData(
        primaryColor: cores.primary,
        textStyle: t(16, 450),
        actionTextStyle: t(16, 500, cores.primary),
        navTitleTextStyle: t(17, 700),
        navLargeTitleTextStyle: letra(
          34,
          850,
          espaco: -.02,
        ).copyWith(color: cores.onSurface),
        navActionTextStyle: t(16, 500, cores.primary),
      ),
    ),
  );
}
