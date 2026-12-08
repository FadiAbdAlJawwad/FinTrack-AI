import 'dart:async';

import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/core/providers/firebase_providers.dart';
import 'package:fin_track_ai/core/providers/session_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/domain/auth/user_document.dart';
import 'package:fin_track_ai/domain/auth/user_document_gateway.dart';
import 'package:fin_track_ai/domain/categories/default_categories.dart';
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
  _FakeGateway([this.result = const UserDocumentCreated()]);

  final EnsureUserDocumentResult result;
  final List<UserDocumentFields> calls = [];

  @override
  Future<EnsureUserDocumentResult> ensureExists(
    UserDocumentFields fields,
  ) async {
    calls.add(fields);
    return result;
  }
}

class _PendingGateway implements UserDocumentGateway {
  final _completer = Completer<EnsureUserDocumentResult>();

  void complete(EnsureUserDocumentResult result) => _completer.complete(result);

  @override
  Future<EnsureUserDocumentResult> ensureExists(UserDocumentFields fields) =>
      _completer.future;
}

ProviderContainer makeContainer({
  AppDatabase? db,
  User? user,
  UserDocumentGateway? gateway,
}) {
  if (db != null) {
    addTearDown(db.close);
  }
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWith((ref) async => db),
      authStateChangesProvider.overrideWith((ref) => Stream.value(user)),
      if (gateway != null)
        userDocumentGatewayProvider.overrideWithValue(gateway),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('Session Providers', () {
    test('AC-01.6 #37: session start seeds the 8 default categories', () async {
      final db = openInMemory();
      final gateway = _FakeGateway();
      final user = FakeUser(uid: 'u1');
      final container = makeContainer(db: db, user: user, gateway: gateway);

      await container.read(ensureDefaultCategoriesProvider.future);

      final categories = await db.select(db.categories).get();
      final categoryIds = categories.map((c) => c.id).toSet();
      final expectedIds = defaultCategories.map((c) => c.id).toSet();
      expect(categoryIds, equals(expectedIds));

      final outboxRows = await db.select(db.outbox).get();
      expect(outboxRows, hasLength(1));
    });

    test('MSE 29 Q3 #38: a second session start inserts nothing', () async {
      final db = openInMemory();
      final gateway = _FakeGateway();
      final user = FakeUser(uid: 'u1');
      final container = makeContainer(db: db, user: user, gateway: gateway);

      await container.read(ensureDefaultCategoriesProvider.future);

      container.invalidate(ensureDefaultCategoriesProvider);
      await container.read(ensureDefaultCategoriesProvider.future);

      final categories = await db.select(db.categories).get();
      expect(categories, hasLength(8));

      final outboxRows = await db.select(db.outbox).get();
      expect(outboxRows, hasLength(1));
    });

    test(
      'P-12 #39: no signed-in user seeds nothing and calls no gateway',
      () async {
        final gateway = _FakeGateway();
        final container = makeContainer(db: null, user: null, gateway: gateway);

        await expectLater(
          container.read(ensureDefaultCategoriesProvider.future),
          completes,
        );
        expect(await container.read(ensureUserDocumentProvider.future), isNull);
        expect(gateway.calls, isEmpty);
      },
    );

    test(
      'W4 #40: session start ensures the user document of the signed-in user',
      () async {
        final db1 = openInMemory();
        final gateway1 = _FakeGateway(const UserDocumentCreated());
        final user1 = FakeUser(
          uid: 'u1',
          displayName: 'Fadi',
          email: 'a@b.c',
          photoURL: null,
        );
        final container1 = makeContainer(
          db: db1,
          user: user1,
          gateway: gateway1,
        );

        final result = await container1.read(ensureUserDocumentProvider.future);
        expect(result, const UserDocumentCreated());
        expect(gateway1.calls, [
          const UserDocumentFields(
            uid: 'u1',
            fullName: 'Fadi',
            email: 'a@b.c',
            photoUrl: null,
          ),
        ]);

        final db2 = openInMemory();
        final gateway2 = _FakeGateway(const UserDocumentCreated());
        final user2 = FakeUser(
          uid: 'u2',
          displayName: null,
          email: 'x@y.z',
          photoURL: null,
        );
        final container2 = makeContainer(
          db: db2,
          user: user2,
          gateway: gateway2,
        );

        await container2.read(ensureUserDocumentProvider.future);
        expect(gateway2.calls.single.fullName, '');
      },
    );

    test(
      'W4 #41: a failed user document never blocks category seeding',
      () async {
        final db = openInMemory();
        final gateway = _PendingGateway();
        final container = makeContainer(
          db: db,
          user: FakeUser(uid: 'u1'),
          gateway: gateway,
        );

        final docFuture = container.read(ensureUserDocumentProvider.future);

        await expectLater(
          container.read(ensureDefaultCategoriesProvider.future),
          completes,
        );
        expect(await db.select(db.categories).get(), hasLength(8));

        gateway.complete(
          const UserDocumentEnsureFailed(UserDocumentFailure.offline),
        );
        expect(
          await docFuture,
          const UserDocumentEnsureFailed(UserDocumentFailure.offline),
        );
      },
    );
  });
}
