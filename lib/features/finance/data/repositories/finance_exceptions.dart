/// Error de validación de una operación financiera (monto inválido,
/// transferencia sin cuenta destino, categoría de otro tipo, etc.).
///
/// La UI de capas posteriores lo muestra como mensaje al usuario; nunca
/// se debe persistir una transacción que lo dispare.
class FinanceValidationException implements Exception {
  const FinanceValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Se lanza al intentar borrar una cuenta o categoría que todavía tiene
/// movimientos asociados, para no dejar transacciones huérfanas.
class FinanceEntityInUseException implements Exception {
  const FinanceEntityInUseException(this.message);

  final String message;

  @override
  String toString() => message;
}
