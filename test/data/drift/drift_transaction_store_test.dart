import 'package:drift/drift.dart' hide isNull;
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/corrupt_stored_value_exception.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/data/drift/drift_transaction_store.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/data/drift/transactions_writer.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/note.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftUnitOfWork uow;
  late TransactionsWriter writer;
  late DriftTransactionStore store;

  Future<void> seedTx(
    String id,
    String kind, {
    String? walletId = 'w1',
    String? categoryId,
    int? amountMinor = 1000,
    String? currency = 'USD',
    LocalDate? date,
    String? note,
    String? transferId,
    String? fromWalletId,
    String? toWalletId,
    int? amountSentMinor,
    String? sentCurrency,
    int? amountReceivedMinor,
    String? receivedCurrency,
    bool deleted = false,
  }) async {
    final effectiveDate = date ?? LocalDate(2026, 12, 1);
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: id,
            kind: kind,
            date: effectiveDate,
            walletId: Value<String?>(walletId),
            categoryId: Value<String?>(categoryId),
            amountMinor: Value<int?>(amountMinor),
            currency: Value<String?>(currency),
            note: Value<String?>(note),
            transferId: Value<String?>(transferId),
            fromWalletId: Value<String?>(fromWalletId),
            toWalletId: Value<String?>(toWalletId),
            amountSentMinor: Value<int?>(amountSentMinor),
            sentCurrency: Value<String?>(sentCurrency),
            amountReceivedMinor: Value<int?>(amountReceivedMinor),
            receivedCurrency: Value<String?>(receivedCurrency),
            deleted: Value<bool>(deleted),
          ),
        );
  }

  setUp(() async {
    db = openInMemory();
    uow = DriftUnitOfWork(db);
    writer = TransactionsWriter(db, DateTime.now);
    store = DriftTransactionStore(db, writer);

    await db
        .into(db.wallets)
        .insert(
          WalletsCompanion.insert(
            id: 'w1',
            name: 'Wallet 1',
            kind: 'bank',
            currency: 'USD',
            openingBalanceMinor: 10000,
            status: 'active',
            createdOn: LocalDate(2026, 1, 1),
            hasTransactions: const Value(true),
            deleted: const Value(false),
          ),
        );
    await db
        .into(db.wallets)
        .insert(
          WalletsCompanion.insert(
            id: 'w2',
            name: 'Wallet 2',
            kind: 'bank',
            currency: 'USD',
            openingBalanceMinor: 0,
            status: 'active',
            createdOn: LocalDate(2026, 1, 1),
            hasTransactions: const Value(false),
            deleted: const Value(false),
          ),
        );
    await db
        .into(db.wallets)
        .insert(
          WalletsCompanion.insert(
            id: 'w-del',
            name: 'Deleted Wallet',
            kind: 'bank',
            currency: 'USD',
            openingBalanceMinor: 0,
            status: 'active',
            createdOn: LocalDate(2026, 1, 1),
            hasTransactions: const Value(false),
            deleted: const Value(true),
          ),
        );

    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'def-food',
            name: 'Food',
            type: 'expense',
            isDefault: true,
          ),
        );
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'def-salary',
            name: 'Salary',
            type: 'income',
            isDefault: true,
          ),
        );
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'c-gone',
            name: 'Gone',
            type: 'expense',
            isDefault: false,
            deleted: const Value(true),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  test('AC-05.7 #41: watchAll lists income, expense and transfer rows, newest first, without deleted rows', () async {
    await seedTx(
      'e1',
      'expense',
      categoryId: 'def-food',
      date: LocalDate(2026, 12, 1),
    );
    await seedTx(
      'i1',
      'income',
      categoryId: 'def-salary',
      date: LocalDate(2026, 12, 3),
    );
    await seedTx(
      'e2',
      'expense',
      categoryId: 'def-food',
      date: LocalDate(2026, 12, 3),
    );
    await seedTx('e3', 'expense', categoryId: 'def-food', deleted: true);
    await seedTx(
      'tr1',
      'transfer',
      walletId: null,
      categoryId: null,
      fromWalletId: 'w1',
      toWalletId: 'w2',
      amountSentMinor: 300,
      sentCurrency: 'USD',
      amountReceivedMinor: 300,
      receivedCurrency: 'USD',
    );
    await seedTx(
      'f1',
      'expense',
      categoryId: 'def-food',
      transferId: 'tr1',
      date: LocalDate(2026, 12, 2),
    );

    final list = await store.watchAll().first;
    expect(
      list.map((t) => t.id).toList(),
      equals(['i1', 'e2', 'f1', 'tr1', 'e1']),
    );
    expect(list[0], isA<Income>());
    expect(list[3], isA<Transfer>());
    expect(list[4], isA<Expense>());
  });

  test(
    'ADR-0013 #42: a deleted or missing category reads as Other by kind',
    () async {
      await seedTx('e4', 'expense', categoryId: 'c-gone');
      await seedTx('e5', 'expense', categoryId: 'c-none');
      await seedTx('i2', 'income', categoryId: 'c-none');

      final list = await store.watchAll().first;
      final e4 = list.firstWhere((t) => t.id == 'e4') as Expense;
      final e5 = list.firstWhere((t) => t.id == 'e5') as Expense;
      final i2 = list.firstWhere((t) => t.id == 'i2') as Income;

      expect(e4.categoryId, equals('sys-other-expense'));
      expect(e5.categoryId, equals('sys-other-expense'));
      expect(i2.categoryId, equals('sys-other-income'));
    },
  );

  test('P-5 OI-27 #43: a row decodes to the domain value', () async {
    await seedTx(
      'e6',
      'expense',
      categoryId: 'def-food',
      amountMinor: 2550,
      note: 'lunch',
      date: LocalDate(2026, 11, 15),
    );
    await seedTx(
      'e7',
      'expense',
      categoryId: 'def-food',
      amountMinor: maxMinorUnits,
      note: null,
    );

    final list = await store.watchAll().first;
    final e6 = list.firstWhere((t) => t.id == 'e6');
    final e7 = list.firstWhere((t) => t.id == 'e7') as Expense;

    expect(
      e6,
      equals(
        Expense(
          id: 'e6',
          walletId: 'w1',
          categoryId: 'def-food',
          amount: const Money(2550, CurrencyCode.usd),
          date: LocalDate(2026, 11, 15),
          note: (Note.parse('lunch') as ValidNote).value,
        ),
      ),
    );
    expect(e7.note, isNull);
    expect(e7.amount.minor, equals(maxMinorUnits));
  });

  test(
    'OI-26 OI-27 #44: a row that cannot be decoded is a stream error',
    () async {
      final invalidCases = <Future<void> Function()>[
        () => seedTx('inv1', 'expense', categoryId: 'def-food', amountMinor: 0),
        () => seedTx(
          'inv2',
          'expense',
          categoryId: 'def-food',
          amountMinor: maxMinorUnits + 1,
        ),
        () => seedTx(
          'inv3',
          'expense',
          categoryId: 'def-food',
          amountMinor: null,
        ),
        () =>
            seedTx('inv4', 'expense', categoryId: 'def-food', currency: 'XXX'),
        () => seedTx('inv5', 'expense', categoryId: 'def-food', walletId: null),
        () => seedTx('inv6', 'expense', categoryId: 'def-food', note: ''),
        () =>
            seedTx('inv7', 'expense', categoryId: 'def-food', note: ' padded'),
        () => seedTx('inv8', 'refund', categoryId: 'def-food'),
      ];

      for (final seedFn in invalidCases) {
        await db.delete(db.transactions).go();
        await seedFn();
        await expectLater(
          store.watchAll(),
          emitsError(isA<CorruptStoredValueException>()),
        );
      }
    },
  );

  test('R-01 P-9 #45: balanceOf adds income and subtracts expense, without deleted rows', () async {
    await db
        .into(db.wallets)
        .insert(
          WalletsCompanion.insert(
            id: 'w3',
            name: 'Wallet 3',
            kind: 'bank',
            currency: 'USD',
            openingBalanceMinor: 4200,
            status: 'active',
            createdOn: LocalDate(2026, 1, 1),
          ),
        );

    await seedTx(
      'i1',
      'income',
      walletId: 'w1',
      categoryId: 'def-salary',
      amountMinor: 5000,
    );
    await seedTx(
      'e1',
      'expense',
      walletId: 'w1',
      categoryId: 'def-food',
      amountMinor: 2000,
    );
    await seedTx(
      'e2',
      'expense',
      walletId: 'w1',
      categoryId: 'def-food',
      amountMinor: 700,
      deleted: true,
    );
    await seedTx(
      'e3',
      'expense',
      walletId: 'w2',
      categoryId: 'def-food',
      amountMinor: 100,
    );

    expect(
      await store.balanceOf('w1'),
      equals(const Money(13000, CurrencyCode.usd)),
    );
    expect(
      await store.balanceOf('w2'),
      equals(const Money(-100, CurrencyCode.usd)),
    );
    expect(
      await store.balanceOf('w3'),
      equals(const Money(4200, CurrencyCode.usd)),
    );
  });

  test(
    'R-01 P-3 #46: balanceOf counts raw transfer rows and their fee',
    () async {
      await seedTx(
        'tr1',
        'transfer',
        walletId: null,
        categoryId: null,
        fromWalletId: 'w1',
        toWalletId: 'w2',
        amountSentMinor: 3000,
        sentCurrency: 'USD',
        amountReceivedMinor: 3000,
        receivedCurrency: 'USD',
      );
      await seedTx(
        'f1',
        'expense',
        walletId: 'w1',
        categoryId: 'def-food',
        amountMinor: 50,
        transferId: 'tr1',
      );
      await seedTx(
        'tr2',
        'transfer',
        walletId: null,
        categoryId: null,
        fromWalletId: 'w1',
        toWalletId: 'w2',
        amountSentMinor: 999,
        sentCurrency: 'USD',
        amountReceivedMinor: 999,
        receivedCurrency: 'USD',
        deleted: true,
      );

      expect(
        await store.balanceOf('w1'),
        equals(const Money(6950, CurrencyCode.usd)),
      );
      expect(
        await store.balanceOf('w2'),
        equals(const Money(3000, CurrencyCode.usd)),
      );
    },
  );

  test('R-01 #47: balanceOf rejects an unknown or deleted wallet', () async {
    await expectLater(store.balanceOf('w-none'), throwsStateError);
    await expectLater(store.balanceOf('w-del'), throwsStateError);
  });

  test('P-10 #48: create stores through the writer', () async {
    final noteLunch = (Note.parse('lunch') as ValidNote).value;
    final expenseN1 = Expense(
      id: 'n1',
      walletId: 'w2',
      categoryId: 'def-food',
      amount: const Money(2550, CurrencyCode.usd),
      date: LocalDate(2026, 11, 15),
      note: noteLunch,
    );
    final incomeN2 = Income(
      id: 'n2',
      walletId: 'w2',
      categoryId: 'def-salary',
      amount: const Money(9000, CurrencyCode.usd),
      date: LocalDate(2026, 11, 16),
    );

    await uow.run(() async {
      await store.create(expenseN1);
      await store.create(incomeN2);
    });

    final rowN1 = await (db.select(
      db.transactions,
    )..where((t) => t.id.equals('n1'))).getSingle();
    expect(rowN1.kind, equals('expense'));
    expect(rowN1.amountMinor, equals(2550));
    expect(rowN1.currency, equals('USD'));
    expect(rowN1.note, equals('lunch'));
    expect(rowN1.transferId, isNull);
    expect(rowN1.deleted, isFalse);

    final rowN2 = await (db.select(
      db.transactions,
    )..where((t) => t.id.equals('n2'))).getSingle();
    expect(rowN2.kind, equals('income'));
    expect(rowN2.note, isNull);

    final outboxRows = await db.select(db.outbox).get();
    expect(outboxRows, hasLength(2));

    final w2Row = await (db.select(
      db.wallets,
    )..where((w) => w.id.equals('w2'))).getSingle();
    expect(w2Row.hasTransactions, isTrue);

    await expectLater(() => store.create(expenseN1), throwsStateError);
  });
}
