/// Cores e peças do Material no tema Quadrinhos: papel, nanquim e as três
/// tintas do logo A Kabum.
library;

import 'package:material_ui/material_ui.dart';

import '../../tema.dart';

abstract final class Gibi {
  static const tinta = Color(0xFF19141C);
  static const creme = Color(0xFFFFF6E2);
  static const noite = Color(0xFF1A1622);
  static const quadroClaro = Color(0xFFFFFDF6);
  static const quadroNoite = Color(0xFF27212F);
  static const amarelo = Color(0xFFFFC418);

  /// Só para fundo ou letra grande; [vermelhoFundo] leva letra pequena.
  static const vermelho = Color(0xFFEE4127);
  static const vermelhoFundo = Color(0xFFC22A15);
  static const azul = Color(0xFF2438A8);
  static const verde = Color(0xFF12694C);
  static const roxo = Color(0xFF3B2457);
}

ThemeData temaQuadrinhos({
  required bool escuro,
  required bool preto,
  required Estilo estilo,
  Color? semente,
}) {
  final papel = !escuro
      ? Gibi.creme
      : preto
      ? const Color(0xFF000000)
      : Gibi.noite;
  final quadro = !escuro
      ? Gibi.quadroClaro
      : preto
      ? const Color(0xFF17131E)
      : Gibi.quadroNoite;
  final texto = escuro ? Gibi.creme : Gibi.tinta;
  final realce = semente ?? Gibi.amarelo;
  final destaque = tomLegivel(semente ?? (escuro ? Gibi.amarelo : Gibi.azul), [
    papel,
    quadro,
  ]);
  final base = escuro ? const ColorScheme.dark() : const ColorScheme.light();
  final cores = base.copyWith(
    surface: papel,
    surfaceContainer: quadro,
    onSurface: texto,
    onSurfaceVariant: escuro
        ? const Color(0xFFD3C9BC)
        : const Color(0xFF4A424F),
    primary: destaque,
    onPrimary: textoSobre(destaque),
    primaryContainer: realce,
    onPrimaryContainer: textoSobre(realce),
    secondary: destaque,
    onSecondary: textoSobre(destaque),
    secondaryContainer: realce,
    onSecondaryContainer: textoSobre(realce),
    tertiary: realce,
    onTertiary: textoSobre(realce),
    // O traço de nanquim.
    outline: escuro ? const Color(0xFF08060B) : Gibi.tinta,
    outlineVariant: escuro ? const Color(0xFF453C52) : const Color(0xFFD8CCB4),
    error: escuro ? const Color(0xFFFF8A7D) : Gibi.vermelhoFundo,
    inverseSurface: escuro ? Gibi.creme : Gibi.tinta,
    onInverseSurface: escuro ? Gibi.tinta : Gibi.creme,
    inversePrimary: escuro ? Gibi.azul : Gibi.amarelo,
    surfaceTint: const Color(0x00000000),
  );
  final pronto = tema(cores, estilo: estilo);
  final borda = BorderSide(
    color: escuro ? const Color(0xFF6B6078) : Gibi.tinta,
    width: 3,
  );
  final forma = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(3),
    side: borda,
  );
  const fala = TextStyle(
    fontFamily: 'Comic',
    fontWeight: FontWeight.w700,
    fontSize: 16,
  );
  final botao = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
    shape: WidgetStatePropertyAll(forma),
    textStyle: const WidgetStatePropertyAll(fala),
  );
  return pronto.copyWith(
    filledButtonTheme: FilledButtonThemeData(style: botao),
    textButtonTheme: TextButtonThemeData(
      style: botao.copyWith(
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: botao.copyWith(side: WidgetStatePropertyAll(borda)),
    ),
    dialogTheme: DialogThemeData(backgroundColor: papel, shape: forma),
    popupMenuTheme: pronto.popupMenuTheme.copyWith(color: quadro, shape: forma),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: cores.inverseSurface,
      contentTextStyle: fala.copyWith(color: cores.onInverseSurface),
      actionTextColor: cores.inversePrimary,
      shape: forma,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(3),
        borderSide: borda,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(3),
        borderSide: borda,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(3),
        borderSide: borda.copyWith(color: destaque),
      ),
    ),
  );
}
