import 'package:fin_track_ai/features/currency/domain/models/app_currency.dart';
import 'package:fin_track_ai/features/currency/presentation/utils/money_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  group('formatMoney', () {
    test('OI-28 #33: the symbol comes first, then the core digits', () {
      expect(formatMoney(123450, AppCurrency.usd), r'$1,234.50');
      expect(formatMoney(1234500, AppCurrency.jod), 'JD1,234.500');
      expect(formatMoney(500, AppCurrency.ils), '₪5.00');
      expect(formatMoney(0, AppCurrency.usd), r'$0.00');
      expect(formatMoney(-123456, AppCurrency.usd), r'-$1,234.56');
      expect(formatMoney(-1, AppCurrency.jod), '-JD0.001');
    });

    test('OI-28 #34: Intl.defaultLocale ar does not change the text', () {
      final originalLocale = Intl.defaultLocale;
      addTearDown(() => Intl.defaultLocale = originalLocale);

      Intl.defaultLocale = 'ar';
      expect(formatMoney(1234500, AppCurrency.jod), 'JD1,234.500');
      expect(formatMoney(-123456, AppCurrency.usd), r'-$1,234.56');

      Intl.defaultLocale = 'ar_EG';
      expect(formatMoney(1234500, AppCurrency.jod), 'JD1,234.500');
      expect(formatMoney(-123456, AppCurrency.usd), r'-$1,234.56');
    });
  });
}
