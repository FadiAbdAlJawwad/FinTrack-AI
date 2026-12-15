import 'package:drift/drift.dart';

import '../../domain/money/currency_code.dart';
import '../../domain/money/money.dart';
import '../../domain/time/local_date.dart';
import '../../domain/transactions/note.dart';
import '../../domain/transactions/transaction.dart';
import '../../domain/transactions/transaction_store.dart';
import 'app_database.dart';
import 'corrupt_stored_value_exception.dart';
import 'effective_category.dart';
import 'transactions_writer.dart';

/// AC-05.7, ADR-0013, R-01, P-10: Drift adapter of TransactionStore.
/// watchAll: kinds income, expense and transfer; deleted rows excluded; category through effectiveCategoryJoin / effectiveCategoryId (income and expense only; a transfer has no category); order date desc then id desc.
/// Income and expense decode (OI-26, OI-27) throws CorruptStoredValueException, emitted as a stream error: walletId null; amountMinor null or outside 1..maxMinorUnits; currency unknown; note that Note.parse does not return as ValidNote with the same text. An expense row with a transferId decodes as Expense(transferId: …) (M3).
/// Transfer decode: fromWalletId or toWalletId null; amountSentMinor or amountReceivedMinor null or outside 1..maxMinorUnits; sentCurrency or receivedCurrency unknown; note as above → CorruptStoredValueException on that column.
/// fee = the decoded non-deleted expense in the same result whose transferId is the transfer id, as its amount; none → fee null. The Transfer constructor's ArgumentError (I-04, I-05, fee currency) → CorruptStoredValueException('transactions', 'transfer', id). Fee I-06 values are not checked on read (the writer enforces them).
/// Any other kind → CorruptStoredValueException on 'kind'.
/// balanceOf: one SQL aggregate (customSelect with variables) over non-deleted rows: openingBalanceMinor + income − expense on walletId
/// − amountSentMinor on fromWalletId + amountReceivedMinor on toWalletId; Money in the wallet currency.
/// Unknown or deleted wallet → StateError; unknown wallet currency → CorruptStoredValueException.
/// create: Income/Expense → TransactionDto (note null when absent, deleted false) → TransactionsWriter.saveIncomeExpense; Expense with transferId → ArgumentError before any write.
/// Transfer → transfer DTO (kind 'transfer', fromWalletId, toWalletId, amountSentMinor, sentCurrency, amountReceivedMinor, receivedCurrency, date, note, deleted false; walletId, categoryId, amountMinor, currency null) and, when fee != null, fee DTO (id '${id}-fee', kind 'expense', walletId fromWalletId, categoryId 'sys-fees', amountMinor and currency from fee, same date, note null, transferId id, deleted false) → TransactionsWriter.saveTransfer.
class DriftTransactionStore implements TransactionStore {
  DriftTransactionStore(this._db, this._writer);

  final AppDatabase _db;
  final TransactionsWriter _writer;

  @override
  Stream<List<Transaction>> watchAll() {
    final query =
        _db.select(_db.transactions).join([effectiveCategoryJoin(_db)])
          ..addColumns([effectiveCategoryId(_db)])
          ..where(
            _db.transactions.deleted.equals(false) &
                _db.transactions.kind.equals('transfer').not(),
          )
          ..orderBy([
            OrderingTerm.desc(_db.transactions.date),
            OrderingTerm.desc(_db.transactions.id),
          ]);

    return query.watch().map((rows) => rows.map(_toDomain).toList());
  }

