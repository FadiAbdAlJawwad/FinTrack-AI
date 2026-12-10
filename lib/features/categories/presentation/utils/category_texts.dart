import 'package:flutter/widgets.dart';

import '../../../../domain/categories/category.dart';
import '../../../../domain/categories/default_categories.dart';
import '../../../../l10n/app_localizations.dart';

/// AC-13.1, P-9, MSE 29 Q1: a default category shows its ARB text (looked up by its stored key); a custom one shows its own name. A default with an unknown key shows its stored name.
String categoryDisplayName(AppLocalizations loc, Category category) {
  if (!category.isDefault) return category.name.value;
  return switch (category.name.value) {
    'food' => loc.categoryDefaultFood,
    'transport' => loc.categoryDefaultTransport,
    'shopping' => loc.categoryDefaultShopping,
    'entertainment' => loc.categoryDefaultEntertainment,
    'fees' => loc.categoryDefaultFees,
    'otherExpense' => loc.categoryDefaultOtherExpense,
    'otherIncome' => loc.categoryDefaultOtherIncome,
    'salary' => loc.categoryDefaultSalary,
    _ => category.name.value,
  };
}

/// P-11, D12, I-12: display texts of the default categories of [type] in ar and en (both locales, whatever the current one), for validateNewCategory's reservedNames.
List<String> reservedCategoryNames(CategoryType type) {
  final defaultsOfType = defaultCategories.where((c) => c.type == type);
  final names = <String>[];
  for (final locale in const [Locale('ar'), Locale('en')]) {
    final loc = lookupAppLocalizations(locale);
    for (final category in defaultsOfType) {
      names.add(categoryDisplayName(loc, category));
    }
  }
  return List.unmodifiable(names);
}
