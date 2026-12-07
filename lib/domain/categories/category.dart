enum CategoryType { expense, income }

enum SystemKey { fees, otherExpense, otherIncome }

enum CategoryNameError { empty, tooLong }

sealed class CategoryNameResult {
  const CategoryNameResult();
}

final class ValidCategoryName extends CategoryNameResult {
  const ValidCategoryName(this.value);

  final CategoryName value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValidCategoryName &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class InvalidCategoryName extends CategoryNameResult {
  const InvalidCategoryName(this.error);

  final CategoryNameError error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvalidCategoryName &&
          runtimeType == other.runtimeType &&
          error == other.error;

  @override
  int get hashCode => error.hashCode;
}

final class CategoryName {
  const CategoryName._(this.value);

  final String value;
  static const maxCodePoints = 50;

  /// Trims, then 1..50 Unicode code points (AC-13.7, P-4).
  static CategoryNameResult parse(String raw) =>
      throw UnimplementedError('C1a');

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryName &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}

/// For a default category, name.value is the stable key (P-9), never displayed;
/// the UI shows ARB text (MSE 29 Q1).
final class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    required this.isDefault,
    this.systemKey,
  });

  final String id;
  final CategoryName name;
  final CategoryType type;
  final bool isDefault;
  final SystemKey? systemKey;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Category &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          type == other.type &&
          isDefault == other.isDefault &&
          systemKey == other.systemKey;

  @override
  int get hashCode => Object.hash(id, name, type, isDefault, systemKey);
}
