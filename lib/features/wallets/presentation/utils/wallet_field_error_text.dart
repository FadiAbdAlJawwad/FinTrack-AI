import '../../../../domain/wallets/new_wallet_validation.dart';
import '../../../../l10n/app_localizations.dart';

String walletFieldErrorText(AppLocalizations loc, WalletFieldError error) {
  return switch (error) {
    WalletFieldError.empty => loc.walletFieldRequired,
    WalletFieldError.tooLong => loc.walletNameTooLong,
    WalletFieldError.duplicateName => loc.walletNameExists,
    WalletFieldError.negative => loc.amountNegative,
    WalletFieldError.malformed => loc.invalidAmount,
    WalletFieldError.tooManyDecimals => loc.amountTooManyDecimals,
    WalletFieldError.aboveMaximum => loc.amountAboveMaximum,
  };
}
