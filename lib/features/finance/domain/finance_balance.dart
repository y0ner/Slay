import 'finance_transaction.dart';
import 'money.dart';

/// Calcula el saldo actual de una cuenta a partir de su saldo inicial y
/// TODOS los movimientos que la afectan.
///
/// Reglas (COP, sin conversión de divisa):
/// - Ingreso en la cuenta: suma `amount`.
/// - Gasto desde la cuenta: resta `amount`.
/// - Transferencia saliente: resta `amount + fee`.
/// - Transferencia entrante: suma `amount` (la comisión la paga el origen).
///
/// Es una función pura para poder probar la matemática sin base de datos.
double computeAccountBalance({
  required String accountId,
  required double initialBalance,
  required Iterable<FinanceTransaction> transactions,
}) {
  var balance = initialBalance;

  for (final transaction in transactions) {
    switch (transaction.type) {
      case FinanceTransactionType.income:
        if (transaction.accountId == accountId) {
          balance += transaction.amount;
        }
      case FinanceTransactionType.expense:
        if (transaction.accountId == accountId) {
          balance -= transaction.amount;
        }
      case FinanceTransactionType.transfer:
        if (transaction.accountId == accountId) {
          balance -= transaction.amount + transaction.fee;
        }
        if (transaction.toAccountId == accountId) {
          balance += transaction.amount;
        }
    }
  }

  return roundMoney(balance);
}
