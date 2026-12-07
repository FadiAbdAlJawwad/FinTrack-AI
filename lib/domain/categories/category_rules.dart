import 'category.dart';

enum CategoryFieldError { empty, tooLong, duplicateName }

sealed class NewCategoryValidation {
  const NewCategoryValidation();
}

final class ValidNewCategory extends NewCategoryValidation {
  const ValidNewCategory(this.name, this.type);

  final CategoryName name;
  final CategoryType type;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValidNewCategory &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          type == other.type;

  @override
  int get hashCode => Object.hash(name, type);
}

final class InvalidNewCategory extends NewCategoryValidation {
  const InvalidNewCategory(this.error);

  final CategoryFieldError error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvalidNewCategory &&
          runtimeType == other.runtimeType &&
          error == other.error;

  @override
  int get hashCode => error.hashCode;
}

/// I-12, AC-13.3, AC-13.7. [takenNames]: names of non-deleted categories of [type] (from the store).
/// [reservedNames]: ar and en display text of the default categories of [type] (P-11, MSE 29 Q1).
/// Comparison: trimmed, case-insensitive. Name errors (empty, tooLong) win over duplicateName.
NewCategoryValidation validateNewCategory({
  required String name,
  required CategoryType type,
  required Iterable<String> takenNames,
  required Iterable<String> reservedNames,
}) {
  final parseResult = CategoryName.parse(name);
  switch (parseResult) {
    case ValidCategoryName(:final value):
      final key = value.value.toLowerCase();
      final isDuplicate =
          takenNames.any((t) => t.trim().toLowerCase() == key) ||
          reservedNames.any((r) => r.trim().toLowerCase() == key);
      if (isDuplicate) {
        return const InvalidNewCategory(CategoryFieldError.duplicateName);
      }
      return ValidNewCategory(value, type);
    case InvalidCategoryName(:final error):
      return InvalidNewCategory(switch (error) {
        CategoryNameError.empty => CategoryFieldError.empty,
        CategoryNameError.tooLong => CategoryFieldError.tooLong,
      });
  }
}

/// I-10, AC-13.2: categories of [type] only, in input order.
List<Category> categoriesOffered(
  Iterable<Category> categories,
  CategoryType type,
) => List.unmodifiable(categories.where((c) => c.type == type));
