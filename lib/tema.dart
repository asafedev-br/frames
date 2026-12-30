import 'package:material_ui/material_ui.dart';

/// Cores e letras do tema Frames. As bases abaixo são o destaque "do
/// Frames"; [pintar] troca só o destaque, sempre com contraste AA.
class Cores {
  const Cores._();

  /// Atrás da página, na leitura: quase preto, sem disputar com a arte.
  static const fundoDoLeitor = Color(0xFF0E0E10);

  static const claro = ColorScheme.light(
    surface: Color(0xFFF6F6F5),
    surfaceContainer: Color(0xFFFFFFFF),
    onSurface: Color(0xFF19191B),
    onSurfaceVariant: Color(0xFF55555B),
    primary: Color(0xFF1F5FD0),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE0E6F5),
    secondary: Color(0xFF1F5FD0),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE0E6F5),
    onSecondaryContainer: Color(0xFF19191B),
    onPrimaryContainer: Color(0xFF19191B),
    outline: Color(0xFF80848E),
    outlineVariant: Color(0xFFE0E0E0),
    error: Color(0xFFB23A32),
  );

  static const escuro = ColorScheme.dark(
    surface: Color(0xFF161617),
    surfaceContainer: Color(0xFF1D1D1F),
    onSurface: Color(0xFFF3F3F1),
    onSurfaceVariant: Color(0xFFADADB0),
    primary: Color(0xFFF2C14E),
    onPrimary: Color(0xFF141415),
    primaryContainer: Color(0xFF38321F),
    secondary: Color(0xFFF2C14E),
    onSecondary: Color(0xFF141415),
    secondaryContainer: Color(0xFF38321F),
    onSecondaryContainer: Color(0xFFF3F3F1),
    onPrimaryContainer: Color(0xFFF3F3F1),
    outline: Color(0xFF6E7079),
    outlineVariant: Color(0xFF303137),
    error: Color(0xFFFF8077),
  );

  /// Preto de verdade, para telas OLED e leitura no escuro.
  static const preto = ColorScheme.dark(
    surface: Color(0xFF000000),
    surfaceContainer: Color(0xFF0C0C0D),
    onSurface: Color(0xFFE8E8E6),
    onSurfaceVariant: Color(0xFFA0A0A5),
    primary: Color(0xFFF2C14E),
    onPrimary: Color(0xFF141415),
    primaryContainer: Color(0xFF2B2310),
    secondary: Color(0xFFF2C14E),
    onSecondary: Color(0xFF141415),
    secondaryContainer: Color(0xFF2B2310),
    onSecondaryContainer: Color(0xFFE8E8E6),
    onPrimaryContainer: Color(0xFFE8E8E6),
    outline: Color(0xFF6A6C74),
    outlineVariant: Color(0xFF26262A),
    error: Color(0xFFFF8077),
  );

  /// Mangá impresso: papel branco, nanquim e o vermelho do carimbo.
  static const nanquimClaro = ColorScheme.light(
    surface: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFF1F1F1),
    onSurface: Color(0xFF0B0B0B),
    onSurfaceVariant: Color(0xFF474747),
    primary: Color(0xFFBE1E17),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFF7DEDC),
    secondary: Color(0xFFBE1E17),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFF7DEDC),
    onSecondaryContainer: Color(0xFF0B0B0B),
    onPrimaryContainer: Color(0xFF0B0B0B),
    outline: Color(0xFF0B0B0B),
    outlineVariant: Color(0xFFD6D6D6),
    error: Color(0xFF8E1C1C),
  );

  /// O negativo da página.
  static const nanquimEscuro = ColorScheme.dark(
    surface: Color(0xFF101010),
    surfaceContainer: Color(0xFF1A1A1A),
    onSurface: Color(0xFFF4F4F4),
    onSurfaceVariant: Color(0xFFB4B4B4),
    primary: Color(0xFFFF6A5C),
    onPrimary: Color(0xFF101010),
    primaryContainer: Color(0xFF3A1B18),
    secondary: Color(0xFFFF6A5C),
    onSecondary: Color(0xFF101010),
    secondaryContainer: Color(0xFF3A1B18),
    onSecondaryContainer: Color(0xFFF4F4F4),
    onPrimaryContainer: Color(0xFFF4F4F4),
    outline: Color(0xFF8A8A8A),
    outlineVariant: Color(0xFF333333),
    error: Color(0xFFFF9B90),
  );

  /// O negativo em preto de verdade.
  static const nanquimPreto = ColorScheme.dark(
    surface: Color(0xFF000000),
    surfaceContainer: Color(0xFF0D0D0D),
    onSurface: Color(0xFFEDEDED),
    onSurfaceVariant: Color(0xFFA8A8A8),
    primary: Color(0xFFFF6A5C),
    onPrimary: Color(0xFF101010),
    primaryContainer: Color(0xFF2C1210),
    secondary: Color(0xFFFF6A5C),
    onSecondary: Color(0xFF101010),
    secondaryContainer: Color(0xFF2C1210),
    onSecondaryContainer: Color(0xFFEDEDED),
    onPrimaryContainer: Color(0xFFEDEDED),
    outline: Color(0xFF7C7C7C),
    outlineVariant: Color(0xFF282828),
    error: Color(0xFFFF9B90),
  );

  /// Papel branco, barras no amarelo das legendas e traço de nanquim.
  static const gibi = ColorScheme.light(
    surface: Color(0xFFFBFCFD),
    surfaceContainer: Color(0xFFFFEC99),
    onSurface: Color(0xFF16121F),
    onSurfaceVariant: Color(0xFF453F58),
    primary: Color(0xFFB80F48),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFFFD6E3),
    secondary: Color(0xFFB80F48),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFFD6E3),
    onSecondaryContainer: Color(0xFF16121F),
    onPrimaryContainer: Color(0xFF16121F),
    outline: Color(0xFF16121F),
    // Clara: é o trilho das barras de progresso. O nanquim vem de outline.
    outlineVariant: Color(0xFFD9D4E3),
    error: Color(0xFF9E1B1B),
  );

  /// A leitura no tema Gibi: noite arroxeada com legenda amarela.
  static const gibiNoLeitor = ColorScheme.dark(
    surface: Color(0xFF16121F),
    surfaceContainer: Color(0xFF1D1A2B),
    onSurface: Color(0xFFF4F2FB),
    onSurfaceVariant: Color(0xFFBBB6CC),
    primary: Color(0xFFFFD93B),
    onPrimary: Color(0xFF141415),
    primaryContainer: Color(0xFF3A3224),
    secondary: Color(0xFFFFD93B),
    onSecondary: Color(0xFF141415),
    secondaryContainer: Color(0xFF3A3224),
    onSecondaryContainer: Color(0xFFF4F2FB),
    onPrimaryContainer: Color(0xFFF4F2FB),
    outline: Color(0xFF7A7494),
    outlineVariant: Color(0xFF3A3550),
    error: Color(0xFFFF8077),
  );
}

