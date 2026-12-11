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
  int openingBalanceMinor = 1000,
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

TransactionDto _sampleExpense({
  required String id,
  String kind = 'expense',
  String walletId = 'w1',
  String? categoryId = 'def-food',
  int? amountMinor = 2550,
  String currency = 'USD',
  String? note,
  LocalDate? date,
  String? transferId,
  bool deleted = false,
}) {
  return TransactionDto(
    id: id,
    kind: kind,
    date: date ?? LocalDate(2026, 11, 15),
    note: note,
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
            id: 'w1',
            currency: 'USD',
            status: 'active',
            hasTransactions: false,
          ),
        );
    await db
        .into(db.wallets)
        .insert(
          _sampleWallet(
            id: 'w2',
            currency: 'USD',
            status: 'active',
            hasTransactions: true,
          ),
        );
    await db
        .into(db.wallets)
        .insert(
          _sampleWallet(
            id: 'w-del',
            currency: 'USD',
            status: 'active',
            deleted: true,
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  group('saveIncomeExpense', () {
    test('AC-05.1 OI-12 #35: first transaction of a wallet sets hasTransactions in the same outbox row', () async {
      final expense = _sampleExpense(id: 'tx-1');
      await uow.run(() => transactionsWriter.saveIncomeExpense(expense));

      final txs = await db.select(db.transactions).get();
      expect(txs, hasLength(1));

      final w1 = await (db.select(
        db.wallets,
      )..where((w) => w.id.equals('w1'))).getSingle();
      expect(w1.hasTransactions, isTrue);

      final outbox = await db.select(db.outbox).get();
      expect(outbox, hasLength(1));

      final writes = jsonDecode(outbox.single.writes);
      final keys = jsonDecode(outbox.single.keys);

      expect(
        writes,
        equals([
          {
            'collection': 'transactions',
            'docId': 'tx-1',
            'op': 'set',
            'data': {
              'kind': 'expense',
              'date': '2026-11-15',
              'walletId': 'w1',
              'categoryId': 'def-food',
              'amountMinor': 2550,
              'currency': 'USD',
              'deleted': false,
            },
          },
          {
            'collection': 'wallets',
            'docId': 'w1',
            'op': 'update',
            'data': {'hasTransactions': true},
          },
        ]),
      );

      expect(
        keys,
        equals(['categories/def-food', 'transactions/tx-1', 'wallets/w1']),
      );
    });

    test(
      'OI-12 #36: a wallet that already has transactions gets no wallet write',
      () async {
        final expense = _sampleExpense(id: 'tx-2', walletId: 'w2');
        await uow.run(() => transactionsWriter.saveIncomeExpense(expense));

        final outbox = await db.select(db.outbox).get();
        expect(outbox, hasLength(1));

        final writes = jsonDecode(outbox.single.writes) as List;
        expect(writes, hasLength(1));
        expect(
          writes.single,
          equals({
            'collection': 'transactions',
            'docId': 'tx-2',
            'op': 'set',
            'data': {
              'kind': 'expense',
              'date': '2026-11-15',
              'walletId': 'w2',
              'categoryId': 'def-food',
              'amountMinor': 2550,
              'currency': 'USD',
              'deleted': false,
            },
          }),
        );

        final keys = jsonDecode(outbox.single.keys);
        expect(
          keys,
          equals(['categories/def-food', 'transactions/tx-2', 'wallets/w2']),
        );
      },
    );

    test(
      'AC-05.11 #37: the note key is absent when there is no note',
      () async {
        final tx3 = _sampleExpense(id: 'tx-3', walletId: 'w2', note: null);
        await uow.run(() => transactionsWriter.saveIncomeExpense(tx3));

        var outbox = await db.select(db.outbox).get();
        var writes = jsonDecode(outbox.last.writes) as List;
        var data = writes.single['data'] as Map<String, dynamic>;
        expect(data.containsKey('note'), isFalse);

        final tx4 = _sampleExpense(id: 'tx-4', walletId: 'w2', note: 'lunch');
        await uow.run(() => transactionsWriter.saveIncomeExpense(tx4));

        outbox = await db.select(db.outbox).get();
        writes = jsonDecode(outbox.last.writes) as List;
        data = writes.single['data'] as Map<String, dynamic>;
        expect(data['note'], equals('lunch'));
      },
    );

    test('NFR-04 ADR-0010/4 #38: same id again: unchanged writes nothing, changed writes only the changed fields', () async {
      final tx5 = _sampleExpense(id: 'tx-5', walletId: 'w2');
      await uow.run(() => transactionsWriter.saveIncomeExpense(tx5));

      expect(await db.select(db.transactions).get(), hasLength(1));
      expect(await db.select(db.outbox).get(), hasLength(1));

      await uow.run(() => transactionsWriter.saveIncomeExpense(tx5));
      expect(await db.select(db.transactions).get(), hasLength(1));
      expect(await db.select(db.outbox).get(), hasLength(1));

      final tx5Updated = _sampleExpense(
        id: 'tx-5',
        walletId: 'w2',
        amountMinor: 3000,
      );
      await uow.run(() => transactionsWriter.saveIncomeExpense(tx5Updated));

      final outbox = await db.select(db.outbox).get();
      expect(outbox, hasLength(2));

      final writes = jsonDecode(outbox.last.writes);
      expect(
        writes,
        equals([
          {
            'collection': 'transactions',
            'docId': 'tx-5',
            'op': 'update',
            'data': {'amountMinor': 3000},
          },
        ]),
      );
    });

    test('ADR-0010/5 #39: guards reject a bad row and write nothing', () async {
      final validTx = _sampleExpense(id: 'tx-err', walletId: 'w1');

      expect(
        () => transactionsWriter.saveIncomeExpense(validTx),
        throwsStateError,
      );

      final badKind = _sampleExpense(id: 'tx-bad1', kind: 'transfer');
      await expectLater(
        () => uow.run(() => transactionsWriter.saveIncomeExpense(badKind)),
        throwsArgumentError,
      );

      final badTransferId = _sampleExpense(id: 'tx-bad2', transferId: 't1');
      await expectLater(
        () =>
            uow.run(() => transactionsWriter.saveIncomeExpense(badTransferId)),
        throwsArgumentError,
      );

      final badCategory = _sampleExpense(id: 'tx-bad3', categoryId: null);
      await expectLater(
        () => uow.run(() => transactionsWriter.saveIncomeExpense(badCategory)),
        throwsArgumentError,
      );

      final badAmount = _sampleExpense(id: 'tx-bad4', amountMinor: null);
      await expectLater(
        () => uow.run(() => transactionsWriter.saveIncomeExpense(badAmount)),
        throwsArgumentError,
      );

      expect(await db.select(db.transactions).get(), isEmpty);
      expect(await db.select(db.outbox).get(), isEmpty);
      final w1 = await (db.select(
        db.wallets,
      )..where((w) => w.id.equals('w1'))).getSingle();
      expect(w1.hasTransactions, isFalse);
    });

    test('AC-05.7 #40: unknown or deleted wallet, or another currency, is rejected', () async {
      final unknownWallet = _sampleExpense(id: 'tx-unk', walletId: 'w-none');
      await expectLater(
        () =>
            uow.run(() => transactionsWriter.saveIncomeExpense(unknownWallet)),
        throwsStateError,
      );

      final deletedWallet = _sampleExpense(id: 'tx-del', walletId: 'w-del');
      await expectLater(
        () =>
            uow.run(() => transactionsWriter.saveIncomeExpense(deletedWallet)),
        throwsStateError,
      );

      final badCurrency = _sampleExpense(
        id: 'tx-cur',
        walletId: 'w1',
        currency: 'ILS',
      );
      await expectLater(
        () => uow.run(() => transactionsWriter.saveIncomeExpense(badCurrency)),
        throwsArgumentError,
      );

      expect(await db.select(db.transactions).get(), isEmpty);
      expect(await db.select(db.outbox).get(), isEmpty);
    });
  });
}
