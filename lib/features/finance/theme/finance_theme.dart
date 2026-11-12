import 'package:flutter/material.dart';

import '../../../../core/theme/terminal_theme.dart';

/// Paleta oficial del módulo de Finanzas adaptada al diseño "Terminal Cálida" de Slay.
///
/// Combina la arquitectura visual de finanzas con los tokens canónicos de Slay:
/// - Fondo terminal templado (#17110D) y paneles cálidos (#1F1813).
/// - Bordes de 1px (#382B21) y esquinas puramente cuadradas (cero redondeo).
/// - Tipografía GeistMono para el cuerpo y GeistPixel para titulares y saldos grandes.
/// - Acento naranja quemado (#FC784B), verde terminal para ingresos (#6FBF7D) y
///   rojo coral para gastos (#F2758C).
class FinanceColors {
  // Fondos y Superficies (Terminal Cálida de Slay)
  static const Color background = TerminalTheme.nightBg;      // 0xFF17110D
  static const Color card = TerminalTheme.nightPanel;          // 0xFF1F1813
  static const Color cardSubtle = Color(0xFF261D17);          // Panel secundario cálido
  static const Color cardBorder = TerminalTheme.nightLine;    // 0xFF382B21 (Borde canónico Slay)
  static const Color divider = TerminalTheme.nightLine;        // 0xFF382B21

  // Tipografía
  static const Color textPrimary = TerminalTheme.nightFg;      // 0xFFF3E7DB
  static const Color textSecondary = TerminalTheme.nightMuted;  // 0xFFAD9483
  static const Color textMuted = Color(0xFF7A6152);            // Atenuado cálido

  // Colores Financieros Semánticos (Paleta Terminal)
  static const Color income = TerminalTheme.nightOk;           // 0xFF6FBF7D (Verde terminal ingresos)
  static const Color expense = TerminalTheme.nightHeart;       // 0xFFF2758C (Coral / Rojo terminal gastos)
  static const Color balanceNeutral = TerminalTheme.nightFg;   // 0xFFF3E7DB

  // Botones y Acentos
  static const Color buttonPrimary = TerminalTheme.nightHeart;
  static const Color buttonIncome = TerminalTheme.nightOk;
  static const Color buttonSecondary = Color(0xFF2E231B);
  static const Color fab = TerminalTheme.nightAccent;          // 0xFFFC784B (Naranja emblemático Slay)

  // Paleta de Gráficas y Badges de Categoría
  static const Color chartCoral = TerminalTheme.nightHeart;    // #1 Mayor gasto
  static const Color chartOrange = TerminalTheme.nightAccent;  // #2
  static const Color chartYellow = TerminalTheme.nightBuilding;// #3 (0xFFD9A441)
  static const Color chartBrightYellow = Color(0xFFEAB308);    // #4
  static const Color chartLime = TerminalTheme.nightOk;        // #5 (0xFF6FBF7D)
  static const Color chartTeal = Color(0xFF2DD4BF);            // #6
  static const Color chartPurple = Color(0xFFA855F7);          // #7
  static const Color chartCyan = Color(0xFF38BDF8);            // #8
}

/// Escala tipográfica en monoespaciado y pixel font oficial de Slay.
class FinanceTextStyles {
  FinanceTextStyles._();

  static const TextStyle screenTitle = TextStyle(
    fontFamily: TerminalTheme.pixelFamily,
    fontSize: 22,
    fontWeight: FontWeight.w400,
    color: FinanceColors.textPrimary,
    letterSpacing: -0.2,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontFamily: TerminalTheme.pixelFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: FinanceColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontFamily: TerminalTheme.monoFamily,
    fontSize: 14,
    height: 1.5,
    color: FinanceColors.textPrimary,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: TerminalTheme.monoFamily,
    fontSize: 12,
    height: 1.35,
    color: FinanceColors.textSecondary,
  );

  static const TextStyle muted = TextStyle(
    fontFamily: TerminalTheme.monoFamily,
    fontSize: 11,
    color: FinanceColors.textMuted,
  );

