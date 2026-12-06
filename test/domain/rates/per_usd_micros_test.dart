import 'package:fin_track_ai/domain/rates/per_usd_micros.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('I-21 value > 0 and <= maxPerUsdMicros (rate 0, negative, and > maxPerUsdMicros rejected)', () {
    expect(() => PerUsdMicros(0), throwsArgumentError);
    expect(() => PerUsdMicros(-1), throwsArgumentError);
    expect(PerUsdMicros(maxPerUsdMicros).value, equals(maxPerUsdMicros));
    expect(() => PerUsdMicros(maxPerUsdMicros + 1), throwsArgumentError);

    expect(
      PerUsdMicros.parse('0'),
      equals(const InvalidRate(RateError.nonPositive)),
    );
    expect(
      PerUsdMicros.parse('-1.5'),
      equals(const InvalidRate(RateError.nonPositive)),
    );
  });

  test(
    'ADR-0007 text parse half-up at 7th decimal ("3.7123455" -> 3712346)',
    () {
      expect(
        PerUsdMicros.parse('3.7123455'),
        equals(ParsedRate(PerUsdMicros(3712346))),
      );
      expect(
        PerUsdMicros.parse('3.7123454'),
        equals(ParsedRate(PerUsdMicros(3712345))),
      );
      expect(
        PerUsdMicros.parse('1.000000'),
        equals(ParsedRate(PerUsdMicros(1000000))),
      );
    },
  );

  test('ADR-0009 text with more than 9 integer digits rejected (tooManyIntegerDigits)', () {
    expect(
      PerUsdMicros.parse('12345678901234.0'),
      equals(const InvalidRate(RateError.tooManyIntegerDigits)),
    );
  });

  test('ADR-0007 no floating point precision loss (parse of "0.1", "0.2", "0.3" exact)', () {
    expect(PerUsdMicros.parse('0.1'), equals(ParsedRate(PerUsdMicros(100000))));
    expect(PerUsdMicros.parse('0.2'), equals(ParsedRate(PerUsdMicros(200000))));
    expect(PerUsdMicros.parse('0.3'), equals(ParsedRate(PerUsdMicros(300000))));
  });

  test('ADR-0009 parse "1000000" returns maxPerUsdMicros', () {
    expect(
      PerUsdMicros.parse('1000000'),
      equals(ParsedRate(PerUsdMicros(1000000000000))),
    );
  });

  test('ADR-0009 parse "999999.9999995" rounds up to maxPerUsdMicros', () {
    expect(
      PerUsdMicros.parse('999999.9999995'),
      equals(ParsedRate(PerUsdMicros(1000000000000))),
    );
  });

  test('ADR-0009 parse "1000000.0000005" rounds up above maxPerUsdMicros (outOfRange)', () {
    expect(
      PerUsdMicros.parse('1000000.0000005'),
      equals(const InvalidRate(RateError.outOfRange)),
    );
  });

  test('ADR-0009 parse "1000000.000001" returns outOfRange', () {
    expect(
      PerUsdMicros.parse('1000000.000001'),
      equals(const InvalidRate(RateError.outOfRange)),
    );
  });

  test('ADR-0009 parse "999999999" returns outOfRange', () {
    expect(
      PerUsdMicros.parse('999999999'),
      equals(const InvalidRate(RateError.outOfRange)),
    );
  });

  test('ADR-0009 parse "1234567890" returns tooManyIntegerDigits', () {
    expect(
      PerUsdMicros.parse('1234567890'),
      equals(const InvalidRate(RateError.tooManyIntegerDigits)),
    );
  });

  test('ADR-0009 parse "0000000001" with leading zeros returns 1000000', () {
    expect(
      PerUsdMicros.parse('0000000001'),
      equals(ParsedRate(PerUsdMicros(1000000))),
    );
  });

  test('ADR-0009 parse "0.0000005" rounds up to 1', () {
    expect(
      PerUsdMicros.parse('0.0000005'),
      equals(ParsedRate(PerUsdMicros(1))),
    );
  });

  test('ADR-0009 parse "0.00000049999" rounds down to 0 (nonPositive)', () {
    expect(
      PerUsdMicros.parse('0.00000049999'),
      equals(const InvalidRate(RateError.nonPositive)),
    );
  });

  test('ADR-0009 parse "0.0000004" rounds down to 0 (nonPositive)', () {
    expect(
      PerUsdMicros.parse('0.0000004'),
      equals(const InvalidRate(RateError.nonPositive)),
    );
  });

  test('ADR-0007 parse "1.0000004999" rounds down to 1000000', () {
    expect(
      PerUsdMicros.parse('1.0000004999'),
      equals(ParsedRate(PerUsdMicros(1000000))),
    );
  });

  test('I-28 PerUsdMicros.parse rejects single dot as malformed', () {
    expect(
      PerUsdMicros.parse('.'),
      equals(const InvalidRate(RateError.malformed)),
    );
  });

  group('I-28 rate text', () {
    test('I-28 #1 surrounding spaces are trimmed (" 1.5 " -> 1500000)', () {
      expect(
        PerUsdMicros.parse(' 1.5 '),
        equals(ParsedRate(PerUsdMicros(1500000))),
      );
    });

    test('I-28 #2 tab and newline are trimmed', () {
      expect(
        PerUsdMicros.parse('\t1.5\n'),
        equals(ParsedRate(PerUsdMicros(1500000))),
      );
    });

    test('I-28 #3 Unicode whitespace U+00A0 is trimmed', () {
      expect(
        PerUsdMicros.parse('\u00A01.5'),
        equals(ParsedRate(PerUsdMicros(1500000))),
      );
    });

    test('I-28 #4 empty text is empty', () {
      expect(
        PerUsdMicros.parse(''),
        equals(const InvalidRate(RateError.empty)),
      );
    });

    test('I-28 #5 whitespace-only text is empty', () {
      expect(
        PerUsdMicros.parse('   '),
        equals(const InvalidRate(RateError.empty)),
      );
    });

    test('I-28 #6 ".5" parses as 0.5', () {
      expect(
        PerUsdMicros.parse('.5'),
        equals(ParsedRate(PerUsdMicros(500000))),
      );
    });

    test('I-28 #7 "1." parses as 1', () {
      expect(
        PerUsdMicros.parse('1.'),
        equals(ParsedRate(PerUsdMicros(1000000))),
      );
    });

    test('I-28 #8 "-1" is nonPositive', () {
      expect(
        PerUsdMicros.parse('-1'),
        equals(const InvalidRate(RateError.nonPositive)),
      );
    });

    test('I-28 #9 "-0" is nonPositive', () {
      expect(
        PerUsdMicros.parse('-0'),
        equals(const InvalidRate(RateError.nonPositive)),
      );
    });

    test('I-28 #10 "-.5" is nonPositive', () {
      expect(
        PerUsdMicros.parse('-.5'),
        equals(const InvalidRate(RateError.nonPositive)),
      );
    });

    test('I-28 #11 "-" alone is malformed', () {
      expect(
        PerUsdMicros.parse('-'),
        equals(const InvalidRate(RateError.malformed)),
      );
    });

    test('I-28 #12 "-." is malformed', () {
      expect(
        PerUsdMicros.parse('-.'),
        equals(const InvalidRate(RateError.malformed)),
      );
    });

    test('I-28 #13 "- 1" (inner space) is malformed', () {
      expect(
        PerUsdMicros.parse('- 1'),
        equals(const InvalidRate(RateError.malformed)),
      );
    });

    test('I-28 #14 "+1" is malformed', () {
      expect(
        PerUsdMicros.parse('+1'),
        equals(const InvalidRate(RateError.malformed)),
      );
    });

    test('I-28 #15 exponent form "1e-7" is malformed', () {
      expect(
        PerUsdMicros.parse('1e-7'),
        equals(const InvalidRate(RateError.malformed)),
      );
    });

    test('I-28 #16 hex "0x10" is malformed', () {
      expect(
        PerUsdMicros.parse('0x10'),
        equals(const InvalidRate(RateError.malformed)),
      );
    });

    test('I-28 #17 inner whitespace "1 .5" is malformed', () {
      expect(
        PerUsdMicros.parse('1 .5'),
        equals(const InvalidRate(RateError.malformed)),
      );
    });

    test('I-28 #18 comma "1,5" is malformed', () {
      expect(
        PerUsdMicros.parse('1,5'),
        equals(const InvalidRate(RateError.malformed)),
      );
    });

    test('I-28 #19 Arabic-Indic digit U+0661 is malformed', () {
      expect(
        PerUsdMicros.parse('\u0661'),
        equals(const InvalidRate(RateError.malformed)),
      );
    });

    test('I-28 #20 32-character text is accepted (cap boundary)', () {
      final text = '1.${'0' * 30}';
      expect(text.length, equals(32));
      expect(
        PerUsdMicros.parse(text),
        equals(ParsedRate(PerUsdMicros(1000000))),
      );
    });

    test('I-28 #26 33-character text is malformed (cap)', () {
      final text = '1.${'0' * 31}';
      expect(text.length, equals(33));
      expect(
        PerUsdMicros.parse(text),
        equals(const InvalidRate(RateError.malformed)),
      );
    });
  });

  group('I-28 validate (ADR-0009 bounds)', () {
    test('I-28 #21 validate(0) is RejectedRate(nonPositive)', () {
      expect(
        PerUsdMicros.validate(0),
        equals(const RejectedRate(RateBoundError.nonPositive)),
      );
    });

    test('I-28 #22 validate(-1) is RejectedRate(nonPositive)', () {
      expect(
        PerUsdMicros.validate(-1),
        equals(const RejectedRate(RateBoundError.nonPositive)),
      );
    });

    test('I-28 #23 validate(1) is ValidatedRate', () {
      expect(PerUsdMicros.validate(1), equals(ValidatedRate(PerUsdMicros(1))));
    });

    test('I-28 #24 validate(maxPerUsdMicros) is ValidatedRate', () {
      expect(
        PerUsdMicros.validate(maxPerUsdMicros),
        equals(ValidatedRate(PerUsdMicros(maxPerUsdMicros))),
      );
    });

    test(
      'I-28 #25 validate(maxPerUsdMicros + 1) is RejectedRate(outOfRange)',
      () {
        expect(
          PerUsdMicros.validate(maxPerUsdMicros + 1),
          equals(const RejectedRate(RateBoundError.outOfRange)),
        );
      },
    );
  });
}
