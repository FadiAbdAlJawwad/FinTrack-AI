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
  group('DriftTransactionStore transfers (B-10)', () {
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
      final effectiveDate = date ?? LocalDate(2026, 11, 15);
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
              id: 'w-ils',
              name: 'Wallet ILS',
              kind: 'bank',
              currency: 'ILS',
              openingBalanceMinor: 0,
              status: 'active',
              createdOn: LocalDate(2026, 1, 1),
              hasTransactions: const Value(false),
              deleted: const Value(false),
            ),
          );

      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: 'sys-fees',
              name: 'fees',
              type: 'expense',
              isDefault: true,
              systemKey: const Value('fees'),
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
    });

    tearDown(() async {
      await db.close();
    });

    test('AC-06.1 P-6 #27: create stores a transfer without a fee through the writer', () async {
      final t1 = Transfer(
        id: 't1',
        fromWalletId: 'w1',
        toWalletId: 'w2',
        sent: const Money(2500, CurrencyCode.usd),
        received: const Money(2500, CurrencyCode.usd),
        date: LocalDate(2026, 11, 15),
        note: (Note.parse('rent') as ValidNote).value,
      );

      await uow.run(() => store.create(t1));

      final rowT1 = await (db.select(
        db.transactions,
      )..where((t) => t.id.equals('t1'))).getSingle();
      expect(rowT1.kind, equals('transfer'));
      expect(rowT1.fromWalletId, equals('w1'));
      expect(rowT1.toWalletId, equals('w2'));
      expect(rowT1.amountSentMinor, equals(2500));
      expect(rowT1.sentCurrency, equals('USD'));
      expect(rowT1.amountReceivedMinor, equals(2500));
      expect(rowT1.receivedCurrency, equals('USD'));
      expect(rowT1.note, equals('rent'));
      expect(rowT1.walletId, isNull);
      expect(rowT1.categoryId, isNull);
      expect(rowT1.amountMinor, isNull);
      expect(rowT1.currency, isNull);
      expect(rowT1.transferId, isNull);

      final outboxRows = await db.select(db.outbox).get();
      expect(outboxRows, hasLength(1));

      final w2Row = await (db.select(
        db.wallets,
      )..where((w) => w.id.equals('w2'))).getSingle();
      expect(w2Row.hasTransactions, isTrue);
    });

    test(
      'AC-06.4 P-7 I-06 #28: create stores the fee row with derived values',
      () async {
        final t1 = Transfer(
          id: 't1',
          fromWalletId: 'w1',
          toWalletId: 'w-ils',
          sent: const Money(1000, CurrencyCode.usd),
          received: const Money(3620, CurrencyCode.ils),
          fee: const Money(150, CurrencyCode.usd),
          date: LocalDate(2026, 11, 15),
        );

        await uow.run(() => store.create(t1));

        final t1Row = await (db.select(
          db.transactions,
        )..where((t) => t.id.equals('t1'))).getSingle();
        expect(t1Row.kind, equals('transfer'));

        final feeRow = await (db.select(
          db.transactions,
        )..where((t) => t.id.equals('t1-fee'))).getSingle();
        expect(feeRow.kind, equals('expense'));
        expect(feeRow.walletId, equals('w1'));
        expect(feeRow.categoryId, equals('sys-fees'));
        expect(feeRow.amountMinor, equals(150));
        expect(feeRow.currency, equals('USD'));
        expect(feeRow.date, equals(LocalDate(2026, 11, 15)));
        expect(feeRow.note, isNull);
        expect(feeRow.transferId, equals('t1'));

        final outboxRows = await db.select(db.outbox).get();
        expect(outboxRows, hasLength(1));
      },
    );

    test('AC-06.2 M3 #29: watchAll returns a created transfer with its fee and the fee row as an expense', () async {
      final t1 = Transfer(
        id: 't1',
        fromWalletId: 'w1',
        toWalletId: 'w-ils',
        sent: const Money(1000, CurrencyCode.usd),
        received: const Money(3620, CurrencyCode.ils),
        fee: const Money(150, CurrencyCode.usd),
        date: LocalDate(2026, 11, 15),
      );

      await uow.run(() => store.create(t1));

      final list = await store.watchAll().first;
      expect(list.map((t) => t.id).toList(), equals(['t1-fee', 't1']));
      expect(
        list[0],
        equals(
          Expense(
            id: 't1-fee',
            walletId: 'w1',
            categoryId: 'sys-fees',
            amount: const Money(150, CurrencyCode.usd),
            date: LocalDate(2026, 11, 15),
            note: null,
            transferId: 't1',
          ),
        ),
      );
      expect(list[1], equals(t1));
    });

    test('P-6 #30: watchAll orders transfers with other kinds and leaves out deleted transfers', () async {
      await seedTx(
        'e1',
        'expense',
        categoryId: 'def-food',
        date: LocalDate(2026, 12, 1),
      );
      await seedTx(
        'tr1',
        'transfer',
        walletId: null,
        categoryId: null,
        amountMinor: null,
        currency: null,
        fromWalletId: 'w1',
        toWalletId: 'w2',
        amountSentMinor: 300,
        sentCurrency: 'USD',
        amountReceivedMinor: 300,
        receivedCurrency: 'USD',
        date: LocalDate(2026, 12, 2),
      );
      await seedTx(
        'tr2',
        'transfer',
        walletId: null,
        categoryId: null,
        amountMinor: null,
        currency: null,
        fromWalletId: 'w1',
        toWalletId: 'w2',
        amountSentMinor: 300,
        sentCurrency: 'USD',
        amountReceivedMinor: 300,
        receivedCurrency: 'USD',
        date: LocalDate(2026, 12, 3),
        deleted: true,
      );

      final list = await store.watchAll().first;
      expect(list.map((t) => t.id).toList(), equals(['tr1', 'e1']));
      final tr1 = list[0] as Transfer;
      expect(tr1.fee, isNull);
    });

    test(
      'OI-26 #31: a transfer row that cannot be decoded is a stream error',
      () async {
        final invalidCases = <Future<void> Function()>[
          () => seedTx(
            'tr1',
            'transfer',
            walletId: null,
            categoryId: null,
            amountMinor: null,
            currency: null,
            fromWalletId: null,
            toWalletId: 'w2',
            amountSentMinor: 300,
            sentCurrency: 'USD',
            amountReceivedMinor: 300,
            receivedCurrency: 'USD',
          ),
          () => seedTx(
            'tr1',
            'transfer',
            walletId: null,
            categoryId: null,
            amountMinor: null,
            currency: null,
            fromWalletId: 'w1',
            toWalletId: null,
            amountSentMinor: 300,
            sentCurrency: 'USD',
            amountReceivedMinor: 300,
            receivedCurrency: 'USD',
          ),
          () => seedTx(
            'tr1',
            'transfer',
            walletId: null,
            categoryId: null,
            amountMinor: null,
            currency: null,
            fromWalletId: 'w1',
            toWalletId: 'w2',
            amountSentMinor: 0,
            sentCurrency: 'USD',
            amountReceivedMinor: 300,
            receivedCurrency: 'USD',
          ),
          () => seedTx(
            'tr1',
            'transfer',
            walletId: null,
            categoryId: null,
            amountMinor: null,
            currency: null,
            fromWalletId: 'w1',
            toWalletId: 'w2',
            amountSentMinor: 300,
            sentCurrency: 'USD',
            amountReceivedMinor: null,
            receivedCurrency: 'USD',
          ),
          () => seedTx(
            'tr1',
            'transfer',
            walletId: null,
            categoryId: null,
            amountMinor: null,
            currency: null,
            fromWalletId: 'w1',
            toWalletId: 'w2',
            amountSentMinor: 300,
            sentCurrency: 'XXX',
            amountReceivedMinor: 300,
            receivedCurrency: 'USD',
          ),
          () => seedTx(
            'tr1',
            'transfer',
            walletId: null,
            categoryId: null,
            amountMinor: null,
            currency: null,
            fromWalletId: 'w1',
            toWalletId: 'w1',
            amountSentMinor: 300,
            sentCurrency: 'USD',
            amountReceivedMinor: 300,
            receivedCurrency: 'USD',
          ),
          () => seedTx(
            'tr1',
            'transfer',
            walletId: null,
            categoryId: null,
            amountMinor: null,
            currency: null,
            fromWalletId: 'w1',
            toWalletId: 'w2',
            amountSentMinor: 300,
            sentCurrency: 'USD',
            amountReceivedMinor: 299,
            receivedCurrency: 'USD',
          ),
          () => seedTx(
            'tr1',
            'transfer',
            walletId: null,
            categoryId: null,
            amountMinor: null,
            currency: null,
            fromWalletId: 'w1',
            toWalletId: 'w2',
            amountSentMinor: 300,
            sentCurrency: 'USD',
            amountReceivedMinor: 300,
            receivedCurrency: 'USD',
            note: '',
          ),
          () async {
            await seedTx(
              'tr1',
              'transfer',
              walletId: null,
              categoryId: null,
              amountMinor: null,
              currency: null,
              fromWalletId: 'w1',
              toWalletId: 'w2',
              amountSentMinor: 300,
              sentCurrency: 'USD',
              amountReceivedMinor: 300,
              receivedCurrency: 'USD',
            );
            await seedTx(
              'tr1-fee',
              'expense',
              walletId: 'w1',
              categoryId: 'sys-fees',
              amountMinor: 10,
              currency: 'ILS',
              transferId: 'tr1',
            );
          },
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

    test(
      'P-5 #32: an expense with a transferId cannot be created directly',
      () async {
        final expenseWithTransferId = Expense(
          id: 'x1',
          walletId: 'w1',
          categoryId: 'sys-fees',
          amount: const Money(100, CurrencyCode.usd),
          date: LocalDate(2026, 11, 15),
          transferId: 't9',
        );

        await expectLater(
          () => uow.run(() => store.create(expenseWithTransferId)),
          throwsArgumentError,
        );

        final txRows = await db.select(db.transactions).get();
        expect(txRows, isEmpty);

        final outboxRows = await db.select(db.outbox).get();
        expect(outboxRows, isEmpty);
      },
    );
  });
}