/// Espaçamentos, em passos de 4.
abstract final class Espaco {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x6 = 24.0;
  static const x8 = 32.0;
  static const x12 = 48.0;
}

/// Raios: canto de capa, de linha agrupada, de menu, de grupo, de folha e
/// pílula.
abstract final class Raio {
  static const capa = 4.0;
  static const linha = 6.0;
  static const botao = 10.0;
  static const menu = 10.0;
  static const grupo = 12.0;
  static const folha = 16.0;
  static const pilula = 100.0;
}

/// Escala de tipo.
abstract final class Escala {
  static const nota = 12.0;
  static const apoio = 13.0;
  static const corpo = 15.0;
  static const subtitulo = 17.0;
  static const secao = 22.0;
  static const titulo = 28.0;
  static const tela = 34.0;
  static const cartaz = 46.0;
}

// Contraste.

/// Razão de contraste da WCAG, de 1 a 21.
double contraste(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  final claro = x > y ? x : y, escuro = x > y ? y : x;
  return (claro + .05) / (escuro + .05);
}

/// A [semente] se ela se lê sobre todos os [fundos]; senão, o tom mais próximo
/// (mesmo matiz e saturação) que passa de [minimo].
Color tomLegivel(Color semente, List<Color> fundos, [double minimo = 4.5]) {
  bool passa(Color c) => fundos.every((f) => contraste(c, f) >= minimo);
  if (passa(semente)) return semente;
  final claros = fundos.first.computeLuminance() > .35;
  final hsl = HSLColor.fromColor(semente);
  var perto = hsl.lightness, longe = claros ? 0.0 : 1.0;
  for (var i = 0; i < 24; i++) {
    final meio = (perto + longe) / 2;
    if (passa(hsl.withLightness(meio).toColor())) {
      longe = meio;
    } else {
      perto = meio;
    }
  }
  return hsl.withLightness(longe).toColor();
}

