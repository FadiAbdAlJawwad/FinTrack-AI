import '../categories/category.dart';
import '../money/money.dart';
import '../money/parse_money.dart';
import '../time/local_date.dart';
import '../wallets/wallet.dart';
import 'note.dart';
import 'transaction.dart';

enum IncomeExpenseType { income, expense }

enum TransactionField {
  type,
  amount,
  wallet,
  category,
  date,
  note,
  toWallet,
  amountReceived,
  fee,
}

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
  sameAsSource,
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
}) {
  final errors = <TransactionField, TransactionFieldError>{};

  if (type == null) {
    errors[TransactionField.type] = TransactionFieldError.empty;
  }

  Money? validAmount;
  if (amountText == null) {
    errors[TransactionField.amount] = TransactionFieldError.empty;
  } else {
    final trimmedAmount = amountText.trim();
    if (trimmedAmount.isEmpty) {
      errors[TransactionField.amount] = TransactionFieldError.empty;
    } else if (trimmedAmount.startsWith('-')) {
      errors[TransactionField.amount] = TransactionFieldError.notPositive;
    } else if (wallet != null) {
      final parseResult = parseMoney(
        amountText,
        wallet.openingBalance.currency,
      );
      switch (parseResult) {
        case ParsedMoney(:final money):
          if (money.minor == 0) {
            errors[TransactionField.amount] = TransactionFieldError.notPositive;
          } else {
            validAmount = money;
          }
        case InvalidAmount(:final error):
          errors[TransactionField.amount] = switch (error) {
            AmountError.empty => TransactionFieldError.empty,
            AmountError.malformed => TransactionFieldError.malformed,
            AmountError.tooManyDecimals =>
              TransactionFieldError.tooManyDecimals,
            AmountError.aboveMaximum => TransactionFieldError.aboveMaximum,
          };
      }
    }
  }

  if (wallet == null) {
    errors[TransactionField.wallet] = TransactionFieldError.empty;
  } else if (wallet.status == WalletStatus.archived) {
    errors[TransactionField.wallet] = TransactionFieldError.archived;
  }

  if (category == null) {
    errors[TransactionField.category] = TransactionFieldError.empty;
  } else if (type != null) {
    final expectedCategoryType = switch (type) {
      IncomeExpenseType.income => CategoryType.income,
      IncomeExpenseType.expense => CategoryType.expense,
    };
    if (category.type != expectedCategoryType) {
      errors[TransactionField.category] = TransactionFieldError.wrongType;
    }
  }

  if (date == null) {
    errors[TransactionField.date] = TransactionFieldError.empty;
  } else if (date.isAfter(today)) {
    errors[TransactionField.date] = TransactionFieldError.inFuture;
  }

  Note? validNote;
  final noteResult = Note.parse(noteText);
  switch (noteResult) {
    case ValidNote(:final value):
      validNote = value;
    case NoNote():
      validNote = null;
    case InvalidNote():
      errors[TransactionField.note] = TransactionFieldError.tooLong;
  }

  if (errors.isEmpty &&
      type != null &&
      wallet != null &&
      category != null &&
      validAmount != null &&
      date != null) {
    final transaction = switch (type) {
      IncomeExpenseType.income => Income(
        id: id,
        walletId: wallet.id,
        categoryId: category.id,
        amount: validAmount,
        date: date,
        note: validNote,
      ),
      IncomeExpenseType.expense => Expense(
        id: id,
        walletId: wallet.id,
        categoryId: category.id,
        amount: validAmount,
        date: date,
        note: validNote,
      ),
    };
    return ValidIncomeExpense(transaction);
  }

  return InvalidIncomeExpense(Map.unmodifiable(errors));
}
