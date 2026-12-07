/// Typed error cases for category deletion.
enum DeleteCategoryError {
  /// No row with that id, or the row is already deleted.
  notFound,

  /// AC-13.5, I-15: default and system categories are never deleted.
  isDefault,
}

/// Typed result of category deletion.
sealed class DeleteCategoryResult {
  const DeleteCategoryResult();
}

/// Category was successfully deleted.
final class CategoryDeleted extends DeleteCategoryResult {
  const CategoryDeleted();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryDeleted && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Category deletion was rejected.
final class DeleteCategoryRejected extends DeleteCategoryResult {
  const DeleteCategoryRejected(this.error);

  final DeleteCategoryError error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeleteCategoryRejected &&
          runtimeType == other.runtimeType &&
          error == other.error;

  @override
  int get hashCode => error.hashCode;
}
