import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/categories/category_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validateNewCategory', () {
    test('AC-13.3 #8: a name taken by the same type is a duplicate', () {
      final result = validateNewCategory(
        name: 'Coffee',
        type: CategoryType.expense,
        takenNames: const ['Coffee'],
        reservedNames: const [],
      );
      expect(
        result,
        const InvalidNewCategory(CategoryFieldError.duplicateName),
      );
    });

    test('AC-13.3 #9: comparison is trimmed and case-insensitive', () {
      final result = validateNewCategory(
        name: '  COFFEE ',
        type: CategoryType.expense,
        takenNames: const ['coffee'],
        reservedNames: const [],
      );
      expect(
        result,
        const InvalidNewCategory(CategoryFieldError.duplicateName),
      );
    });

    test('AC-13.3 #10: a default display name in ar or en is a duplicate', () {
      final result1 = validateNewCategory(
        name: 'طعام',
        type: CategoryType.expense,
        takenNames: const [],
        reservedNames: const ['طعام', 'Food'],
      );
      expect(
        result1,
        const InvalidNewCategory(CategoryFieldError.duplicateName),
      );

      final result2 = validateNewCategory(
        name: 'food ',
        type: CategoryType.expense,
        takenNames: const [],
        reservedNames: const ['طعام', 'Food'],
      );
      expect(
        result2,
        const InvalidNewCategory(CategoryFieldError.duplicateName),
      );
    });

    test('AC-13.3 #11: a new name is valid, trimmed, with its type', () {
      final result = validateNewCategory(
        name: '  Coffee ',
        type: CategoryType.income,
        takenNames: const ['Tea'],
        reservedNames: const ['Salary', 'راتب'],
      );
      final expectedName =
          (CategoryName.parse('Coffee') as ValidCategoryName).value;
      expect(result, ValidNewCategory(expectedName, CategoryType.income));
    });

    test('AC-13.7 #12: name errors win over duplicate', () {
      final emptyResult = validateNewCategory(
        name: '   ',
        type: CategoryType.expense,
        takenNames: const [''],
        reservedNames: const [],
      );
      expect(emptyResult, const InvalidNewCategory(CategoryFieldError.empty));

      final tooLongName = 'a' * 51;
      final tooLongResult = validateNewCategory(
        name: tooLongName,
        type: CategoryType.expense,
        takenNames: [tooLongName],
        reservedNames: const [],
      );
      expect(
        tooLongResult,
        const InvalidNewCategory(CategoryFieldError.tooLong),
      );
    });
  });

  group('categoriesOffered', () {
    test('I-10 #13: only categories of the requested type, in input order', () {
      final e1 = Category(
        id: 'e1',
        name: (CategoryName.parse('Food') as ValidCategoryName).value,
        type: CategoryType.expense,
        isDefault: true,
      );
      final i1 = Category(
        id: 'i1',
        name: (CategoryName.parse('Salary') as ValidCategoryName).value,
        type: CategoryType.income,
        isDefault: true,
      );
      final e2 = Category(
        id: 'e2',
        name: (CategoryName.parse('Tax') as ValidCategoryName).value,
        type: CategoryType.expense,
        isDefault: false,
      );
      final i2 = Category(
        id: 'i2',
        name: (CategoryName.parse('Bonus') as ValidCategoryName).value,
        type: CategoryType.income,
        isDefault: false,
      );

      final input = [e1, i1, e2, i2];

      expect(categoriesOffered(input, CategoryType.income), equals([i1, i2]));
      expect(categoriesOffered(input, CategoryType.expense), equals([e1, e2]));
    });
  });
}
