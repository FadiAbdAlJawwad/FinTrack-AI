/// OI-18, MSE 29 W4: fields of the legacy user document users/{uid}. Removed in B-13.
final class UserDocumentFields {
  const UserDocumentFields({
    required this.uid,
    required this.fullName,
    this.email,
    this.photoUrl,
  });

  final String uid;
  final String fullName;
  final String? email;
  final String? photoUrl;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserDocumentFields &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          fullName == other.fullName &&
          email == other.email &&
          photoUrl == other.photoUrl;

  @override
  int get hashCode => Object.hash(uid, fullName, email, photoUrl);
}

/// Typed failure cases for ensuring the legacy user document exists.
enum UserDocumentFailure {
  /// No connection or service unavailable (retried at the next session start).
  offline,

  /// Rejected by firestore.rules.
  denied,

  /// Any other Firestore error.
  unknown,
}

/// Typed result of ensuring the legacy user document exists.
sealed class EnsureUserDocumentResult {
  const EnsureUserDocumentResult();
}

/// The user document did not exist and was created.
final class UserDocumentCreated extends EnsureUserDocumentResult {
  const UserDocumentCreated();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserDocumentCreated && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// The user document already existed and was left untouched.
final class UserDocumentPresent extends EnsureUserDocumentResult {
  const UserDocumentPresent();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserDocumentPresent && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Ensuring the user document failed with a typed Firestore error.
final class UserDocumentEnsureFailed extends EnsureUserDocumentResult {
  const UserDocumentEnsureFailed(this.failure);

  final UserDocumentFailure failure;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserDocumentEnsureFailed &&
          runtimeType == other.runtimeType &&
          failure == other.failure;

  @override
  int get hashCode => failure.hashCode;
}
