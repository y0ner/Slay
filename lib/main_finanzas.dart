import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/supabase/supabase_config.dart';
import 'features/finance/presentation/finance_standalone.dart';
import 'finanzas/finanzas_app.dart';

/// Entrada de Slay Finanzas (`./run.sh build-finanzas`).
///
/// Comparte cuenta y datos con Slay: al iniciar sesión se descargan los
/// movimientos guardados en Supabase.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!SupabaseConfig.isConfigured) {
    throw StateError('Faltan SUPABASE_URL y SUPABASE_ANON_KEY.');
  }
  await Future.wait<void>([
    initializeDateFormatting('es_ES', null),
    Supabase.initialize(
      url: SupabaseConfig.url,
      // ignore: deprecated_member_use
      anonKey: SupabaseConfig.anonKey,
    ),
  ]);
  runApp(
    ProviderScope(
      overrides: [financeStandaloneProvider.overrideWithValue(true)],
      child: const FinanzasApp(),
    ),
  );
}
