import 'package:fin_track_ai/domain/auth/user_document.dart';
import 'package:fin_track_ai/domain/auth/user_document_gateway.dart';
import 'package:fin_track_ai/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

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

class _FakeCredential extends Fake implements UserCredential {
  _FakeCredential(this.user);

  @override
  final User? user;
}

class _FakeAuth extends Fake implements FirebaseAuth {
  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    return _FakeCredential(
      FakeUser(uid: 'u1', displayName: null, email: email),
    );
  }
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

void main() {
  group('AuthRepository User Document', () {
    test('AC-01.6 #42: email sign-up ensures the user document with the typed name', () async {
      final gateway = _FakeGateway(const UserDocumentCreated());
      final repo = AuthRepository(_FakeAuth(), gateway);

      final userModel = await repo.signUp('Fadi', 'a@b.c', 'pw123456');

      expect(userModel.uid, equals('u1'));
      expect(
        gateway.calls,
        equals([
          const UserDocumentFields(uid: 'u1', fullName: 'Fadi', email: 'a@b.c'),
        ]),
      );
    });

    test('W4 #43: a failed user document never fails sign-up', () async {
      final gateway = _FakeGateway(
        const UserDocumentEnsureFailed(UserDocumentFailure.offline),
      );
      final repo = AuthRepository(_FakeAuth(), gateway);

      final userModel = await repo.signUp('Fadi', 'a@b.c', 'pw123456');

      expect(userModel.uid, equals('u1'));
      expect(gateway.calls, hasLength(1));
    });
  });
}
