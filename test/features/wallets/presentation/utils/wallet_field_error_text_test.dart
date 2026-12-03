import 'dart:ui';

import 'package:fin_track_ai/domain/wallets/new_wallet_validation.dart';
import 'package:fin_track_ai/features/wallets/presentation/utils/wallet_field_error_text.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));

  test('P-28: empty → walletFieldRequired', () {
    expect(
      walletFieldErrorText(loc, WalletFieldError.empty),
      equals(loc.walletFieldRequired),
    );
  });

  test('P-28: tooLong → walletNameTooLong', () {
    expect(
      walletFieldErrorText(loc, WalletFieldError.tooLong),
      equals(loc.walletNameTooLong),
    );
  });

  test('P-28: duplicateName → walletNameExists', () {
    expect(
      walletFieldErrorText(loc, WalletFieldError.duplicateName),
      equals(loc.walletNameExists),
    );
  });

  test('P-28: negative → amountNegative', () {
    expect(
      walletFieldErrorText(loc, WalletFieldError.negative),
      equals(loc.amountNegative),
    );
  });

  test('P-28: malformed → invalidAmount', () {
    expect(
      walletFieldErrorText(loc, WalletFieldError.malformed),
      equals(loc.invalidAmount),
    );
  });

  test('P-28: tooManyDecimals → amountTooManyDecimals', () {
    expect(
      walletFieldErrorText(loc, WalletFieldError.tooManyDecimals),
      equals(loc.amountTooManyDecimals),
    );
  });

  test('P-28: aboveMaximum → amountAboveMaximum', () {
    expect(
      walletFieldErrorText(loc, WalletFieldError.aboveMaximum),
      equals(loc.amountAboveMaximum),
    );
  });
}
