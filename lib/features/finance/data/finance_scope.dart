import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/local/app_database.dart';

/// Resuelve el `user_id` de la sesión activa en el momento de la consulta.
///
/// Se usa un callback en vez de un valor fijo porque el repositorio se
/// construye una sola vez y la sesión puede cambiar (login/logout) sin
/// que el provider se reconstruya.
typedef FinanceUserIdResolver = String? Function();

/// `user_id` de la sesión activa, leído en el momento de cada consulta.
///
/// No se guarda en el repositorio porque se construye una sola vez y la
/// sesión cambia con login/logout sin que el provider se reconstruya.
String? financeCurrentUserId() {
  try {
    return Supabase.instance.client.auth.currentUser?.id;
  } catch (_) {
    // Supabase no inicializado (tests de widgets con DB en memoria) o sin
    // sesión: los repositorios operan sin filtro, como antes del
    // aislamiento. En la app real el módulo de Finanzas está detrás del
    // login, así que la sesión siempre existe cuando hay datos que ver.
    return null;
  }
}

/// Alcance local de las consultas de Finanzas.
///
/// - Si el repositorio se construyó **sin** resolver (`isScoped == false`),
///   opera sobre toda la tabla. Es el modo que usan los tests que ejercitan
///   la lógica del repositorio sin levantar Supabase.
/// - Si se construyó **con** resolver, cada consulta se limita al usuario
///   actual y, antes de la primera consulta de cada usuario, se adoptan las
///   filas heredadas con `user_id = ''`.
class FinanceLocalScope {
  FinanceLocalScope(this._resolver);

  final FinanceUserIdResolver? _resolver;
  final Set<String> _adoptedUsers = <String>{};

  /// `true` cuando el repositorio fue construido con un resolvedor real y
  /// por lo tanto debe respetar el aislamiento multi-cuenta.
  bool get isScoped => _resolver != null;

  /// Devuelve el `user_id` a usar en la consulta.
  ///
  /// `null` significa "sin filtro": el repositorio se construyó sin\n  /// resolvedor (tests de repositorio) o no hay sesión resoluble.
  Future<String?> resolve(AppDatabase db) async {
    final resolver = _resolver;
    if (resolver == null) return null;

    final userId = resolver();
    if (userId == null || userId.isEmpty) return null;

    if (_adoptedUsers.add(userId)) {
      await db.adoptLegacyFinanceRows(userId);
    }
    return userId;
  }
}
