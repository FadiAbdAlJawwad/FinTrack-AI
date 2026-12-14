import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/core/providers/firebase_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/drift_transaction_store.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class FakeUser extends Fake implements User {
  FakeUser(this._uid);
  final String _uid;

  @override
  String get uid => _uid;
}

void main() {
  late Directory tempDir;
  late StreamController<User?> authController;
  late ProviderContainer container;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tx_providers_test_');
    authController = StreamController<User?>();
    container = ProviderContainer(
      overrides: [
        appSupportDirProvider.overrideWith((ref) async => tempDir),
        authStateChangesProvider.overrideWith((ref) => authController.stream),
      ],
    );
  });

  tearDown(() async {
    final db = container.read(databaseProvider).valueOrNull;
    await db?.close();
    container.dispose();
    unawaited(authController.close());
    if (tempDir.existsSync()) {
      try {
        await tempDir.delete(recursive: true);
      } on FileSystemException {
        // Windows file locks may prevent temporary directory deletion.
      }
    }
  });

  Future<void> setAuthUser(User? user) async {
    authController.add(user);
    await pumpEventQueue();
  }

  test('P-10 #49: transactionStoreProvider gives a Drift store on the signed-in database', () async {
    await setAuthUser(FakeUser('uid_A'));
    final store = await container.read(transactionStoreProvider.future);
    expect(store, isA<DriftTransactionStore>());

    final db = await container.read(databaseProvider.future);
    expect(db, isNotNull);

    await db!
        .into(db.wallets)
        .insert(
          WalletsCompanion.insert(
            id: 'w1',
            name: 'Test Wallet',
            kind: 'bank',
            currency: 'USD',
            openingBalanceMinor: 10000,
            status: 'active',
            createdOn: LocalDate(2026, 1, 1),
            hasTransactions: const Value(false),
            deleted: const Value(false),
          ),
        );

    await DriftUnitOfWork(db).run(
      () => store.create(
        Expense(
          id: 'x1',
          walletId: 'w1',
          categoryId: 'def-food',
          amount: Money(2550, CurrencyCode.usd),
          date: LocalDate(2026, 11, 15),
        ),
      ),
    );

    expect(await store.balanceOf('w1'), equals(Money(7450, CurrencyCode.usd)));

    final outboxRows = await db.select(db.outbox).get();
    expect(outboxRows, hasLength(1));

    await setAuthUser(null);
    await expectLater(
      container.read(transactionStoreProvider.future),
      throwsStateError,
    );
  });

  test('P-10 #50: transactionIdProvider returns unique 20 character alphanumeric ids', () {
    final getTransactionId = container.read(transactionIdProvider);
    final firstId = getTransactionId();
    expect(RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(firstId), isTrue);

    final ids = <String>{};
    for (var i = 0; i < 100; i++) {
      ids.add(getTransactionId());
    }
    expect(ids, hasLength(100));
  });
}
