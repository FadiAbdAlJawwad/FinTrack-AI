import '../categories/category.dart';
import '../time/local_date.dart';
import '../wallets/wallet.dart';
import 'transaction.dart';

enum IncomeExpenseType { income, expense }

enum TransactionField { type, amount, wallet, category, date, note }

enum TransactionFieldError {
  empty,
  malformed,
  tooManyDecimals,
  notPositive,
  aboveMaximum,
  archived,
  wrongType,
  inFuture,
  tooLong,
}

sealed class IncomeExpenseValidation {
  const IncomeExpenseValidation();
}

final class ValidIncomeExpense extends IncomeExpenseValidation {
  const ValidIncomeExpense(this.value);

  final Transaction value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValidIncomeExpense &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class InvalidIncomeExpense extends IncomeExpenseValidation {
  const InvalidIncomeExpense(this.errors);

  final Map<TransactionField, TransactionFieldError> errors;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvalidIncomeExpense &&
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

/// Returns every field error at once (P-6, AC-05.3). Rules, documented on the function:
/// type null → type: empty (AC-05.2).
/// amountText null or blank → amount: empty; starts with '-' after trim, or parses to 0 → notPositive (AC-05.4, I-01);
///   otherwise parseMoney(amountText, wallet.currency) — pass the raw text, do not trim first (raw cap, OI-27 KR-2) — mapping malformed, tooManyDecimals, aboveMaximum (AC-05.12); the amount is parsed only when a wallet is given.
/// wallet null → wallet: empty; wallet.status archived → wallet: archived (I-13).
/// category null → category: empty; category.type does not match type (expense ↔ CategoryType.expense) → category: wrongType (I-10); checked only when type is given.
/// date null → date: empty; date.isAfter(today) → date: inFuture (AC-05.5, I-09).
/// Note.parse(noteText): InvalidNote → note: tooLong; NoNote → note null (AC-05.11).
/// Valid → ValidIncomeExpense(Income(...) or Expense(...)) with the given id, wallet.id, category.id, the parsed Money, date, note.
IncomeExpenseValidation validateIncomeExpense({
  required String id,
  IncomeExpenseType? type,
  String? amountText,
  Wallet? wallet,
  Category? category,
  LocalDate? date,
  String noteText = '',
  required LocalDate today,
}) => throw UnimplementedError('B09-3');
