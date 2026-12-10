import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_track_ai/data/auth/user_document_writer.dart';
import 'package:fin_track_ai/domain/auth/user_document.dart';
import 'package:flutter_test/flutter_test.dart';

// ignore: subtype_of_sealed_class
class _FakeDocRef extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocRef(this.path);

  @override
  final String path;
}

// ignore: subtype_of_sealed_class
class _FakeSnapshot<T extends Object?> extends Fake
    implements DocumentSnapshot<T> {
  _FakeSnapshot(this._exists);

  final bool _exists;

  @override
  bool get exists => _exists;
}

class _FakeTransaction extends Fake implements Transaction {
  _FakeTransaction(this.exists);

  final bool exists;
  final List<String> reads = [];
  final List<({String path, Map<String, dynamic> data})> sets = [];

  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> documentReference,
  ) async {
    reads.add(documentReference.path);
    return _FakeSnapshot<T>(exists);
  }

  @override
  Transaction set<T>(
    DocumentReference<T> documentReference,
    T data, [
    SetOptions? options,
  ]) {
    sets.add((
      path: documentReference.path,
      data: data as Map<String, dynamic>,
    ));
    return this;
  }
}

// ignore: subtype_of_sealed_class
class _FakeCollection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollection(this._collectionPath);

  final String _collectionPath;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    final docPath = path != null ? '$_collectionPath/$path' : _collectionPath;
    return _FakeDocRef(docPath);
  }
}

class _FakeFirestore extends Fake implements FirebaseFirestore {
  _FakeFirestore({this.exists = false, this.error});

  final bool exists;
  final Object? error;
  int runs = 0;
  late final _FakeTransaction tx = _FakeTransaction(exists);

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollection(collectionPath);
  }

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    runs++;
    if (error != null) {
      throw error!;
    }
    return transactionHandler(tx);
  }
}

void main() {
  test(
    'AC-01.6 #32: an absent user document is created without baseCurrency',
    () async {
      final fake = _FakeFirestore(exists: false);
      final writer = FirestoreUserDocumentWriter(fake);
      const fields = UserDocumentFields(
        uid: 'u1',
        fullName: 'Fadi',
        email: 'a@b.c',
        photoUrl: null,
      );

      final result = await writer.ensureExists(fields);

      expect(result, equals(const UserDocumentCreated()));
      expect(fake.tx.reads, equals(['users/u1']));
      expect(fake.tx.sets, hasLength(1));
      expect(fake.tx.sets.first.path, equals('users/u1'));
      final data = fake.tx.sets.first.data;
      expect(
        data.keys.toSet(),
        equals({'fullName', 'email', 'createdAt', 'uid'}),
      );
      expect(data['fullName'], equals('Fadi'));
      expect(data['email'], equals('a@b.c'));
      expect(data['uid'], equals('u1'));
      expect(data['createdAt'], isA<FieldValue>());
      expect(data.containsKey('baseCurrency'), isFalse);
    },
  );

  test(
    'AC-01.7 #33: a blank name stores the fallback and photoUrl is kept',
    () async {
      final fake = _FakeFirestore(exists: false);
      final writer = FirestoreUserDocumentWriter(fake);
      const fields = UserDocumentFields(
        uid: 'u2',
        fullName: '   ',
        email: null,
        photoUrl: 'https://example.com/p.png',
      );

      final result = await writer.ensureExists(fields);

      expect(result, equals(const UserDocumentCreated()));
      expect(fake.tx.sets, hasLength(1));
      final data = fake.tx.sets.first.data;
      expect(
        data.keys.toSet(),
        equals({'fullName', 'email', 'createdAt', 'uid', 'photoUrl'}),
      );
      expect(data['fullName'], equals('FinTrack User'));
      expect(data['email'], isNull);
      expect(data['photoUrl'], equals('https://example.com/p.png'));
    },
  );

  test('OI-18 #34: a present user document is never written', () async {
    final fake = _FakeFirestore(exists: true);
    final writer = FirestoreUserDocumentWriter(fake);
    const fields = UserDocumentFields(
      uid: 'u3',
      fullName: 'Fadi',
      email: 'a@b.c',
    );

    final result = await writer.ensureExists(fields);

    expect(result, equals(const UserDocumentPresent()));
    expect(fake.tx.sets, isEmpty);
  });

  test('W4 #35: Firestore errors become typed failures', () async {
    final cases = [
      ('unavailable', UserDocumentFailure.offline),
      ('deadline-exceeded', UserDocumentFailure.offline),
      ('permission-denied', UserDocumentFailure.denied),
      ('aborted', UserDocumentFailure.unknown),
    ];

    for (final (code, expected) in cases) {
      final fake = _FakeFirestore(
        error: FirebaseException(plugin: 'cloud_firestore', code: code),
      );
      final writer = FirestoreUserDocumentWriter(fake);
      const fields = UserDocumentFields(
        uid: 'u4',
        fullName: 'Fadi',
        email: 'a@b.c',
      );

      final result = await writer.ensureExists(fields);

      expect(result, equals(UserDocumentEnsureFailed(expected)));
      expect(fake.tx.sets, isEmpty);
    }
  });

  test(
    'AGENTS #36: a non-Firestore error is rethrown, never swallowed',
    () async {
      final fake = _FakeFirestore(error: StateError('boom'));
      final writer = FirestoreUserDocumentWriter(fake);
      const fields = UserDocumentFields(
        uid: 'u5',
        fullName: 'Fadi',
        email: 'a@b.c',
      );

      await expectLater(
        writer.ensureExists(fields),
        throwsA(isA<StateError>()),
      );
    },
  );
}
