import 'dart:async';

import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/core/providers/firebase_providers.dart';
import 'package:fin_track_ai/core/providers/session_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/data/drift/wallets_writer.dart';
import 'package:fin_track_ai/domain/auth/user_document.dart';
import 'package:fin_track_ai/domain/auth/user_document_gateway.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class FakeUser extends Fake implements User {
  FakeUser({required this.uid, this.displayName, this.email, this.photoURL});

  @override
  final String uid;

  @override
  final String? displayName;

  @override
  final String? email;

  @override
  final String? photoURL;
}

class _FakeGateway implements UserDocumentGateway {
  _FakeGateway();

  final EnsureUserDocumentResult result = const UserDocumentCreated();
  final List<UserDocumentFields> calls = [];

  @override
  Future<EnsureUserDocumentResult> ensureExists(
    UserDocumentFields fields,
  ) async {
    calls.add(fields);
    return result;
  }
}

class FakeAuth extends Fake implements FirebaseAuth {
  FakeAuth({this.currentUser});

  @override
  User? currentUser;
}

ProviderContainer _createContainer({
  required AppDatabase db,
  required UserDocumentGateway gateway,
  required FakeAuth fakeAuth,
  required StreamController<User?> authController,
  Duration timeout = const Duration(milliseconds: 200),
}) {
  final container = ProviderContainer(
    overrides: [
      firebaseAuthProvider.overrideWithValue(fakeAuth),
      authStateChangesProvider.overrideWith((ref) => authController.stream),
      databaseProvider.overrideWith((ref) async {
        final uid = ref.watch(
          authStateChangesProvider.select((s) => s.valueOrNull?.uid),
        );
        return uid == null ? null : db;
      }),
      userDocumentGatewayProvider.overrideWithValue(gateway),
      walletProbeTimeoutProvider.overrideWithValue(timeout),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('Session Hooks & Active Wallet Probe', () {
    test(
      'D3 #44: session hooks start category seeding and the user document',
      () async {
        final db = openInMemory();
        addTearDown(db.close);
        final gateway = _FakeGateway();
        final user = FakeUser(uid: 'u1');
        final fakeAuth = FakeAuth(currentUser: user);
        final authController = StreamController<User?>.broadcast();
        addTearDown(authController.close);

        final container = _createContainer(
          db: db,
          gateway: gateway,
          fakeAuth: fakeAuth,
          authController: authController,
        );

        fakeAuth.currentUser = user;
        authController.add(user);
        await pumpEventQueue();

        container.read(sessionHooksProvider);

        expect(container.exists(ensureDefaultCategoriesProvider), isTrue);
        expect(container.exists(ensureUserDocumentProvider), isTrue);

        await container.read(ensureDefaultCategoriesProvider.future);
        final categories = await db.select(db.categories).get();
        expect(categories, hasLength(8));
      },
    );

    test(
      'D4 #45: the wallet probe waits for the session of the current user',
      () async {
        final db = openInMemory();
        addTearDown(db.close);
        final gateway = _FakeGateway();
        final user = FakeUser(uid: 'u1');
        final fakeAuth = FakeAuth(currentUser: user);
        final authController = StreamController<User?>.broadcast();
        addTearDown(authController.close);

        final container = _createContainer(
          db: db,
          gateway: gateway,
          fakeAuth: fakeAuth,
          authController: authController,
        );

        fakeAuth.currentUser = user;
        authController.add(null);
        await pumpEventQueue();

        final pending = container.read(activeWalletProbeProvider)();
        authController.add(user);

        expect(await pending, isFalse);
      },
    );

    test('P-10 #46: the probe is true when an active wallet exists', () async {
      final db = openInMemory();
      addTearDown(db.close);

      final uow = DriftUnitOfWork(db);
      final writer = WalletsWriter(db, DateTime.now);
      await uow.run(() async {
        await writer.create(
          WalletDto(
            id: 'w1',
            name: 'Cash Wallet',
            kind: 'cash',
            currency: 'ILS',
            openingBalanceMinor: 1000,
            status: 'active',
            createdOn: LocalDate(2026, 1, 1),
            hasTransactions: false,
            deleted: false,
          ),
        );
      });

      final gateway = _FakeGateway();
      final user = FakeUser(uid: 'u1');
      final fakeAuth = FakeAuth(currentUser: user);
      final authController = StreamController<User?>.broadcast();
      addTearDown(authController.close);

      final container = _createContainer(
        db: db,
        gateway: gateway,
        fakeAuth: fakeAuth,
        authController: authController,
      );

      fakeAuth.currentUser = user;
      authController.add(user);
      await pumpEventQueue();

      final hasActive = await container.read(activeWalletProbeProvider)();
      expect(hasActive, isTrue);
    });

    test('D4 #47: the probe gives up after the timeout', () async {
      final db = openInMemory();
      addTearDown(db.close);

      final gateway = _FakeGateway();
      final user = FakeUser(uid: 'u1');
      final fakeAuth = FakeAuth(currentUser: user);
      final authController = StreamController<User?>.broadcast();
      addTearDown(authController.close);

      final container = _createContainer(
        db: db,
        gateway: gateway,
        fakeAuth: fakeAuth,
        authController: authController,
      );

      fakeAuth.currentUser = user;
      authController.add(null);
      await pumpEventQueue();

      final probe = container.read(activeWalletProbeProvider);
      await expectLater(probe(), throwsA(isA<TimeoutException>()));
    });
  });
}
