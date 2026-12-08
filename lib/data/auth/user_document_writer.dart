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

  // ignore: unused_field
  final FirebaseFirestore _firestore;

  @override
  Future<EnsureUserDocumentResult> ensureExists(UserDocumentFields fields) =>
      throw UnimplementedError('C4b');
}
