import '../money/money.dart';
import '../time/local_date.dart';
import 'note.dart';

/// Closed family (M2). Transfer joins in B-10 (P-3).
sealed class Transaction {
  String get id;
  LocalDate get date;
  Note? get note;
}

/// Income transaction where [amount] is in the wallet currency (AC-05.7).
final class Income extends Transaction {
  Income({
    required this.id,
    required this.walletId,
    required this.categoryId,
    required this.amount,
    required this.date,
    this.note,
  }) {
    if (amount.minor <= 0) {
      throw ArgumentError.value(amount.minor, 'amount', 'must be > 0 (I-01)');
    }
  }

  @override
  final String id;
  final String walletId;
  final String categoryId;
  final Money amount;
  @override
  final LocalDate date;
  @override
  final Note? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Income &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          walletId == other.walletId &&
          categoryId == other.categoryId &&
          amount == other.amount &&
          date == other.date &&
          note == other.note;

  @override
  int get hashCode => Object.hash(id, walletId, categoryId, amount, date, note);
}

/// Expense transaction where [amount] is in the wallet currency (AC-05.7).
final class Expense extends Transaction {
  Expense({
    required this.id,
    required this.walletId,
    required this.categoryId,
    required this.amount,
    required this.date,
    this.note,
  }) {
    if (amount.minor <= 0) {
      throw ArgumentError.value(amount.minor, 'amount', 'must be > 0 (I-01)');
    }
  }

  @override
  final String id;
  final String walletId;
  final String categoryId;
  final Money amount;
  @override
  final LocalDate date;
  @override
  final Note? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Expense &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          walletId == other.walletId &&
          categoryId == other.categoryId &&
          amount == other.amount &&
          date == other.date &&
          note == other.note;

  @override
  int get hashCode => Object.hash(id, walletId, categoryId, amount, date, note);
}
