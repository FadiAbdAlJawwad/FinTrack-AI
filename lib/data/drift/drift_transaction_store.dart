import '../../domain/money/money.dart';
import '../../domain/transactions/transaction.dart';
import '../../domain/transactions/transaction_store.dart';
import 'app_database.dart';
import 'transactions_writer.dart';

/// AC-05.7, ADR-0013, R-01, P-10: Drift adapter of TransactionStore.
/// watchAll: kinds income and expense only (a transfer fee row is an Expense; kind 'transfer' rows wait for B-10), deleted rows excluded,
/// category through effectiveCategoryJoin / effectiveCategoryId, order date desc then id desc.
/// Decode (OI-26, OI-27) throws CorruptStoredValueException, emitted as a stream error: kind not income/expense; walletId or effective categoryId null;
/// amountMinor null or outside 1..maxMinorUnits; currency unknown; note that Note.parse does not return as ValidNote with the same text.
/// balanceOf: one SQL aggregate (customSelect with variables) over non-deleted rows: openingBalanceMinor + income − expense on walletId
/// − amountSentMinor on fromWalletId + amountReceivedMinor on toWalletId; Money in the wallet currency.
/// Unknown or deleted wallet → StateError; unknown wallet currency → CorruptStoredValueException.
/// create: maps Income/Expense to TransactionDto (note null when absent, deleted false) and calls TransactionsWriter.saveIncomeExpense.
class DriftTransactionStore implements TransactionStore {
  DriftTransactionStore(this._db, this._writer);

  // ignore: unused_field
  final AppDatabase _db;
  // ignore: unused_field
  final TransactionsWriter _writer;

  @override
  Stream<List<Transaction>> watchAll() => throw UnimplementedError('B09-9');

  @override
  Future<Money> balanceOf(String walletId) => throw UnimplementedError('B09-9');

  @override
  Future<void> create(Transaction transaction) =>
      throw UnimplementedError('B09-9');
}
