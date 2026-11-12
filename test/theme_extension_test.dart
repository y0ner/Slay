import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slay_flutter/core/theme/terminal_theme.dart';

void main() {
  group('Slay Design System & ThemeExtension Tests', () {
    testWidgets('SlayColors se resuelve correctamente en modo claro y oscuro', (
      tester,
    ) async {
      late BuildContext lightCtx;
      late BuildContext darkCtx;

      await tester.pumpWidget(
        MaterialApp(
          theme: TerminalTheme.light,
          darkTheme: TerminalTheme.dark,
          home: Column(
            children: [
              Builder(
                builder: (ctx) {
                  lightCtx = ctx;
                  return const SizedBox();
                },
              ),
              Theme(
                data: TerminalTheme.dark,
                child: Builder(
                  builder: (ctx) {
                    darkCtx = ctx;
                    return const SizedBox();
                  },
                ),
              ),
            ],
          ),
        ),
      );

      final lightColors = lightCtx.colors;
      final darkColors = darkCtx.colors;

      expect(lightColors.bg, SlayPrimitives.dayBg);
      expect(lightColors.fg, SlayPrimitives.dayFg);
      expect(lightColors.accent, SlayPrimitives.dayAccent);

      expect(darkColors.bg, SlayPrimitives.nightBg);
      expect(darkColors.fg, SlayPrimitives.nightFg);
      expect(darkColors.accent, SlayPrimitives.nightAccent);
      expect(darkColors.chartPalette.length, 9);
    });

    testWidgets('SlaySpacing provee la escala métrica armónica y área táctil', (
      tester,
    ) async {
      late BuildContext testCtx;

      await tester.pumpWidget(
        MaterialApp(
          theme: TerminalTheme.dark,
          home: Builder(
            builder: (ctx) {
              testCtx = ctx;
              return const SizedBox();
            },
          ),
        ),
      );

      final spacing = testCtx.spacing;

      expect(spacing.xxs, 2.0);
      expect(spacing.xs, 4.0);
      expect(spacing.sm, 8.0);
      expect(spacing.md, 12.0);
      expect(spacing.lg, 16.0);
      expect(spacing.xl, 24.0);
      expect(spacing.xxl, 32.0);
      expect(spacing.xxxl, 48.0);
      expect(spacing.minTouchTarget, 44.0);

      expect(spacing.insetsSm, const EdgeInsets.all(8.0));
      expect(spacing.cardPadding, const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0));
    });

    testWidgets('SlayMotion colapsa a Duration.zero con accesibilidad de movimiento reducido', (
      tester,
    ) async {
      late BuildContext normalCtx;

      await tester.pumpWidget(
        MaterialApp(
          theme: TerminalTheme.dark,
          home: Builder(
            builder: (ctx) {
              normalCtx = ctx;
              return const SizedBox();
            },
          ),
        ),
      );

      final motion = normalCtx.motion;
      expect(motion.resolve(normalCtx, motion.normal), const Duration(milliseconds: 250));

      // Probar con MediaQuery de movimiento reducido activado
      await tester.pumpWidget(
        MaterialApp(
          theme: TerminalTheme.dark,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Builder(
              builder: (reducedCtx) {
                expect(motion.resolve(reducedCtx, motion.normal), Duration.zero);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });
  });
}
