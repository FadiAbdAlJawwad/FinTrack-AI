import 'user_document.dart';

/// OI-18, MSE 29 W4, P-8: creates users/{uid} only when it is absent (create-if-absent;
/// an existing document is never written, so createdAt never changes). Never writes baseCurrency (OI-13).
/// Online only; never inside UnitOfWork.run. Firestore errors are returned as
/// UserDocumentEnsureFailed; any other error is rethrown. Removed in B-13.
abstract interface class UserDocumentGateway {
  Future<EnsureUserDocumentResult> ensureExists(UserDocumentFields fields);
}
