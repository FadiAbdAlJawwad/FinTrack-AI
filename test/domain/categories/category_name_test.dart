import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CategoryName.parse', () {
    test('AC-13.7 #1: empty and whitespace-only names are invalid (empty)', () {
      for (final input in ['', '   ']) {
        final result = CategoryName.parse(input);
        expect(
          result,
          isA<InvalidCategoryName>().having(
            (v) => v.error,
            'error',
            CategoryNameError.empty,
          ),
        );
      }
    });

    test('AC-13.7 #2: 50 code points after trimming are valid and the value is trimmed', () {
      final input = '  ${'a' * 50} ';
      final result = CategoryName.parse(input);
      expect(
        result,
        isA<ValidCategoryName>().having(
          (v) => v.value.value,
          'value',
          'a' * 50,
        ),
      );
    });

    test('AC-13.7 #3: 51 code points are invalid (tooLong)', () {
      final input = 'a' * 51;
      final result = CategoryName.parse(input);
      expect(
        result,
        isA<InvalidCategoryName>().having(
          (v) => v.error,
          'error',
          CategoryNameError.tooLong,
        ),
      );
    });

    test(
      'AC-13.7 #4: 50 emoji (100 UTF-16 units) are valid; 51 emoji are tooLong',
      () {
        final validEmoji = '😀' * 50;
        final validResult = CategoryName.parse(validEmoji);
        expect(
          validResult,
          isA<ValidCategoryName>().having(
            (v) => v.value.value,
            'value',
            validEmoji,
          ),
        );

        final tooLongEmoji = '😀' * 51;
        final invalidResult = CategoryName.parse(tooLongEmoji);
        expect(
          invalidResult,
          isA<InvalidCategoryName>().having(
            (v) => v.error,
            'error',
            CategoryNameError.tooLong,
          ),
        );
      },
    );
  });
}