  static const TextStyle amount = TextStyle(
    fontFamily: TerminalTheme.monoFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: FinanceColors.textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle amountLarge = TextStyle(
    fontFamily: TerminalTheme.pixelFamily,
    fontSize: 22,
    fontWeight: FontWeight.w400,
    color: FinanceColors.textPrimary,
    letterSpacing: -0.4,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle metricLabel = TextStyle(
    fontFamily: TerminalTheme.monoFamily,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: FinanceColors.textSecondary,
    letterSpacing: 0.2,
  );
}

/// Tema terminal integrado para el módulo `/finance`.
class FinanceTheme {
  FinanceTheme._();

  static const String monoFamily = TerminalTheme.monoFamily;
  static const String pixelFamily = TerminalTheme.pixelFamily;

  static final ColorScheme _scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: FinanceColors.income,
    onPrimary: FinanceColors.background,
    primaryContainer: FinanceColors.cardSubtle,
    onPrimaryContainer: FinanceColors.textPrimary,
    secondary: FinanceColors.expense,
    onSecondary: FinanceColors.background,
    secondaryContainer: FinanceColors.cardSubtle,
    onSecondaryContainer: FinanceColors.textPrimary,
    tertiary: TerminalTheme.nightAccent,
    onTertiary: FinanceColors.background,
    error: FinanceColors.expense,
    onError: FinanceColors.background,
    surface: FinanceColors.card,
    onSurface: FinanceColors.textPrimary,
    surfaceContainerHighest: FinanceColors.cardSubtle,
    onSurfaceVariant: FinanceColors.textSecondary,
    outline: FinanceColors.divider,
    outlineVariant: FinanceColors.divider,
    shadow: Colors.transparent,
  );

  static const TextTheme _textTheme = TextTheme(
    headlineSmall: FinanceTextStyles.screenTitle,
    titleLarge: FinanceTextStyles.sectionTitle,
    titleMedium: FinanceTextStyles.sectionTitle,
    bodyLarge: FinanceTextStyles.body,
    bodyMedium: FinanceTextStyles.body,
    bodySmall: FinanceTextStyles.caption,
    labelLarge: FinanceTextStyles.sectionTitle,
    labelMedium: FinanceTextStyles.caption,
    labelSmall: FinanceTextStyles.muted,
  );

  /// Tema singleton para `FinanceShell`.
  static final ThemeData dark = _buildDark();

  static ThemeData _buildDark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: _scheme,
      scaffoldBackgroundColor: FinanceColors.background,
      extensions: const [
        SlayColors.dark,
        SlaySpacing.defaultSpacing,
        SlayMotion.defaultMotion,
      ],
      fontFamily: TerminalTheme.monoFamily,
      textTheme: _textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: FinanceColors.background,
        foregroundColor: FinanceColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: TerminalTheme.pixelFamily,
          fontSize: 18,
          color: FinanceColors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: FinanceColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: const BorderSide(color: FinanceColors.divider, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: FinanceColors.divider,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(color: FinanceColors.textSecondary),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FinanceColors.buttonPrimary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          textStyle: const TextStyle(
            fontFamily: TerminalTheme.monoFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FinanceColors.textPrimary,
          side: const BorderSide(color: FinanceColors.divider, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          textStyle: const TextStyle(
            fontFamily: TerminalTheme.monoFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: FinanceColors.textSecondary,
          textStyle: const TextStyle(
            fontFamily: TerminalTheme.monoFamily,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FinanceColors.cardSubtle,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: FinanceColors.divider, width: 1),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: FinanceColors.divider, width: 1),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: FinanceColors.income, width: 1.2),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: FinanceColors.expense, width: 1),
        ),
        hintStyle: FinanceTextStyles.caption,
        labelStyle: FinanceTextStyles.caption,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: FinanceColors.card,
        modalBackgroundColor: FinanceColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.zero),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: FinanceColors.card,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: FinanceColors.divider, width: 1),
        ),
        titleTextStyle: FinanceTextStyles.sectionTitle,
        contentTextStyle: FinanceTextStyles.body,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: FinanceColors.card,
        headerBackgroundColor: FinanceColors.cardSubtle,
        headerForegroundColor: FinanceColors.textPrimary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: FinanceColors.divider, width: 1),
        ),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return FinanceColors.textPrimary;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TerminalTheme.nightAccent;
          }
          return Colors.transparent;
        }),
        todayForegroundColor: const WidgetStatePropertyAll(
          TerminalTheme.nightAccent,
        ),
        yearForegroundColor: const WidgetStatePropertyAll(
          FinanceColors.textPrimary,
        ),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TerminalTheme.nightAccent;
          }
          return Colors.transparent;
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: FinanceColors.cardSubtle,
        contentTextStyle: FinanceTextStyles.body,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: FinanceColors.divider, width: 1),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: FinanceColors.income,
        linearTrackColor: FinanceColors.divider,
        circularTrackColor: FinanceColors.divider,
      ),
    );
  }
}
