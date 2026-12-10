import 'category.dart';

/// The 8 default categories (MSE 29 Q2), fixed ids (P-3, I-15), stored keys (P-9).
List<Category> get defaultCategories {
  CategoryName parseKey(String key) {
    final result = CategoryName.parse(key);
    if (result is ValidCategoryName) {
      return result.value;
    }
    throw StateError('Invalid default category name key: $key');
  }

  return List.unmodifiable([
    Category(
      id: 'sys-fees',
      name: parseKey('fees'),
      type: CategoryType.expense,
      isDefault: true,
      systemKey: SystemKey.fees,
    ),
    Category(
      id: 'sys-other-expense',
      name: parseKey('otherExpense'),
      type: CategoryType.expense,
      isDefault: true,
      systemKey: SystemKey.otherExpense,
    ),
    Category(
      id: 'sys-other-income',
      name: parseKey('otherIncome'),
      type: CategoryType.income,
      isDefault: true,
      systemKey: SystemKey.otherIncome,
    ),
    Category(
      id: 'def-food',
      name: parseKey('food'),
      type: CategoryType.expense,
      isDefault: true,
    ),
    Category(
      id: 'def-transport',
      name: parseKey('transport'),
      type: CategoryType.expense,
      isDefault: true,
    ),
    Category(
      id: 'def-shopping',
      name: parseKey('shopping'),
      type: CategoryType.expense,
      isDefault: true,
    ),
    Category(
      id: 'def-entertainment',
      name: parseKey('entertainment'),
      type: CategoryType.expense,
      isDefault: true,
    ),
    Category(
      id: 'def-salary',
      name: parseKey('salary'),
      type: CategoryType.income,
      isDefault: true,
    ),
  ]);
}
