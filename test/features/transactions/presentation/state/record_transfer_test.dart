import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/domain/transactions/transaction_store.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/record_transaction.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/record_transfer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../support/drift_test_harness.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late RecordTransfer record;
  late TransactionStore store;

  final w1 = walletOf(id: 'w1');
  final w2 = walletOf(id: 'w2', openingBalanceMinor: 0);
  final wIls = walletOf(
    id: 'w-ils',
    currency: CurrencyCode.ils,
    openingBalanceMinor: 0,
  );
  final testDate = LocalDate(2026, 12, 10);

  setUp(() async {
    db = openTestDb();
    await seedWallet(db, id: 'w1', currency: 'USD', openingBalanceMinor: 10000);
    await seedWallet(db, id: 'w2', currency: 'USD', openingBalanceMinor: 0);
    await seedWallet(db, id: 'w-ils', currency: 'ILS', openingBalanceMinor: 0);
    await seedCategory(db, id: 'sys-fees', type: 'expense');
    container = containerFor(db);
    record = await container.read(recordTransferProvider.future);
    store = await container.read(transactionStoreProvider.future);
  });

  test(
    'AC-06.1 #33: a same-currency transfer is saved and moves the amount',
    () async {
      final result = await record(
        from: w1,
        to: w2,
        amountText: '25',
        date: testDate,
      );

      expect(result, equals(const RecordSaved('t-1')));

      expect(
        await store.balanceOf('w1'),
        equals(const Money(7500, CurrencyCode.usd)),
      );
      expect(
        await store.balanceOf('w2'),
        equals(const Money(2500, CurrencyCode.usd)),
      );

      final outbox = await db.select(db.outbox).get();
      expect(outbox, hasLength(1));

      final w2Row = await (db.select(
        db.wallets,
      )..where((w) => w.id.equals('w2'))).getSingle();
      expect(w2Row.hasTransactions, isTrue);
    },
  );

  test('AC-06.2 #34: a cross-currency transfer stores both amounts', () async {
    final result = await record(
      from: w1,
      to: wIls,
      amountText: '100',
      receivedText: '362',
      date: testDate,
    );

    expect(result, equals(const RecordSaved('t-1')));

    expect(
      await store.balanceOf('w1'),
      equals(const Money(0, CurrencyCode.usd)),
    );
    expect(
      await store.balanceOf('w-ils'),
      equals(const Money(36200, CurrencyCode.ils)),
    );
  });

  test(
    'AC-06.4 #35: a fee is saved with its transfer and reduces only the source',
    () async {
      final result = await record(
        from: w1,
        to: w2,
        amountText: '25',
        feeText: '2',
        date: testDate,
      );

      expect(result, equals(const RecordSaved('t-1')));

      final txs = await db.select(db.transactions).get();
      expect(txs.map((t) => t.id), containsAll(['t-1', 't-1-fee']));

      final outbox = await db.select(db.outbox).get();
      expect(outbox, hasLength(1));

      expect(
        await store.balanceOf('w1'),
        equals(const Money(7300, CurrencyCode.usd)),
      );
      expect(
        await store.balanceOf('w2'),
        equals(const Money(2500, CurrencyCode.usd)),
      );
    },
  );

  test('AC-06.8 R-11 #36: sent plus fee above the balance asks for confirmation; a confirmed save goes negative', () async {
    final result = await record(
      from: w1,
      to: w2,
      amountText: '90',
      feeText: '20',
      date: testDate,
    );

    expect(result, equals(const RecordNeedsConfirmation()));

    final txs = await db.select(db.transactions).get();
    expect(txs, isEmpty);

    final outbox = await db.select(db.outbox).get();
    expect(outbox, isEmpty);

    final confirmedResult = await record(
      from: w1,
      to: w2,
      amountText: '90',
      feeText: '20',
      date: testDate,
      overdraftConfirmed: true,
    );

    expect(confirmedResult, equals(const RecordSaved('t-2')));

    expect(
      await store.balanceOf('w1'),
      equals(const Money(-1000, CurrencyCode.usd)),
    );
  });

  test(
    'AC-06.6 BR-06 #37: invalid input is rejected and nothing is written',
    () async {
      final res1 = await record(
        from: w1,
        to: w1,
        amountText: '25',
        date: testDate,
      );

      expect(
        res1,
        equals(
          const RecordRejected({
            TransactionField.toWallet: TransactionFieldError.sameAsSource,
          }),
        ),
      );

      final res2 = await record();

      expect(
        res2,
        equals(
          const RecordRejected({
            TransactionField.wallet: TransactionFieldError.empty,
            TransactionField.toWallet: TransactionFieldError.empty,
            TransactionField.amount: TransactionFieldError.empty,
            TransactionField.date: TransactionFieldError.empty,
          }),
        ),
      );

      final txs = await db.select(db.transactions).get();
      expect(txs, isEmpty);

      final outbox = await db.select(db.outbox).get();
      expect(outbox, isEmpty);
    },
  );
}
