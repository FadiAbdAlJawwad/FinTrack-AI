import '../money/money.dart';
import '../time/local_date.dart';
import 'note.dart';

/// Closed family (M2). Transfer joins in B-10 (P-5).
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
    this.transferId,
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

  /// Set only on a transfer fee (M3, I-07); written only through its Transfer (P-5).
  final String? transferId;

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
          note == other.note &&
          transferId == other.transferId;

  @override
  int get hashCode =>
      Object.hash(id, walletId, categoryId, amount, date, note, transferId);
}

/// One record moving money between two different wallets (M2). sent is in the source wallet currency, received in the destination wallet currency (I-05; checked against the wallets by validation in B10-2). fee is the optional transfer fee in the source currency; its wallet (source), category (Fees) and date (the transfer's) are derived, not stored here (I-06, P-6).
final class Transfer extends Transaction {
  Transfer({
    required this.id,
    required this.fromWalletId,
    required this.toWalletId,
    required this.sent,
    required this.received,
    this.fee,
    required this.date,
    this.note,
  }) {
    if (sent.minor <= 0) {
      throw ArgumentError.value(sent.minor, 'sent', 'must be > 0 (I-01)');
    }
    if (received.minor <= 0) {
      throw ArgumentError.value(
        received.minor,
        'received',
        'must be > 0 (I-01)',
      );
    }
    if (fromWalletId == toWalletId) {
      throw ArgumentError.value(
        toWalletId,
        'toWalletId',
        'must differ from fromWalletId (I-04)',
      );
    }
    if (sent.currency == received.currency && sent.minor != received.minor) {
      throw ArgumentError.value(
        received,
        'received',
        'must equal sent in the same currency (I-05)',
      );
    }
    final f = fee;
    if (f != null && f.minor <= 0) {
      throw ArgumentError.value(
        f.minor,
        'fee',
        'must be > 0 when present (AC-06.4)',
      );
    }
    if (f != null && f.currency != sent.currency) {
      throw ArgumentError.value(f, 'fee', 'must be in the sent currency (P-6)');
    }
  }

  @override
  final String id;
  final String fromWalletId;
  final String toWalletId;
  final Money sent;
  final Money received;
  final Money? fee;
  @override
  final LocalDate date;
  @override
  final Note? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Transfer &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          fromWalletId == other.fromWalletId &&
          toWalletId == other.toWalletId &&
          sent == other.sent &&
          received == other.received &&
          fee == other.fee &&
          date == other.date &&
          note == other.note;

  @override
  int get hashCode => Object.hash(
    id,
    fromWalletId,
    toWalletId,
    sent,
    received,
    fee,
    date,
    note,
  );
}
