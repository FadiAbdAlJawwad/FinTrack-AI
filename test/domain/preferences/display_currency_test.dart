import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/preferences/display_currency.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('displayCurrencyOf', () {
    test(
      'AC-01.6 #14: absent display currency reads ILS; a stored one is kept',
      () {
        expect(displayCurrencyOf(null), equals(CurrencyCode.ils));
        expect(displayCurrencyOf(CurrencyCode.usd), equals(CurrencyCode.usd));
      },
    );
  });
}
