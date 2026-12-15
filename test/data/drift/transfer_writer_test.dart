import 'dart:convert';

import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/data/drift/transactions_writer.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:flutter_test/flutter_test.dart';

WalletDto _sampleWallet({
  required String id,
  String name = 'Test Wallet',
  String kind = 'bank',
  String currency = 'USD',
  int openingBalanceMinor = 0,
  String status = 'active',
  LocalDate? createdOn,
  bool hasTransactions = false,
  bool deleted = false,
}) {
  return WalletDto(
    id: id,
    name: name,
    kind: kind,
    currency: currency,
    openingBalanceMinor: openingBalanceMinor,
    status: status,
    createdOn: createdOn ?? LocalDate(2026, 1, 1),
    hasTransactions: hasTransactions,
    deleted: deleted,
  );
}

TransactionDto _sampleTransfer({
  required String id,
  LocalDate? date,
  String? note,
  String fromWalletId = 'w-usd',
  String toWalletId = 'w-usd2',
  int amountSentMinor = 1000,
  String sentCurrency = 'USD',
  int amountReceivedMinor = 1000,
  String receivedCurrency = 'USD',
  String kind = 'transfer',
  bool deleted = false,
}) {
  return TransactionDto(
    id: id,
    kind: kind,
    date: date ?? LocalDate(2026, 11, 15),
    note: note,
    fromWalletId: fromWalletId,
    toWalletId: toWalletId,
    amountSentMinor: amountSentMinor,
    sentCurrency: sentCurrency,
    amountReceivedMinor: amountReceivedMinor,
    receivedCurrency: receivedCurrency,
    deleted: deleted,
  );
}

TransactionDto _sampleFee({
  required String id,
  required String transferId,
  LocalDate? date,
  String walletId = 'w-usd',
  String categoryId = 'sys-fees',
  int amountMinor = 50,
  String currency = 'USD',
  String kind = 'expense',
  bool deleted = false,
}) {
  return TransactionDto(
    id: id,
    kind: kind,
    date: date ?? LocalDate(2026, 11, 15),
    walletId: walletId,
    categoryId: categoryId,
    amountMinor: amountMinor,
    currency: currency,
    transferId: transferId,
    deleted: deleted,
  );
}

