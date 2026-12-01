import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/wallets/new_wallet_validation.dart';
import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validateNewWallet', () {
    test('AC-03.2: each empty field alone gives exactly that error', () {
      final nameEmpty = validateNewWallet(
        name: '',
        kind: WalletKind.cash,
        currency: CurrencyCode.usd,
        openingBalanceText: '10',
        activeNames: const [],
      );
      expect(
        nameEmpty,
        isA<InvalidNewWallet>().having((v) => v.errors, 'errors', {
          WalletField.name: WalletFieldError.empty,
        }),
      );

      final kindEmpty = validateNewWallet(
        name: 'Test',
        kind: null,
        currency: CurrencyCode.usd,
        openingBalanceText: '10',
        activeNames: const [],
      );
      expect(
        kindEmpty,
        isA<InvalidNewWallet>().having((v) => v.errors, 'errors', {
          WalletField.kind: WalletFieldError.empty,
        }),
      );

      final currencyEmpty = validateNewWallet(
        name: 'Test',
        kind: WalletKind.cash,
        currency: null,
        openingBalanceText: '10',
        activeNames: const [],
      );
      expect(
        currencyEmpty,
        isA<InvalidNewWallet>().having((v) => v.errors, 'errors', {
          WalletField.currency: WalletFieldError.empty,
        }),
      );

      final balanceEmpty = validateNewWallet(
        name: 'Test',
        kind: WalletKind.cash,
        currency: CurrencyCode.usd,
        openingBalanceText: '',
        activeNames: const [],
      );
      expect(
        balanceEmpty,
        isA<InvalidNewWallet>().having((v) => v.errors, 'errors', {
          WalletField.openingBalance: WalletFieldError.empty,
        }),
      );
    });

    test('AC-03.2: all four empty give four errors', () {
      final result = validateNewWallet(
        name: '',
        kind: null,
        currency: null,
        openingBalanceText: '',
        activeNames: const [],
      );
      expect(
        result,
        isA<InvalidNewWallet>().having((v) => v.errors, 'errors', {
          WalletField.name: WalletFieldError.empty,
          WalletField.kind: WalletFieldError.empty,
          WalletField.currency: WalletFieldError.empty,
          WalletField.openingBalance: WalletFieldError.empty,
        }),
      );
    });

    test('AC-03.3: JOD with 4 decimals is tooManyDecimals', () {
      final result = validateNewWallet(
        name: 'Test',
        kind: WalletKind.cash,
        currency: CurrencyCode.jod,
        openingBalanceText: '1.2345',
        activeNames: const [],
      );
      expect(
        result,
        isA<InvalidNewWallet>().having((v) => v.errors, 'errors', {
          WalletField.openingBalance: WalletFieldError.tooManyDecimals,
        }),
      );
    });

    test('AC-03.3: JOD with 3 decimals is valid', () {
      final result = validateNewWallet(
        name: 'Test',
        kind: WalletKind.cash,
        currency: CurrencyCode.jod,
        openingBalanceText: '1.234',
        activeNames: const [],
      );
      expect(
        result,
        isA<ValidNewWallet>().having(
          (v) => v.openingBalance,
          'openingBalance',
          const Money(1234, CurrencyCode.jod),
        ),
      );
    });

    test('AC-03.5: duplicate is case-insensitive and trimmed', () {
      final result1 = validateNewWallet(
        name: 'cASH ',
        kind: WalletKind.cash,
        currency: CurrencyCode.usd,
        openingBalanceText: '10',
        activeNames: const ['Cash'],
      );
      expect(
        result1,
        isA<InvalidNewWallet>().having((v) => v.errors, 'errors', {
          WalletField.name: WalletFieldError.duplicateName,
        }),
      );

      final result2 = validateNewWallet(
        name: 'cash',
        kind: WalletKind.cash,
        currency: CurrencyCode.usd,
        openingBalanceText: '10',
        activeNames: const [' Cash '],
      );
      expect(
        result2,
        isA<InvalidNewWallet>().having((v) => v.errors, 'errors', {
          WalletField.name: WalletFieldError.duplicateName,
        }),
      );
    });

    test('AC-03.5: no active wallet with the name is valid', () {
      final result = validateNewWallet(
        name: 'Cash',
        kind: WalletKind.cash,
        currency: CurrencyCode.usd,
        openingBalanceText: '10',
        activeNames: const ['Bank'],
      );
      expect(result, isA<ValidNewWallet>());
    });

    test('AC-03.6: a leading minus is negative', () {
      for (final text in ['-1', '-0', ' -5']) {
        final result = validateNewWallet(
          name: 'Test',
          kind: WalletKind.cash,
          currency: CurrencyCode.usd,
          openingBalanceText: text,
          activeNames: const [],
        );
        expect(
          result,
          isA<InvalidNewWallet>().having((v) => v.errors, 'errors', {
            WalletField.openingBalance: WalletFieldError.negative,
          }),
        );
      }
    });

    test('AC-03.6: zero is valid', () {
      final result = validateNewWallet(
        name: 'Test',
        kind: WalletKind.cash,
        currency: CurrencyCode.usd,
        openingBalanceText: '0',
        activeNames: const [],
      );
      expect(
        result,
        isA<ValidNewWallet>().having(
          (v) => v.openingBalance,
          'openingBalance',
          const Money(0, CurrencyCode.usd),
        ),
      );
    });

    test('AC-03.6: currency null with -5 reports currency empty and balance negative', () {
      final result = validateNewWallet(
        name: 'Test',
        kind: WalletKind.cash,
        currency: null,
        openingBalanceText: '-5',
        activeNames: const [],
      );
      expect(
        result,
        isA<InvalidNewWallet>().having((v) => v.errors, 'errors', {
          WalletField.currency: WalletFieldError.empty,
          WalletField.openingBalance: WalletFieldError.negative,
        }),
      );
    });

    test('AC-03.1: valid input returns trimmed name, kind and Money', () {
      final result = validateNewWallet(
        name: ' Test ',
        kind: WalletKind.cash,
        currency: CurrencyCode.ils,
        openingBalanceText: '1.50',
        activeNames: const [],
      );
      expect(
        result,
        isA<ValidNewWallet>()
            .having((v) => v.name.value, 'name.value', 'Test')
            .having((v) => v.kind, 'kind', WalletKind.cash)
            .having(
              (v) => v.openingBalance,
              'openingBalance',
              const Money(150, CurrencyCode.ils),
            ),
      );
    });

    test('AC-03.9: a name of 51 code points gives tooLong', () {
      final result = validateNewWallet(
        name: 'a' * 51,
        kind: WalletKind.cash,
        currency: CurrencyCode.usd,
        openingBalanceText: '10',
        activeNames: const [],
      );
      expect(
        result,
        isA<InvalidNewWallet>().having((v) => v.errors, 'errors', {
          WalletField.name: WalletFieldError.tooLong,
        }),
      );
    });
  });
}
