import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/router/app_router.dart';
import '../local/app_database.dart';

/// Repositorio de autenticación. Métodos delgados sobre Supabase.
class AuthRepository {
  AuthRepository(this._client, {AppDatabase? db}) : _db = db;
  final SupabaseClient _client;
  final AppDatabase? _db;

  SupabaseClient get client => _client;

  User? get currentUser => _client.auth.currentUser;
  Session? get currentSession => _client.auth.currentSession;

  /// Inicia sesión con email y contraseña.
  Future<AuthResponse> signIn(String email, String password) =>
      _client.auth.signInWithPassword(email: email, password: password);

  /// Registra un usuario nuevo.
  Future<AuthResponse> signUp(String email, String password) =>
      _client.auth.signUp(email: email, password: password);

  /// Cierra la sesión local e invalida credenciales.
  ///
  /// Antes de invalidar la sesión se borra el estado local de Finanzas
  /// (datos, snapshots y operaciones pendientes): en un dispositivo
  /// compartido el siguiente usuario no debe ver ni heredar nada del
  /// anterior, y RLS rechazaría sus operaciones pendientes.
  Future<void> signOut() async {
    try {
      await _purgeLocalFinanceData();
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      // Ignorar errores de red remota; la sesión local queda invalidada de todos modos.
    } finally {
      // Si el signOut remoto falló después de purgar, no hay nada más que
      // limpiar. Si falló antes (DB bloqueada), se reintenta una vez aquí
      // para no dejar datos del usuario A visibles para el usuario B.
      await _purgeLocalFinanceData();
    }
  }

  Future<void> _purgeLocalFinanceData() async {
    final db = _db;
    if (db == null) return;
    try {
      await db.clearFinanceData();
    } catch (error) {
      debugPrint('AuthRepository: no se pudo limpiar Finanzas: $error');
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(supabaseClientProvider),
    db: ref.watch(appDatabaseProvider),
  );
});
