import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens de cor da identidade LibWiki. Widgets usam só estes nomes.
class AppColors {
  AppColors._();

  static const navy = Color(0xFF0B2545); // Marinho Lib
  static const navyLight = Color(0xFF16345C);
  static const navyDeep = Color(0xFF0F2A4A);
  static const cyan = Color(0xFF06B0D6); // Ciano Wiki
  static const cyanText = Color(0xFF087A99); // Ciano Texto
  static const cyanSoft = Color(0xFFE0F7FB);
  static const mist = Color(0xFFF3F8FB); // Névoa
  static const paper = Color(0xFFFFFFFF); // Papel

  static const border = Color(0xFFD9E3EC);
  static const inputBorder = Color(0xFFB8C7D6);
  static const text = Color(0xFF1D2B3A);
  static const textMuted = Color(0xFF52637A);
  static const placeholder = Color(0xFF66768A);
  static const navbarMuted = Color(0xFFB9CBE0);

  static const commitSoft = Color(0xFFE8EDF5);
  static const fileSoft = Color(0xFFE6F0E9);
  static const fileText = Color(0xFF1F5A3A);
  static const warning = Color(0xFF8A4B00);
  static const warningSoft = Color(0xFFFFF1D6);
  static const error = Color(0xFFB3261E);
  static const errorSoft = Color(0xFFFDECEA);
  static const skeleton = Color(0xFFE8EDF5);

  /// Fundos dos avatares de iniciais (todos com texto branco legível).
  static const avatars = [
    navy,
    Color(0xFF1F5F8B),
    Color(0xFF3C7FA8),
    cyanText,
    Color(0xFF2E4A6B),
    fileText,
  ];
}

/// Medidas recorrentes.
class AppSizes {
  AppSizes._();

  static const maxContentWidth = 1440.0;
  static const pagePadding = 60.0;
  static const pagePaddingCompact = 20.0;
  static const cardRadius = 12.0;
  static const panelRadius = 14.0;
  static const navbarHeight = 72.0;

  /// Abaixo desta largura: filtros em gaveta e colunas empilhadas.
  static const compactBreakpoint = 900.0;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compactBreakpoint;

  static double pagePaddingOf(BuildContext context) =>
      isCompact(context) ? pagePaddingCompact : pagePadding;
}

/// Tipografia: Montserrat (títulos), Inter (texto), JetBrains Mono (caminhos).
class AppFonts {
  AppFonts._();

  /// Desligado nos testes para não baixar fontes da internet.
  static bool useGoogleFonts = true;

  static TextStyle heading(double size, {Color color = AppColors.navy}) {
    final base = TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w800,
      color: color,
      height: 1.25,
    );
    return useGoogleFonts ? GoogleFonts.montserrat(textStyle: base) : base;
  }

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.text,
    double height = 1.4,
    FontStyle? style,
  }) {
    final base = TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      fontStyle: style,
    );
    return useGoogleFonts ? GoogleFonts.inter(textStyle: base) : base;
  }

  static TextStyle mono(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.textMuted,
  }) {
    final base = TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.4,
      fontFamilyFallback: const ['Consolas', 'Courier New', 'monospace'],
    );
    return useGoogleFonts ? GoogleFonts.jetBrainsMono(textStyle: base) : base;
  }
}

/// [ThemeData] do app. Botão principal marinho, secundário contorno ciano.
class AppTheme {
  AppTheme._();

  static WidgetStateProperty<BorderSide?> _focusRing(BorderSide? normal) =>
      WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused)) {
          return const BorderSide(color: AppColors.cyan, width: 3);
        }
        return normal;
      });

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.navy,
      onPrimary: AppColors.paper,
      secondary: AppColors.cyan,
      onSecondary: AppColors.navy,
      tertiary: AppColors.cyanText,
      surface: AppColors.paper,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textMuted,
      outline: AppColors.inputBorder,
      outlineVariant: AppColors.border,
      error: AppColors.error,
    );

    // google_fonts 9 usa o TextTheme do pacote material_ui, então aplicamos
    // só a família (TextStyle é compatível) ao TextTheme do Flutter.
    final textTheme = ThemeData.light().textTheme.apply(
          bodyColor: AppColors.text,
          displayColor: AppColors.navy,
          fontFamily:
              AppFonts.useGoogleFonts ? GoogleFonts.inter().fontFamily : null,
        );

    final buttonText = AppFonts.body(15, weight: FontWeight.w700);
    const buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 22, vertical: 18);

    OutlineInputBorder inputBorder(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.paper,
      textTheme: textTheme,
      dividerColor: AppColors.border,
      focusColor: AppColors.cyan.withValues(alpha: 0.18),
      hoverColor: AppColors.cyan.withValues(alpha: 0.06),
      splashFactory: InkSparkle.splashFactory,
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? AppColors.commitSoft
                : AppColors.navy,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? AppColors.textMuted
                : AppColors.paper,
          ),
          textStyle: WidgetStatePropertyAll(buttonText),
          shape: const WidgetStatePropertyAll(buttonShape),
          padding: const WidgetStatePropertyAll(buttonPadding),
          side: _focusRing(null),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: const WidgetStatePropertyAll(AppColors.cyanText),
          textStyle: WidgetStatePropertyAll(buttonText),
          shape: const WidgetStatePropertyAll(buttonShape),
          padding: const WidgetStatePropertyAll(buttonPadding),
          side: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.focused)) {
              return const BorderSide(color: AppColors.navy, width: 3);
            }
            return const BorderSide(color: AppColors.cyan, width: 2);
          }),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: const WidgetStatePropertyAll(AppColors.cyanText),
          textStyle: WidgetStatePropertyAll(
            AppFonts.body(14, weight: FontWeight.w700),
          ),
          side: _focusRing(null),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.paper,
        hintStyle: AppFonts.body(15, color: AppColors.placeholder),
        helperStyle: AppFonts.body(12, color: AppColors.textMuted),
        errorStyle: AppFonts.body(12, color: AppColors.error),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: inputBorder(AppColors.inputBorder),
        enabledBorder: inputBorder(AppColors.inputBorder),
        focusedBorder: inputBorder(AppColors.cyan, 2),
        errorBorder: inputBorder(AppColors.error),
        focusedErrorBorder: inputBorder(AppColors.error, 2),
      ),
      checkboxTheme: CheckboxThemeData(
        side: const BorderSide(color: AppColors.inputBorder, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        fillColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? AppColors.cyanText : null,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(6),
        ),
        textStyle: AppFonts.body(12, color: AppColors.paper),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navy,
        contentTextStyle: AppFonts.body(14, color: AppColors.paper),
        behavior: SnackBarBehavior.floating,
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: AppColors.paper),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.cyan,
      ),
    );
  }
}
