import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/categories/default_categories.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('defaultCategories', () {
    test('AC-13.1 #5: exactly these 8 defaults, in this order', () {
      final expected = [
        ('sys-fees', 'fees', CategoryType.expense, true, SystemKey.fees),
        (
          'sys-other-expense',
          'otherExpense',
          CategoryType.expense,
          true,
          SystemKey.otherExpense,
        ),
        (
          'sys-other-income',
          'otherIncome',
          CategoryType.income,
          true,
          SystemKey.otherIncome,
        ),
        ('def-food', 'food', CategoryType.expense, true, null),
        ('def-transport', 'transport', CategoryType.expense, true, null),
        ('def-shopping', 'shopping', CategoryType.expense, true, null),
        (
          'def-entertainment',
          'entertainment',
          CategoryType.expense,
          true,
          null,
        ),
        ('def-salary', 'salary', CategoryType.income, true, null),
      ];

      final actual = defaultCategories
          .map((c) => (c.id, c.name.value, c.type, c.isDefault, c.systemKey))
          .toList();

      expect(actual, equals(expected));
    });

    test('I-15 #6: exactly one default per SystemKey value, and every category with a systemKey is a default', () {
      for (final key in SystemKey.values) {
        expect(
          defaultCategories.where((c) => c.systemKey == key).length,
          equals(1),
        );
      }
      for (final cat in defaultCategories) {
        if (cat.systemKey != null) {
          expect(cat.isDefault, isTrue);
        }
      }
    });

    test('I-15 #7: ids are unique and two reads return equal lists (fixed ids, no random part)', () {
      final list1 = defaultCategories;
      final list2 = defaultCategories;

      expect(list1.map((c) => c.id).toSet().length, equals(8));
      expect(list1, equals(list2));
    });
  });
}
