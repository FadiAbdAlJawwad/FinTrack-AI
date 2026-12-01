import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WalletName.parse', () {
    test('AC-03.9: 50 code points are valid', () {
      final input = 'a' * 50;
      final result = WalletName.parse(input);
      expect(
        result,
        isA<ValidWalletName>().having((v) => v.value.value, 'value', input),
      );
    });

    test('AC-03.9: 51 code points are tooLong', () {
      final input = 'a' * 51;
      final result = WalletName.parse(input);
      expect(
        result,
        isA<InvalidWalletName>().having(
          (v) => v.error,
          'error',
          WalletNameError.tooLong,
        ),
      );
    });

    test('AC-03.9: 49 letters plus one emoji (50 code points) are valid', () {
      final input = '${'a' * 49}😀';
      final result = WalletName.parse(input);
      expect(
        result,
        isA<ValidWalletName>().having((v) => v.value.value, 'value', input),
      );
    });

    test('AC-03.9: 50 Arabic letters are valid', () {
      final input = 'ب' * 50;
      final result = WalletName.parse(input);
      expect(
        result,
        isA<ValidWalletName>().having((v) => v.value.value, 'value', input),
      );
    });

    test('AC-03.9: surrounding spaces are trimmed before counting', () {
      final input = '  ${'a' * 50}  ';
      final result = WalletName.parse(input);
      expect(
        result,
        isA<ValidWalletName>().having((v) => v.value.value, 'value', 'a' * 50),
      );
    });

    test('AC-03.2: empty, blank and NBSP names are empty', () {
      for (final input in ['', '   ', '\u00A0']) {
        final result = WalletName.parse(input);
        expect(
          result,
          isA<InvalidWalletName>().having(
            (v) => v.error,
            'error',
            WalletNameError.empty,
          ),
        );
      }
    });
  });
}
