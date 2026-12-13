import 'package:flutter/widgets.dart';

import '../../../../core/l10n/category_display_name.dart';
import '../../../../domain/categories/category.dart';
import '../../../../domain/categories/default_categories.dart';
import '../../../../l10n/app_localizations.dart';

export '../../../../core/l10n/category_display_name.dart';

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
