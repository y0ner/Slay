import 'package:flutter/material.dart';

/// Paleta oficial del módulo de Finanzas (sección 3 de la guía).
///
/// Es un mundo visual independiente del tema "terminal cálida" de Slay:
/// fondo carbón, paneles grafito, azul eléctrico para ingresos y rojo
/// coral para gastos. Solo se maneja COP, así que no hay colores por
/// divisa.
class FinanceColors {
  // Fondos y Superficies
  static const Color background = Color(0xFF1B1C20);
  static const Color card = Color(0xFF26292E);
  static const Color cardSubtle = Color(0xFF212328);
  static const Color divider = Color(0xFF34383F);

  // Tipografía
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8E929B);
  static const Color textMuted = Color(0xFF5D616A);

  // Colores Financieros Semánticos
  static const Color income = Color(0xFF3B82F6);
  static const Color expense = Color(0xFFFA5252);
  static const Color balanceNeutral = Color(0xFFF3F4F6);

  // Botones y Acentos
  static const Color buttonPrimary = Color(0xFFFA5252);
  static const Color buttonIncome = Color(0xFF3B82F6);
  static const Color buttonSecondary = Color(0xFF383C44);
  static const Color fab = Color(0xFFFA5252);

  // Paleta de Gráficas y Badges de Categoría
  static const Color chartCoral = Color(0xFFFA5252);
  static const Color chartOrange = Color(0xFFFB923C);
  static const Color chartYellow = Color(0xFFFACC15);
  static const Color chartBrightYellow = Color(0xFFEAB308);
  static const Color chartLime = Color(0xFF84CC16);
  static const Color chartTeal = Color(0xFF14B8A6);
  static const Color chartPurple = Color(0xFFA855F7);
  static const Color chartCyan = Color(0xFF06B6D4);
}

/// Escala tipográfica compartida por las pantallas de Finanzas.
///
/// Los montos usan cifras tabulares para que las columnas de saldos no
/// "bailen" al cambiar de dígito.
class FinanceTextStyles {
  FinanceTextStyles._();

  static const TextStyle screenTitle = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: FinanceColors.textPrimary,
    letterSpacing: -0.2,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: FinanceColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    height: 1.4,
    color: FinanceColors.textPrimary,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    height: 1.35,
    color: FinanceColors.textSecondary,
  );

  static const TextStyle muted = TextStyle(
    fontSize: 11,
    color: FinanceColors.textMuted,
  );

  static const TextStyle amount = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: FinanceColors.textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle amountLarge = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: FinanceColors.textPrimary,
    letterSpacing: -0.4,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle metricLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: FinanceColors.textSecondary,
    letterSpacing: 0.2,
  );
}

/// Tema oscuro inmersivo que se monta al entrar a `/finance`.
///
/// `FinanceShell` lo aplica con un `Theme` local, por lo que al volver a
/// Slay el tema original queda intacto.
class FinanceTheme {
  FinanceTheme._();

  static final ColorScheme _scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: FinanceColors.income,
    onPrimary: Colors.white,
    primaryContainer: FinanceColors.cardSubtle,
    onPrimaryContainer: FinanceColors.textPrimary,
    secondary: FinanceColors.expense,
    onSecondary: Colors.white,
    secondaryContainer: FinanceColors.cardSubtle,
    onSecondaryContainer: FinanceColors.textPrimary,
    tertiary: FinanceColors.chartTeal,
    onTertiary: Colors.white,
    error: FinanceColors.expense,
    onError: Colors.white,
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

  /// Tema singleton: `FinanceShell` lo aplica en cada montaje.
  static final ThemeData dark = _buildDark();

  static ThemeData _buildDark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: _scheme,
      scaffoldBackgroundColor: FinanceColors.background,
      textTheme: _textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: FinanceColors.background,
        foregroundColor: FinanceColors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: FinanceColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: FinanceColors.divider, width: 0.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: FinanceColors.divider,
        thickness: 0.5,
        space: 0.5,
      ),
      iconTheme: const IconThemeData(color: FinanceColors.textSecondary),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FinanceColors.buttonPrimary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FinanceColors.textPrimary,
          side: const BorderSide(color: FinanceColors.divider),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: FinanceColors.textSecondary,
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FinanceColors.cardSubtle,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: FinanceColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: FinanceColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: FinanceColors.income, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: FinanceColors.expense),
        ),
        hintStyle: FinanceTextStyles.caption,
        labelStyle: FinanceTextStyles.caption,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: FinanceColors.card,
        modalBackgroundColor: FinanceColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: FinanceColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: FinanceColors.divider, width: 0.5),
        ),
        titleTextStyle: FinanceTextStyles.sectionTitle,
        contentTextStyle: FinanceTextStyles.body,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: FinanceColors.card,
        headerBackgroundColor: FinanceColors.cardSubtle,
        headerForegroundColor: FinanceColors.textPrimary,
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return FinanceColors.textPrimary;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return FinanceColors.chartTeal;
          }
          return Colors.transparent;
        }),
        todayForegroundColor: const WidgetStatePropertyAll(
          FinanceColors.chartTeal,
        ),
        yearForegroundColor: const WidgetStatePropertyAll(
          FinanceColors.textPrimary,
        ),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return FinanceColors.chartTeal;
          }
          return Colors.transparent;
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: FinanceColors.cardSubtle,
        contentTextStyle: FinanceTextStyles.body,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: FinanceColors.divider, width: 0.5),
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