void main() {
  late AppDatabase db;
  late DriftUnitOfWork uow;
  late TransactionsWriter transactionsWriter;

  setUp(() async {
    db = openInMemory();
    uow = DriftUnitOfWork(db);
    transactionsWriter = TransactionsWriter(db, DateTime.now);

    await db
        .into(db.wallets)
        .insert(
          _sampleWallet(
            id: 'w-usd',
            currency: 'USD',
            status: 'active',
            hasTransactions: false,
            openingBalanceMinor: 0,
          ),
        );
    await db
        .into(db.wallets)
        .insert(
          _sampleWallet(
            id: 'w-usd2',
            currency: 'USD',
            status: 'active',
            hasTransactions: false,
            openingBalanceMinor: 0,
          ),
        );
    await db
        .into(db.wallets)
        .insert(
          _sampleWallet(
            id: 'w-ils',
            currency: 'ILS',
            status: 'active',
            hasTransactions: true,
            openingBalanceMinor: 0,
          ),
        );
    await db
        .into(db.wallets)
        .insert(
          _sampleWallet(
            id: 'w-del',
            currency: 'USD',
            status: 'active',
            hasTransactions: false,
            deleted: true,
            openingBalanceMinor: 0,
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> assertNothingWritten() async {
    expect(await db.select(db.transactions).get(), isEmpty);
    expect(await db.select(db.outbox).get(), isEmpty);
    final wUsd = await (db.select(
      db.wallets,
    )..where((w) => w.id.equals('w-usd'))).getSingle();
    final wUsd2 = await (db.select(
      db.wallets,
    )..where((w) => w.id.equals('w-usd2'))).getSingle();
    expect(wUsd.hasTransactions, isFalse);
    expect(wUsd2.hasTransactions, isFalse);
  }

  group('saveTransfer (B-10)', () {
    test('AC-06.1 OI-12 #20: a same-currency transfer writes one row and both wallet flags in one outbox row', () async {
      final t1 = _sampleTransfer(id: 't1');
      await uow.run(() => transactionsWriter.saveTransfer(t1, null));

      final txs = await db.select(db.transactions).get();
      expect(txs, hasLength(1));

      final outbox = await db.select(db.outbox).get();
      expect(outbox, hasLength(1));

      final writes = jsonDecode(outbox.single.writes) as List;
      expect(
        writes,
        equals([
          {
            'collection': 'transactions',
            'docId': 't1',
            'op': 'set',
            'data': {
              'kind': 'transfer',
              'date': '2026-11-15',
              'fromWalletId': 'w-usd',
              'toWalletId': 'w-usd2',
              'amountSentMinor': 1000,
              'sentCurrency': 'USD',
              'amountReceivedMinor': 1000,
              'receivedCurrency': 'USD',
              'deleted': false,
            },
          },
          {
            'collection': 'wallets',
            'docId': 'w-usd',
            'op': 'update',
            'data': {'hasTransactions': true},
          },
          {
            'collection': 'wallets',
            'docId': 'w-usd2',
            'op': 'update',
            'data': {'hasTransactions': true},
          },
        ]),
      );

      final wUsd = await (db.select(
        db.wallets,
      )..where((w) => w.id.equals('w-usd'))).getSingle();
      final wUsd2 = await (db.select(
        db.wallets,
      )..where((w) => w.id.equals('w-usd2'))).getSingle();
      expect(wUsd.hasTransactions, isTrue);
      expect(wUsd2.hasTransactions, isTrue);

      final keys = jsonDecode(outbox.single.keys);
      expect(
        keys,
        equals(['transactions/t1', 'wallets/w-usd', 'wallets/w-usd2']),
      );
    });

    test('AC-06.4 I-06 P-7 #21: a fee is written with its transfer; only a wallet without transactions gets a flag write', () async {
      final t1 = _sampleTransfer(
        id: 't1',
        fromWalletId: 'w-usd',
        toWalletId: 'w-ils',
        amountSentMinor: 1000,
        sentCurrency: 'USD',
        amountReceivedMinor: 3620,
        receivedCurrency: 'ILS',
      );
      final fee = _sampleFee(id: 't1-fee', transferId: 't1');

      await uow.run(() => transactionsWriter.saveTransfer(t1, fee));

      final txs = await db.select(db.transactions).get();
      expect(txs, hasLength(2));

      final outbox = await db.select(db.outbox).get();
      expect(outbox, hasLength(1));

      final writes = jsonDecode(outbox.single.writes) as List;
      final docIds = writes.map((w) => w['docId']).toList();
      expect(docIds, equals(['t1', 't1-fee', 'w-usd']));

      final feeWriteData = writes[1]['data'] as Map<String, dynamic>;
      expect(feeWriteData['transferId'], equals('t1'));
      expect(feeWriteData['categoryId'], equals('sys-fees'));
      expect(feeWriteData['walletId'], equals('w-usd'));

      final keys = jsonDecode(outbox.single.keys);
      expect(
        keys,
        equals([
          'categories/sys-fees',
          'transactions/t1',
          'transactions/t1-fee',
          'wallets/w-ils',
          'wallets/w-usd',
        ]),
      );
    });

    test('I-06 I-07 P-7 #22: a fee that breaks its derived values is rejected and nothing is written', () async {
      final baseTransfer = _sampleTransfer(id: 't1');

      final feeBadId = _sampleFee(id: 'f1', transferId: 't1');
      await expectLater(
        () => uow.run(
          () => transactionsWriter.saveTransfer(baseTransfer, feeBadId),
        ),
        throwsArgumentError,
      );
      await assertNothingWritten();

      final feeBadCat = _sampleFee(
        id: 't1-fee',
        transferId: 't1',
        categoryId: 'cat-food',
      );
      await expectLater(
        () => uow.run(
          () => transactionsWriter.saveTransfer(baseTransfer, feeBadCat),
        ),
        throwsArgumentError,
      );
      await assertNothingWritten();

      final feeBadWallet = _sampleFee(
        id: 't1-fee',
        transferId: 't1',
        walletId: 'w-usd2',
      );
      await expectLater(
        () => uow.run(
          () => transactionsWriter.saveTransfer(baseTransfer, feeBadWallet),
        ),
        throwsArgumentError,
      );
      await assertNothingWritten();

      final feeBadDate = _sampleFee(
        id: 't1-fee',
        transferId: 't1',
        date: LocalDate(2026, 11, 16),
      );
      await expectLater(
        () => uow.run(
          () => transactionsWriter.saveTransfer(baseTransfer, feeBadDate),
        ),
        throwsArgumentError,
      );
      await assertNothingWritten();

      final feeBadCur = _sampleFee(
        id: 't1-fee',
        transferId: 't1',
        currency: 'ILS',
      );
      await expectLater(
        () => uow.run(
          () => transactionsWriter.saveTransfer(baseTransfer, feeBadCur),
        ),
        throwsArgumentError,
      );
      await assertNothingWritten();
    });

    test('I-04 I-05 #23: transfer amounts and currencies are checked against the wallets', () async {
      final tSameWallet = _sampleTransfer(
        id: 't1',
        fromWalletId: 'w-usd',
        toWalletId: 'w-usd',
      );
      await expectLater(
        () => uow.run(() => transactionsWriter.saveTransfer(tSameWallet, null)),
        throwsArgumentError,
      );
      await assertNothingWritten();

      final tUnequalAmount = _sampleTransfer(
        id: 't1',
        fromWalletId: 'w-usd',
        toWalletId: 'w-usd2',
        amountSentMinor: 1000,
        sentCurrency: 'USD',
        amountReceivedMinor: 999,
        receivedCurrency: 'USD',
      );
      await expectLater(
        () => uow.run(
          () => transactionsWriter.saveTransfer(tUnequalAmount, null),
        ),
        throwsArgumentError,
      );
      await assertNothingWritten();

      final tBadSentCur = _sampleTransfer(
        id: 't1',
        fromWalletId: 'w-usd',
        toWalletId: 'w-usd2',
        amountSentMinor: 1000,
        sentCurrency: 'ILS',
        amountReceivedMinor: 1000,
        receivedCurrency: 'ILS',
      );
      await expectLater(
        () => uow.run(() => transactionsWriter.saveTransfer(tBadSentCur, null)),
        throwsArgumentError,
      );
      await assertNothingWritten();

      final tBadRecvCur = _sampleTransfer(
        id: 't1',
        fromWalletId: 'w-usd',
        toWalletId: 'w-ils',
        amountSentMinor: 1000,
        sentCurrency: 'USD',
        amountReceivedMinor: 3620,
        receivedCurrency: 'USD',
      );
      await expectLater(
        () => uow.run(() => transactionsWriter.saveTransfer(tBadRecvCur, null)),
        throwsArgumentError,
      );
      await assertNothingWritten();
    });

    test('OI-12 #24: a missing or deleted wallet is rejected and nothing is written', () async {
      final tMissingWallet = _sampleTransfer(
        id: 't1',
        fromWalletId: 'w-usd',
        toWalletId: 'w-missing',
      );
      await expectLater(
        () => uow.run(
          () => transactionsWriter.saveTransfer(tMissingWallet, null),
        ),
        throwsStateError,
      );
      await assertNothingWritten();

      final tDeletedWallet = _sampleTransfer(
        id: 't1',
        fromWalletId: 'w-del',
        toWalletId: 'w-usd2',
      );
      await expectLater(
        () => uow.run(
          () => transactionsWriter.saveTransfer(tDeletedWallet, null),
        ),
        throwsStateError,
      );
      await assertNothingWritten();
    });

    test(
      'S5 I-07 #25: an id held by another kind of row is rejected',
      () async {
        final incomeRow = TransactionDto(
          id: 't1',
          kind: 'income',
          date: LocalDate(2026, 11, 15),
          walletId: 'w-usd',
          categoryId: 'sys-other-income',
          amountMinor: 100,
          currency: 'USD',
          deleted: false,
        );
        await db.into(db.transactions).insert(incomeRow);

        final transferA = _sampleTransfer(id: 't1');
        await expectLater(
          () => uow.run(() => transactionsWriter.saveTransfer(transferA, null)),
          throwsStateError,
        );

        var txs = await db.select(db.transactions).get();
        expect(txs, equals([incomeRow]));
        expect(await db.select(db.outbox).get(), isEmpty);
        var wUsd = await (db.select(
          db.wallets,
        )..where((w) => w.id.equals('w-usd'))).getSingle();
        var wUsd2 = await (db.select(
          db.wallets,
        )..where((w) => w.id.equals('w-usd2'))).getSingle();
        expect(wUsd.hasTransactions, isFalse);
        expect(wUsd2.hasTransactions, isFalse);

        await db.delete(db.transactions).go();

        final expenseRow = TransactionDto(
          id: 't2-fee',
          kind: 'expense',
          date: LocalDate(2026, 11, 15),
          walletId: 'w-usd',
          categoryId: 'sys-other',
          amountMinor: 100,
          currency: 'USD',
          deleted: false,
        );
        await db.into(db.transactions).insert(expenseRow);

        final transferB = _sampleTransfer(id: 't2');
        final feeB = _sampleFee(id: 't2-fee', transferId: 't2');
        await expectLater(
          () => uow.run(() => transactionsWriter.saveTransfer(transferB, feeB)),
          throwsStateError,
        );

        txs = await db.select(db.transactions).get();
        expect(txs, equals([expenseRow]));
        expect(await db.select(db.outbox).get(), isEmpty);
        wUsd = await (db.select(
          db.wallets,
        )..where((w) => w.id.equals('w-usd'))).getSingle();
        wUsd2 = await (db.select(
          db.wallets,
        )..where((w) => w.id.equals('w-usd2'))).getSingle();
        expect(wUsd.hasTransactions, isFalse);
        expect(wUsd2.hasTransactions, isFalse);
      },
    );

    test('AC-06.5 P-10 #26: a failing fee write leaves no transfer, no fee, no outbox row and no flag change', () async {
      await db.customStatement(
        "CREATE TEMP TRIGGER fail_fee BEFORE INSERT ON transactions WHEN NEW.transfer_id IS NOT NULL BEGIN SELECT RAISE(ABORT, 'simulated fee failure'); END;",
      );

      final t1 = _sampleTransfer(id: 't1');
      final fee1 = _sampleFee(id: 't1-fee', transferId: 't1');

      await expectLater(
        () => uow.run(() => transactionsWriter.saveTransfer(t1, fee1)),
        throwsA(anything),
      );

      await assertNothingWritten();
    });
  });
}
