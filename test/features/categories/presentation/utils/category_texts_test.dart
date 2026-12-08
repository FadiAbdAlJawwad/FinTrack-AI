import 'dart:ui';

import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/categories/category_rules.dart';
import 'package:fin_track_ai/domain/categories/default_categories.dart';
import 'package:fin_track_ai/features/categories/presentation/utils/category_field_error_text.dart';
import 'package:fin_track_ai/features/categories/presentation/utils/category_texts.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ar = lookupAppLocalizations(const Locale('ar'));

  Category byId(String id) => defaultCategories.firstWhere((c) => c.id == id);

  final custom = Category(
    id: 'custom-1',
    name: (CategoryName.parse('Coffee') as ValidCategoryName).value,
    type: CategoryType.expense,
    isDefault: false,
  );

  test(
    'AC-13.1 #54: en display names of the 8 defaults and of a custom category',
    () {
      expect(categoryDisplayName(en, byId('def-food')), equals('Food'));
      expect(
        categoryDisplayName(en, byId('def-transport')),
        equals('Transport'),
      );
      expect(categoryDisplayName(en, byId('def-shopping')), equals('Shopping'));
      expect(
        categoryDisplayName(en, byId('def-entertainment')),
        equals('Entertainment'),
      );
      expect(categoryDisplayName(en, byId('sys-fees')), equals('Fees'));
      expect(
        categoryDisplayName(en, byId('sys-other-expense')),
        equals('Other'),
      );
      expect(
        categoryDisplayName(en, byId('sys-other-income')),
        equals('Other'),
      );
      expect(categoryDisplayName(en, byId('def-salary')), equals('Salary'));
      expect(categoryDisplayName(en, custom), equals('Coffee'));
    },
  );

  test('AC-13.1 #55: ar display names of the 8 defaults', () {
    expect(categoryDisplayName(ar, byId('def-food')), equals('طعام'));
    expect(categoryDisplayName(ar, byId('def-transport')), equals('مواصلات'));
    expect(categoryDisplayName(ar, byId('def-shopping')), equals('تسوق'));
    expect(categoryDisplayName(ar, byId('def-entertainment')), equals('ترفيه'));
    expect(categoryDisplayName(ar, byId('sys-fees')), equals('رسوم'));
    expect(categoryDisplayName(ar, byId('sys-other-expense')), equals('أخرى'));
    expect(categoryDisplayName(ar, byId('sys-other-income')), equals('أخرى'));
    expect(categoryDisplayName(ar, byId('def-salary')), equals('راتب'));
    expect(categoryDisplayName(ar, custom), equals('Coffee'));
  });

  test('P-11 D12 #56: reserved names per type hold the ar and en texts of that type only', () {
    expect(
      reservedCategoryNames(CategoryType.expense),
      unorderedEquals([
        'Food',
        'Transport',
        'Shopping',
        'Entertainment',
        'Fees',
        'Other',
        'طعام',
        'مواصلات',
        'تسوق',
        'ترفيه',
        'رسوم',
        'أخرى',
      ]),
    );
    expect(
      reservedCategoryNames(CategoryType.income),
      unorderedEquals(['Salary', 'Other', 'راتب', 'أخرى']),
    );
  });

  test('AC-13.3 AC-13.7 #57: field errors map to their ARB texts', () {
    expect(
      categoryFieldErrorText(en, CategoryFieldError.empty),
      equals(en.categoryNameRequired),
    );
    expect(
      categoryFieldErrorText(en, CategoryFieldError.tooLong),
      equals(en.categoryNameTooLong),
    );
    expect(
      categoryFieldErrorText(en, CategoryFieldError.duplicateName),
      equals(en.categoryNameExists),
    );
  });
}
