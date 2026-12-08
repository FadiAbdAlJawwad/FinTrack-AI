// ignore: unused_import
import 'package:flutter/widgets.dart';

import '../../../../domain/categories/category.dart';
// ignore: unused_import
import '../../../../domain/categories/default_categories.dart';
import '../../../../l10n/app_localizations.dart';

/// AC-13.1, P-9, MSE 29 Q1: a default category shows its ARB text (looked up by its stored key); a custom one shows its own name. A default with an unknown key shows its stored name.
String categoryDisplayName(AppLocalizations loc, Category category) {
  throw UnimplementedError('C5b');
}

/// P-11, D12, I-12: display texts of the default categories of [type] in ar and en (both locales, whatever the current one), for validateNewCategory's reservedNames.
List<String> reservedCategoryNames(CategoryType type) {
  throw UnimplementedError('C5b');
}
