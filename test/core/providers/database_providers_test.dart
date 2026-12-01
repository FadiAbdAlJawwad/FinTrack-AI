import 'dart:async';
import 'dart:io';

import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/core/providers/firebase_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/data/drift/wallets_writer.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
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
    tempDir = await Directory.systemTemp.createTemp('db_providers_test_');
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

  test('T5 Q18 uid A then uid B closes A and creates B file', () async {
    await setAuthUser(FakeUser('uid_A'));
    final dbA = await container.read(databaseProvider.future);
    expect(dbA, isNotNull);

    await setAuthUser(FakeUser('uid_B'));
    final dbB = await container.read(databaseProvider.future);
    expect(dbB, isNotNull);

    final dbBFile = File(
      '${tempDir.path}${Platform.pathSeparator}fintrack_uid_B.sqlite',
    );
    expect(dbBFile.existsSync(), isTrue);

    await expectLater(() => dbA!.select(dbA.wallets).get(), throwsA(anything));
  });

  test('T6 Q18 uid A then null yields no database and file remains', () async {
    await setAuthUser(FakeUser('uid_A'));
    final dbA = await container.read(databaseProvider.future);
    expect(dbA, isNotNull);

    await setAuthUser(null);
    final dbNull = await container.read(databaseProvider.future);
    expect(dbNull, isNull);

    final dbAFile = File(
      '${tempDir.path}${Platform.pathSeparator}fintrack_uid_A.sqlite',
    );
    expect(dbAFile.existsSync(), isTrue);
  });

  test('T7 Q18 P-11 uid A then null then uid A reopens cleanly', () async {
    await setAuthUser(FakeUser('uid_A'));
    final dbA1 = await container.read(databaseProvider.future);
    expect(dbA1, isNotNull);

    authController.add(null);
    authController.add(FakeUser('uid_A'));
    await pumpEventQueue();

    final dbA2 = await container.read(databaseProvider.future);
    expect(dbA2, isNotNull);

    await DriftUnitOfWork(dbA2!).run(() async {
      await WalletsWriter(dbA2, DateTime.now).create(
        WalletDto(
          id: 'w1',
          name: 'Test Wallet',
          kind: 'bank',
          currency: 'USD',
          openingBalanceMinor: 1000,
          status: 'active',
          createdOn: LocalDate(2026, 1, 1),
          hasTransactions: false,
          deleted: false,
        ),
      );
    });

    final wallets = await dbA2.select(dbA2.wallets).get();
    expect(wallets, hasLength(1));
  });

  test(
    'T8 P-18 same uid with different User object returns identical instance',
    () async {
      await setAuthUser(FakeUser('uid_A'));
      final db1 = await container.read(databaseProvider.future);

      await setAuthUser(FakeUser('uid_A'));
      final db2 = await container.read(databaseProvider.future);

      expect(identical(db1, db2), isTrue);
    },
  );

  test('T9 P-16 walletIdProvider returns unique 20 char alphanumeric ids', () {
    final getWalletId = container.read(walletIdProvider);
    final firstId = getWalletId();
    expect(RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(firstId), isTrue);

    final ids = <String>{};
    for (var i = 0; i < 100; i++) {
      ids.add(getWalletId());
    }
    expect(ids, hasLength(100));
  });
}
