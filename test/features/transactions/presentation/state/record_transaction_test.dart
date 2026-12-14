import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:fin_track_ai/domain/transactions/transaction_store.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/record_transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../support/drift_test_harness.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late RecordTransaction record;
  late TransactionStore store;

  setUp(() async {
    db = openTestDb();
    await seedWallet(db, id: 'w1', currency: 'USD', openingBalanceMinor: 10000);
    await seedCategory(db, id: 'def-food', type: 'expense');
    await seedCategory(db, id: 'def-salary', type: 'income');
    container = containerFor(db);
    record = await container.read(recordTransactionProvider.future);
    store = await container.read(transactionStoreProvider.future);
  });

  test(
    'AC-05.1 P-10 #51: a valid expense is saved with one outbox row',
    () async {
      final result = await record(
        type: IncomeExpenseType.expense,
        amountText: '25.50',
        wallet: walletOf(id: 'w1'),
        category: categoryOf(id: 'def-food', type: CategoryType.expense),
        date: LocalDate(2026, 12, 10),
        noteText: 'lunch',
      );

      expect(result, equals(const RecordSaved('t-1')));

      final list = await store.watchAll().first;
      expect(list, hasLength(1));
      final tx = list.single as Expense;
      expect(tx.id, equals('t-1'));
      expect(tx.amount, equals(const Money(2550, CurrencyCode.usd)));
      expect(tx.note?.value, equals('lunch'));

      final outbox = await db.select(db.outbox).get();
      expect(outbox, hasLength(1));

      final w1Row = await (db.select(
        db.wallets,
      )..where((w) => w.id.equals('w1'))).getSingle();
      expect(w1Row.hasTransactions, isTrue);
    },
  );

  test('AC-05.3 P-6 #52: missing fields are all rejected at once and nothing is written', () async {
    final result = await record();

    expect(
      result,
      equals(
        const RecordRejected({
          TransactionField.type: TransactionFieldError.empty,
          TransactionField.amount: TransactionFieldError.empty,
          TransactionField.wallet: TransactionFieldError.empty,
          TransactionField.category: TransactionFieldError.empty,
          TransactionField.date: TransactionFieldError.empty,
        }),
      ),
    );

    final txs = await db.select(db.transactions).get();
    expect(txs, isEmpty);

    final outbox = await db.select(db.outbox).get();
    expect(outbox, isEmpty);
  });

  test('AC-05.6 R-11 #53: an expense above the balance asks for confirmation and writes nothing', () async {
    final result = await record(
      type: IncomeExpenseType.expense,
      amountText: '100.01',
      wallet: walletOf(id: 'w1'),
      category: categoryOf(id: 'def-food', type: CategoryType.expense),
      date: LocalDate(2026, 12, 10),
    );

    expect(result, equals(const RecordNeedsConfirmation()));

    final txs = await db.select(db.transactions).get();
    expect(txs, isEmpty);

    final outbox = await db.select(db.outbox).get();
    expect(outbox, isEmpty);
  });

  test('AC-05.6 P-9 #54: a confirmed overdraft is saved and the balance goes negative', () async {
    final result = await record(
      type: IncomeExpenseType.expense,
      amountText: '100.01',
      wallet: walletOf(id: 'w1'),
      category: categoryOf(id: 'def-food', type: CategoryType.expense),
      date: LocalDate(2026, 12, 10),
      overdraftConfirmed: true,
    );

    expect(result, isA<RecordSaved>());
    expect(
      await store.balanceOf('w1'),
      equals(const Money(-1, CurrencyCode.usd)),
    );
  });

  test('AC-05.6 #55: an equal amount and any income are saved without confirmation', () async {
    final res1 = await record(
      type: IncomeExpenseType.expense,
      amountText: '100.00',
      wallet: walletOf(id: 'w1'),
      category: categoryOf(id: 'def-food', type: CategoryType.expense),
      date: LocalDate(2026, 12, 10),
    );

    expect(res1, isA<RecordSaved>());

    final res2 = await record(
      type: IncomeExpenseType.income,
      amountText: '5000.00',
      wallet: walletOf(id: 'w1'),
      category: categoryOf(id: 'def-salary', type: CategoryType.income),
      date: LocalDate(2026, 12, 10),
    );

    expect(res2, isA<RecordSaved>());
    expect(
      await store.balanceOf('w1'),
      equals(const Money(500000, CurrencyCode.usd)),
    );
  });

  test(
    'AC-05.5 I-09 #56: a date after today is rejected, today is accepted',
    () async {
      final rejected = await record(
        type: IncomeExpenseType.expense,
        amountText: '1.00',
        wallet: walletOf(id: 'w1'),
        category: categoryOf(id: 'def-food', type: CategoryType.expense),
        date: LocalDate(2026, 12, 11),
      );

      expect(
        rejected,
        equals(
          const RecordRejected({
            TransactionField.date: TransactionFieldError.inFuture,
          }),
        ),
      );

      final saved = await record(
        type: IncomeExpenseType.expense,
        amountText: '1.00',
        wallet: walletOf(id: 'w1'),
        category: categoryOf(id: 'def-food', type: CategoryType.expense),
        date: LocalDate(2026, 12, 10),
      );

      expect(saved, isA<RecordSaved>());
    },
  );
}