/// Texto sobre um preenchimento: o quase preto ou o branco que se lê melhor.
Color textoSobre(Color fundo) {
  const escuro = Color(0xFF141415), branco = Color(0xFFFFFFFF);
  final melhor = contraste(escuro, fundo) > contraste(branco, fundo)
      ? escuro
      : branco;
  return contraste(melhor, fundo) >= 4.5 ? melhor : const Color(0xFF000000);
}

/// Fundo das linhas agrupadas, o mesmo cálculo usado nas telas.
Color grupoDe(ColorScheme cores) => Color.alphaBlend(
  cores.onSurface.withValues(alpha: .08),
  cores.surfaceContainer,
);

/// Troca o destaque de [base] pela [semente] (nula mantém o do Frames). Fundos
/// e textos continuam neutros.
ColorScheme pintar(ColorScheme base, Color? semente) {
  final fundos = [base.surface, base.surfaceContainer, grupoDe(base)];
  final destaque = tomLegivel(semente ?? base.primary, fundos);
  final claro = base.brightness == Brightness.light;
  final tinta = Color.alphaBlend(
    destaque.withValues(alpha: claro ? .14 : .16),
    base.surface,
  );
  // Aviso flutuante: fundo invertido, com a ação no destaque legível nele.
  final inverso = claro ? const Color(0xFF232326) : const Color(0xFFEDEDEB);
  return base.copyWith(
    primary: destaque,
    onPrimary: textoSobre(destaque),
    secondary: destaque,
    onSecondary: textoSobre(destaque),
    primaryContainer: tinta,
    secondaryContainer: tinta,
    onPrimaryContainer: base.onSurface,
    onSecondaryContainer: base.onSurface,
    inverseSurface: inverso,
    onInverseSurface: claro ? const Color(0xFFF3F3F1) : const Color(0xFF19191B),
    inversePrimary: tomLegivel(destaque, [inverso]),
    surfaceTint: const Color(0x00000000),
  );
}

/// O que o tema leva além das cores: como a leitura se veste.
class Estilo extends ThemeExtension<Estilo> {
  const Estilo({
    this.leitor = Cores.escuro,
    this.fundoDoLeitor = Cores.fundoDoLeitor,
    this.jeito = 'frames',
  });

  /// A leitura é sempre escura, seja qual for o tema do app.
  final ColorScheme leitor;
  final Color fundoDoLeitor;

  /// frames, ios, pixel, quadrinhos ou nanquim.
  final String jeito;
  bool get gibi => jeito == 'quadrinhos';

  static Estilo de(BuildContext context) =>
      Theme.of(context).extension<Estilo>() ?? const Estilo();

  @override
  Estilo copyWith({ColorScheme? leitor, Color? fundoDoLeitor, String? jeito}) =>
      Estilo(
        leitor: leitor ?? this.leitor,
        fundoDoLeitor: fundoDoLeitor ?? this.fundoDoLeitor,
        jeito: jeito ?? this.jeito,
      );

  @override
  Estilo lerp(Estilo? other, double t) => t < .5 ? this : other ?? this;
}

/// Figtree, Barlow (estreita) ou Comic (de balão): só os títulos mudam.
String letraDosTitulos = 'Figtree';

/// Figtree é variável: o peso precisa ir também no eixo da fonte.
TextStyle letra(double tamanho, int peso, {double? altura, double? espaco}) {
  final fonte = tamanho >= 20 && peso >= 700 ? letraDosTitulos : 'Figtree';
  final figtree = fonte == 'Figtree';
  return TextStyle(
    fontFamily: fonte,
    // A condensada é mais estreita e baixa: um pouco maior para pesar igual.
    fontSize: fonte == 'Barlow' ? tamanho * 1.12 : tamanho,
    fontWeight: figtree
        ? FontWeight.values[(peso ~/ 100) - 1]
        : FontWeight.w700,
    fontVariations: figtree ? [FontVariation('wght', peso.toDouble())] : null,
    height: altura,
    letterSpacing: !figtree || espaco == null ? null : espaco * tamanho,
  );
}

