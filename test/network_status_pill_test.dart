import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slay_flutter/core/theme/terminal_theme.dart';
import 'package:slay_flutter/data/sync/sync_service.dart';
import 'package:slay_flutter/data/sync/sync_state.dart';
import 'package:slay_flutter/widgets/network_status_pill.dart';

void main() {
  Widget buildTestableWidget(SyncStatus status) {
    return ProviderScope(
      overrides: [
        syncStatusProvider.overrideWith((ref) => Stream.value(status)),
      ],
      child: MaterialApp(
        theme: TerminalTheme.dark,
        home: const Scaffold(
          body: Stack(
            children: [
              Positioned(top: 0, left: 0, right: 0, child: NetworkStatusPill()),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('NetworkStatusPill está oculto en estado idle', (tester) async {
    await tester.pumpWidget(
      buildTestableWidget(
        const SyncStatus(isOnline: true, state: SyncState.idle, pendingCount: 0),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('hidden')), findsOneWidget);
    expect(find.text('sincronizado'), findsNothing);
  });

  testWidgets('NetworkStatusPill muestra sincronizado como píldora compacta sin subrayado', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestableWidget(
        const SyncStatus(
          isOnline: true,
          state: SyncState.synced,
          pendingCount: 0,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('sincronizado'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_done_rounded), findsOneWidget);

    final textWidget = tester.widget<Text>(find.text('sincronizado'));
    expect(textWidget.style?.decoration, TextDecoration.none);
  });

  testWidgets('NetworkStatusPill muestra sincronizando… con ícono rotativo', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestableWidget(
        const SyncStatus(
          isOnline: true,
          state: SyncState.syncing,
          pendingCount: 0,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('sincronizando…'), findsOneWidget);
    expect(find.byIcon(Icons.sync_rounded), findsOneWidget);
  });

  testWidgets('NetworkStatusPill muestra sin internet cuando no hay conexión', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestableWidget(
        const SyncStatus(
          isOnline: false,
          state: SyncState.idle,
          pendingCount: 2,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('sin internet · 2 pendientes'), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
  });
}
