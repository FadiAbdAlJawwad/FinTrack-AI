import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/money/parse_money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseMoney input (B09-2)', () {
    test('AC-05.8 #8: Arabic-Indic digits and the Arabic decimal separator are accepted', () {
      expect(
        parseMoney(
          '\u0661\u0662\u0665\u066b\u0665', // ١٢٥٫٥
          CurrencyCode.ils,
        ),
        equals(const ParsedMoney(Money(12550, CurrencyCode.ils))),
      );
    });

    test(
      'AC-05.8 #9: extended Arabic-Indic digits and mixed digits are accepted',
      () {
        expect(
          parseMoney(
            '\u06f1\u06f2\u06f5\u066b\u06f5', // ۱۲۵٫۵
            CurrencyCode.ils,
          ),
          equals(const ParsedMoney(Money(12550, CurrencyCode.ils))),
        );
        expect(
          parseMoney(
            '1\u06625.5', // 1٢5.5
            CurrencyCode.ils,
          ),
          equals(const ParsedMoney(Money(12550, CurrencyCode.ils))),
        );
      },
    );

    test('R3 #10: grouping separators are malformed', () {
      expect(
        parseMoney('1,234.50', CurrencyCode.ils),
        equals(const InvalidAmount(AmountError.malformed)),
      );
      expect(
        parseMoney(
          '\u0661\u066c\u0662\u0663\u0664\u066b\u0665\u0660', // ١٬٢٣٤٫٥٠
          CurrencyCode.ils,
        ),
        equals(const InvalidAmount(AmountError.malformed)),
      );
      expect(
        parseMoney(
          '1\u066c234', // 1٬234
          CurrencyCode.ils,
        ),
        equals(const InvalidAmount(AmountError.malformed)),
      );
    });

    test('AC-05.4 #11: decimals are counted after normalization', () {
      expect(
        parseMoney(
          '\u0661\u066b\u0662\u0663\u0664', // ١٫٢٣٤
          CurrencyCode.ils,
        ),
        equals(const InvalidAmount(AmountError.tooManyDecimals)),
      );
      expect(
        parseMoney(
          '\u0661\u066b\u0662\u0663\u0664', // ١٫٢٣٤
          CurrencyCode.jod,
        ),
        equals(const ParsedMoney(Money(1234, CurrencyCode.jod))),
      );
    });

    test('AC-05.12 #12: 10^12 minor units is the maximum at entry, in every currency and digit set', () {
      expect(
        parseMoney('10000000000.00', CurrencyCode.usd),
        equals(const ParsedMoney(Money(1000000000000, CurrencyCode.usd))),
      );
      expect(
        parseMoney('10000000000.01', CurrencyCode.usd),
        equals(const InvalidAmount(AmountError.aboveMaximum)),
      );
      expect(
        parseMoney('1000000000.000', CurrencyCode.jod),
        equals(const ParsedMoney(Money(1000000000000, CurrencyCode.jod))),
      );
      expect(
        parseMoney('1000000000.001', CurrencyCode.jod),
        equals(const InvalidAmount(AmountError.aboveMaximum)),
      );
      expect(
        parseMoney(
          '\u0661\u0660\u0660\u0660\u0660\u0660\u0660\u0660\u0660\u0660\u0660\u066b\u0660\u0660', // ١٠٠٠٠٠٠٠٠٠٠٫٠٠
          CurrencyCode.ils,
        ),
        equals(const ParsedMoney(Money(1000000000000, CurrencyCode.ils))),
      );
      expect(
        parseMoney(
          '\u0661\u0660\u0660\u0660\u0660\u0660\u0660\u0660\u0660\u0660\u0660\u066b\u0660\u0661', // ١٠٠٠٠٠٠٠٠٠٠٫٠١
          CurrencyCode.ils,
        ),
        equals(const InvalidAmount(AmountError.aboveMaximum)),
      );
    });

    test('OI-27 KR-2 #13: raw input longer than 32 characters is malformed, counted before trimming', () {
      expect(
        parseMoney('${'0' * 28}1.00', CurrencyCode.ils),
        equals(const ParsedMoney(Money(100, CurrencyCode.ils))),
      );
      expect(
        parseMoney('${'0' * 29}1.00', CurrencyCode.ils),
        equals(const InvalidAmount(AmountError.malformed)),
      );
      expect(
        parseMoney(' ${'0' * 27}1.00 ', CurrencyCode.ils),
        equals(const InvalidAmount(AmountError.malformed)),
      );
    });
  });
}