/// Só para número de edição e contadores.
TextStyle numeral(double tamanho) => TextStyle(
  fontFamily: 'Barlow',
  fontSize: tamanho,
  fontWeight: FontWeight.w700,
  height: 1,
  fontFeatures: const [FontFeature.tabularFigures()],
);

ThemeData tema(ColorScheme cores, {Estilo estilo = const Estilo()}) {
  final base = ThemeData(colorScheme: cores, fontFamily: 'Figtree');
  // O traço de nanquim só existe no app claro do Gibi, não na leitura.
  final tinta = estilo.gibi && cores.brightness == Brightness.light
      ? BorderSide(color: cores.outline, width: 2)
      : null;
  final reto = estilo.jeito == 'nanquim';
  RoundedRectangleBorder forma(double raio) => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(reto ? 0 : raio),
    side: tinta ?? BorderSide.none,
  );
  final redondo = estilo.jeito == 'ios' || estilo.jeito == 'pixel';
  final botao = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 22, vertical: 10),
    ),
    shape: WidgetStatePropertyAll(forma(redondo ? Raio.pilula : Raio.botao)),
    textStyle: WidgetStatePropertyAll(letra(15, 750)),
  );
  return base.copyWith(
    extensions: [estilo],
    filledButtonTheme: FilledButtonThemeData(style: botao),
    textButtonTheme: TextButtonThemeData(style: botao),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: botao.copyWith(
        side: WidgetStatePropertyAll(BorderSide(color: cores.outline)),
      ),
    ),
    scaffoldBackgroundColor: cores.surface,
    textTheme: base.textTheme.apply(
      bodyColor: cores.onSurface,
      displayColor: cores.onSurface,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: cores.primary,
      selectionColor: cores.primary.withValues(alpha: .28),
      selectionHandleColor: cores.primary,
    ),
    focusColor: cores.primary.withValues(alpha: .22),
    dividerTheme: DividerThemeData(
      color: tinta?.color ?? cores.outlineVariant,
      thickness: tinta == null ? 1 : 2,
    ),
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: cores.primaryContainer,
      indicatorShape: forma(Raio.pilula),
      iconTheme: WidgetStateProperty.resolveWith(
        (estados) => IconThemeData(
          color: estados.contains(WidgetState.selected)
              ? cores.onSurface
              : cores.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((estados) {
        final ativo = estados.contains(WidgetState.selected);
        return letra(
          Escala.nota,
          ativo ? 750 : 550,
        ).copyWith(color: ativo ? cores.onSurface : cores.onSurfaceVariant);
      }),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: cores.surfaceContainer,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(reto ? 0 : Raio.menu),
        side:
            tinta ??
            BorderSide(color: reto ? cores.outline : cores.outlineVariant),
      ),
      textStyle: letra(14, 550).copyWith(color: cores.onSurface),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (estados) => letra(14, 550).copyWith(
          color: estados.contains(WidgetState.disabled)
              ? cores.outline
              : cores.onSurface,
        ),
      ),
    ),
    // Telefone deitado: as abas viram trilho, com a mesma cara.
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: cores.surfaceContainer,
      indicatorColor: cores.primaryContainer,
      indicatorShape: forma(Raio.pilula),
      selectedIconTheme: IconThemeData(color: cores.onSurface),
      unselectedIconTheme: IconThemeData(color: cores.onSurfaceVariant),
      selectedLabelTextStyle: letra(
        Escala.nota,
        750,
      ).copyWith(color: cores.onSurface),
      unselectedLabelTextStyle: letra(
        Escala.nota,
        550,
      ).copyWith(color: cores.onSurfaceVariant),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cores.surface,
      shape: forma(Raio.folha),
    ),
    bottomSheetTheme: BottomSheetThemeData(dragHandleColor: cores.outline),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: cores.inverseSurface,
        borderRadius: BorderRadius.circular(Raio.linha),
      ),
      textStyle: letra(
        Escala.nota,
        550,
      ).copyWith(color: cores.onInverseSurface),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: cores.primary,
      inactiveTrackColor: grupoDe(cores),
      thumbColor: cores.primary,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: cores.primary),
  );
}

/// O tema da leitura, tirado do tema em uso.
ThemeData temaDoLeitor(Estilo estilo) => tema(estilo.leitor, estilo: estilo);
