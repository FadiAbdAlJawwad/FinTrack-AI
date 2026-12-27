import '../money/money.dart';
import 'transaction.dart';

/// R-11 result. needsConfirmation → the UI shows MSG-06; a confirmed save does not check again (P-9).
enum OverdraftCheck { clear, needsConfirmation }

/// R-11, AC-05.6: Income → clear; Expense → needsConfirmation when amount.minor > balance.minor, else clear (equal is clear).
/// balance is the current wallet balance (R-01, may be negative). Currency mismatch between amount and balance → ArgumentError.
/// R-11, AC-06.8, P-9: Transfer → total = sent + fee (fee null → sent); received is never read (it is in the destination currency).
/// needsConfirmation when total.minor > balance.minor, else clear (equal is clear). balance is the source wallet balance; total currency != balance currency → ArgumentError.
/// Exhaustive switch over Transaction with no default.
OverdraftCheck checkOverdraft(Transaction transaction, Money balance) {
  final amount = switch (transaction) {
    Income(amount: final a) => a,
    Expense(amount: final a) => a,
    Transfer(sent: final s, fee: final f) => f == null ? s : s.plus(f),
  };

  if (amount.currency != balance.currency) {
    throw ArgumentError(
      'Currency mismatch: ${amount.currency} vs ${balance.currency}',
    );
  }

  return switch (transaction) {
    Income() => OverdraftCheck.clear,
    Expense() =>
      amount.minor > balance.minor
          ? OverdraftCheck.needsConfirmation
          : OverdraftCheck.clear,
    Transfer() =>
      amount.minor > balance.minor
          ? OverdraftCheck.needsConfirmation
          : OverdraftCheck.clear,
  };
}
