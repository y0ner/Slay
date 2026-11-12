/// Contrato mínimo que usan los repositorios de Finanzas para encolar
/// cambios. Se separa de [FinanceSyncService] para que los tests de los
/// repositorios puedan inyectar una cola falsa sin levantar Supabase.
abstract class FinanceSyncQueue {
  Future<void> enqueue({
    required String op,
    required String tableName,
    required Map<String, dynamic> payload,
  });
}
