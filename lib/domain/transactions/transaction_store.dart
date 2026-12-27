import '../money/money.dart';
import 'transaction.dart';

/// Persistence port for transactions (M2). Writes run only inside `UnitOfWork.run` (ADR-0010 rule 5).
abstract interface class TransactionStore {
  /// AC-05.7, ADR-0013: non-deleted transactions of the kinds that Transaction models (Income, Expense, Transfer; P-6),
  /// with categoryId already resolved to the effective category (deleted or missing category row → matching "Other").
  /// A transfer fee row is an Expense with transferId (M3) and is also attached to its Transfer as fee (P-6).
  /// Order: date descending, then id descending (ties within a day are stable, not chronological).
  /// A stored row that cannot be decoded is emitted as a stream error (CorruptStoredValueException in lib/data, OI-26, P-13).
  Stream<List<Transaction>> watchAll();

  /// R-01, P-9: openingBalanceMinor + income − expense − amountSent (source) + amountReceived (destination),
  /// over every kind including transfers, excluding deleted rows; in the wallet currency.
  /// Unknown or deleted walletId → StateError (callers pass a wallet they already hold).
  Future<Money> balanceOf(String walletId);

  /// P-10, OI-12: inserts the transaction and one outbox row; on the wallet's first transaction the same outbox row
  /// also carries the wallet update hasTransactions: true. Does not validate: callers use validateIncomeExpense or validateTransfer first. Transfer: one outbox row for the transfer, its fee and both wallet flags (P-6, P-7). Expense with transferId → ArgumentError (P-5: a fee is created only through its transfer).
  Future<void> create(Transaction transaction);
}
