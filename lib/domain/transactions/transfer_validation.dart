import '../time/local_date.dart';
import '../wallets/wallet.dart';
import 'income_expense_validation.dart';
import 'transaction.dart';

sealed class TransferValidation {
  const TransferValidation();
}

final class ValidTransfer extends TransferValidation {
  const ValidTransfer(this.value);

  final Transfer value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValidTransfer &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class InvalidTransfer extends TransferValidation {
  const InvalidTransfer(this.errors);

  final Map<TransactionField, TransactionFieldError> errors;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvalidTransfer &&
          runtimeType == other.runtimeType &&
          _mapEquals(errors, other.errors);

  @override
  int get hashCode => Object.hashAllUnordered(
    errors.entries.map((e) => Object.hash(e.key, e.value)),
  );
}

bool _mapEquals(Map a, Map b) {
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (!b.containsKey(key) || a[key] != b[key]) return false;
  }
  return true;
}

/// Returns every field error at once (P-8, BR-06). Source wallet errors use TransactionField.wallet.
/// from null → wallet: empty; from archived → wallet: archived (I-13).
/// to null → toWallet: empty; to.id == from?.id → toWallet: sameAsSource (AC-06.6, I-04; checked before archived); to archived → toWallet: archived (I-13).
/// amountText → amount, same rules and error mapping as validateIncomeExpense, parsed in from's currency only when from is given (AC-05.4, AC-05.12).
/// Received, checked only when from and to are given: same currency → receivedText ignored, received = sent (I-05); different currency → null or blank → amountReceived: empty (AC-06.7, MSE 33 Q1), otherwise the amount rules parsed in to's currency → amountReceived errors.
/// feeText → fee, checked only when from is given: null, blank, or parses to 0 → no fee; starts with '-' → notPositive; otherwise parsed in from's currency with the same error mapping (AC-06.4).
/// date null → date: empty; after today → date: inFuture (I-09). Note.parse(noteText): InvalidNote → note: tooLong.
/// Valid → ValidTransfer(Transfer(id, from.id, to.id, sent, received, fee, date, note)).
TransferValidation validateTransfer({
  required String id,
  Wallet? from,
  Wallet? to,
  String? amountText,
  String? receivedText,
  String? feeText,
  LocalDate? date,
  String noteText = '',
  required LocalDate today,
}) {
  throw UnimplementedError('B10-2');
}
