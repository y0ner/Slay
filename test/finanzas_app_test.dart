import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slay_flutter/finanzas/finanzas_router.dart';
import 'package:slay_flutter/finanzas/web_safe_area.dart';

void main() {
  group('finanzasRedirect', () {
    test('sin sesión siempre lleva al login', () {
      expect(
        finanzasRedirect(signedIn: false, location: '/finance/accounts'),
        '/login',
      );
      expect(finanzasRedirect(signedIn: false, location: '/login'), isNull);
    });

    test('con sesión entra a Finanzas y respeta la pestaña abierta', () {
      expect(
        finanzasRedirect(signedIn: true, location: '/login'),
        financeHomePath,
      );
      expect(finanzasRedirect(signedIn: true, location: '/'), financeHomePath);
      expect(
        finanzasRedirect(signedIn: true, location: '/finance/stats'),
        isNull,
      );
    });
  });

  group('WebSafeArea', () {
    Future<MediaQueryData> pump(WidgetTester tester, double keyboard) async {
      late MediaQueryData seen;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(viewInsets: EdgeInsets.only(bottom: keyboard)),
          child: WebSafeArea(
            readInsets: () => const EdgeInsets.only(top: 47, bottom: 34),
            child: Builder(
              builder: (context) {
                seen = MediaQuery.of(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      return seen;
    }

    testWidgets('aporta la muesca y la barra de inicio', (tester) async {
      final data = await pump(tester, 0);
      expect(data.padding, const EdgeInsets.only(top: 47, bottom: 34));
    });

    testWidgets('con teclado no deja hueco abajo', (tester) async {
      final data = await pump(tester, 300);
      expect(data.padding, const EdgeInsets.only(top: 47));
      expect(data.viewPadding.bottom, 34);
    });
  });
}
