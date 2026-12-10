import 'package:fin_track_ai/core/format/money_text.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  group('formatMinor', () {
    test('AC-05.9 #26: 1234.500 JOD shows 1,234.500 with Latin digits', () {
      expect(formatMinor(1234500, CurrencyCode.jod), '1,234.500');
    });

    test('OI-28 #27: Intl.defaultLocale ar does not change the digits', () {
      final originalLocale = Intl.defaultLocale;
      addTearDown(() => Intl.defaultLocale = originalLocale);

      Intl.defaultLocale = 'ar';
      expect(formatMinor(1234500, CurrencyCode.jod), '1,234.500');

      Intl.defaultLocale = 'ar_EG';
      expect(formatMinor(1234500, CurrencyCode.jod), '1,234.500');
    });

    test('BR-30 #28: grouping and fraction digits follow the currency', () {
      expect(formatMinor(0, CurrencyCode.usd), '0.00');
      expect(formatMinor(5, CurrencyCode.usd), '0.05');
      expect(formatMinor(999, CurrencyCode.ils), '9.99');
      expect(formatMinor(1, CurrencyCode.jod), '0.001');
      expect(formatMinor(100000, CurrencyCode.usd), '1,000.00');
      expect(formatMinor(100000000, CurrencyCode.usd), '1,000,000.00');
      expect(formatMinor(99999, CurrencyCode.usd), '999.99');
    });

    test('BR-30 #29: negative values keep the sign before the digits', () {
      expect(formatMinor(-123456, CurrencyCode.usd), '-1,234.56');
      expect(formatMinor(-5, CurrencyCode.usd), '-0.05');
      expect(formatMinor(-1, CurrencyCode.jod), '-0.001');
    });

    test(
      'OI-4 #30: BigInt values beyond int display range and the stored maximum',
      () {
        expect(
          formatBigMinor(BigInt.parse('123456789012345678'), CurrencyCode.usd),
          '1,234,567,890,123,456.78',
        );
        expect(
          formatMinor(maxMinorUnits, CurrencyCode.ils),
          '10,000,000,000.00',
        );
        expect(
          formatBigMinor(BigInt.from(1234500), CurrencyCode.jod),
          formatMinor(1234500, CurrencyCode.jod),
        );
      },
    );
  });
}