  Transaction _toDomain(TypedResult row) {
    final t = row.readTable(_db.transactions);
    final categoryId = row.read(effectiveCategoryId(_db));

    if (t.kind != 'income' && t.kind != 'expense') {
      throw CorruptStoredValueException('transactions', 'kind', t.kind);
    }

    if (t.walletId == null) {
      throw const CorruptStoredValueException(
        'transactions',
        'wallet_id',
        'null',
      );
    }

    if (categoryId == null) {
      throw const CorruptStoredValueException(
        'transactions',
        'category_id',
        'null',
      );
    }

    final amountMinor = t.amountMinor;
    if (amountMinor == null || amountMinor < 1 || amountMinor > maxMinorUnits) {
      throw CorruptStoredValueException(
        'transactions',
        'amount_minor',
        amountMinor?.toString() ?? 'null',
      );
    }

    final rawCurrency = t.currency;
    final currency = rawCurrency != null
        ? CurrencyCode.fromIso(rawCurrency)
        : null;
    if (currency == null) {
      throw CorruptStoredValueException(
        'transactions',
        'currency',
        rawCurrency ?? 'null',
      );
    }

    final rawNote = t.note;
    Note? note;
    if (rawNote != null) {
      final noteResult = Note.parse(rawNote);
      if (noteResult is! ValidNote || noteResult.value.value != rawNote) {
        throw CorruptStoredValueException('transactions', 'note', rawNote);
      }
      note = noteResult.value;
    }

    final money = Money(amountMinor, currency);

    if (t.kind == 'income') {
      return Income(
        id: t.id,
        walletId: t.walletId!,
        categoryId: categoryId,
        amount: money,
        date: t.date,
        note: note,
      );
    } else {
      return Expense(
        id: t.id,
        walletId: t.walletId!,
        categoryId: categoryId,
        amount: money,
        date: t.date,
        note: note,
      );
    }
  }

  @override
  Future<Money> balanceOf(String walletId) async {
    final wallet = await (_db.select(
      _db.wallets,
    )..where((w) => w.id.equals(walletId))).getSingleOrNull();

    if (wallet == null || wallet.deleted) {
      throw StateError('Wallet not found or deleted: $walletId');
    }

    final currency = CurrencyCode.fromIso(wallet.currency);
    if (currency == null) {
      throw CorruptStoredValueException('wallets', 'currency', wallet.currency);
    }

    final row = await _db
        .customSelect(
          'SELECT '
          "COALESCE(SUM(CASE WHEN kind = 'income' AND wallet_id = ?1 THEN amount_minor ELSE 0 END), 0) "
          "- COALESCE(SUM(CASE WHEN kind = 'expense' AND wallet_id = ?1 THEN amount_minor ELSE 0 END), 0) "
          "- COALESCE(SUM(CASE WHEN kind = 'transfer' AND from_wallet_id = ?1 THEN amount_sent_minor ELSE 0 END), 0) "
          "+ COALESCE(SUM(CASE WHEN kind = 'transfer' AND to_wallet_id = ?1 THEN amount_received_minor ELSE 0 END), 0) AS delta "
          'FROM transactions '
          'WHERE deleted = 0 AND (wallet_id = ?1 OR from_wallet_id = ?1 OR to_wallet_id = ?1)',
          variables: [Variable.withString(walletId)],
          readsFrom: {_db.transactions},
        )
        .getSingle();

    final delta = row.read<int>('delta');
    return Money(wallet.openingBalanceMinor + delta, currency);
  }

  @override
  Future<void> create(Transaction transaction) async {
    final String kind;
    final String walletId;
    final String categoryId;
    final Money amount;
    final LocalDate date;
    final Note? note;

    switch (transaction) {
      case Income():
        kind = 'income';
        walletId = transaction.walletId;
        categoryId = transaction.categoryId;
        amount = transaction.amount;
        date = transaction.date;
        note = transaction.note;
      case Expense():
        kind = 'expense';
        walletId = transaction.walletId;
        categoryId = transaction.categoryId;
        amount = transaction.amount;
        date = transaction.date;
        note = transaction.note;
      case Transfer():
        throw UnimplementedError('B10-5');
    }

    final dto = TransactionDto(
      id: transaction.id,
      kind: kind,
      date: date,
      note: note?.value,
      walletId: walletId,
      categoryId: categoryId,
      amountMinor: amount.minor,
      currency: amount.currency.isoCode,
      deleted: false,
    );

    await _writer.saveIncomeExpense(dto);
  }
}
