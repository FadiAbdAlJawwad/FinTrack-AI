import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/auth/user_document.dart';
import '../../domain/auth/user_document_gateway.dart';

/// OI-18, MSE 29 W4, P-8: create-if-absent through runTransaction (get, then set only when missing).
/// Document: fullName (trimmed; blank → 'FinTrack User', the legacy fallback; stored, never displayed),
/// email (key always present, may be null), createdAt = FieldValue.serverTimestamp(), uid,
/// photoUrl only when non-null. Never baseCurrency (OI-13).
/// FirebaseException code 'unavailable' or 'deadline-exceeded' → offline; 'permission-denied' → denied;
/// any other code → unknown. Non-Firebase errors are rethrown. Removed in B-13.
class FirestoreUserDocumentWriter implements UserDocumentGateway {
  FirestoreUserDocumentWriter(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<EnsureUserDocumentResult> ensureExists(
    UserDocumentFields fields,
  ) async {
    try {
      final ref = _firestore.collection('users').doc(fields.uid);
      return await _firestore.runTransaction((tx) async {
        final snapshot = await tx.get(ref);
        if (snapshot.exists) {
          return const UserDocumentPresent();
        }

        final trimmedName = fields.fullName.trim();
        final fullName = trimmedName.isEmpty ? 'FinTrack User' : trimmedName;
        final data = <String, dynamic>{
          'fullName': fullName,
          'email': fields.email,
          'createdAt': FieldValue.serverTimestamp(),
          'uid': fields.uid,
          if (fields.photoUrl != null) 'photoUrl': fields.photoUrl,
        };

        tx.set(ref, data);
        return const UserDocumentCreated();
      });
    } on FirebaseException catch (e) {
      final failure = switch (e.code) {
        'unavailable' || 'deadline-exceeded' => UserDocumentFailure.offline,
        'permission-denied' => UserDocumentFailure.denied,
        _ => UserDocumentFailure.unknown,
      };
      return UserDocumentEnsureFailed(failure);
    }
  }
}
