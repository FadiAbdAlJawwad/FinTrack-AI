import '../../../../domain/transactions/income_expense_validation.dart';
import '../../../../l10n/app_localizations.dart';

/// AC-05.2..AC-05.6, AC-05.11, AC-05.12, P-6: user text of one field error; type empty → txTypeRequired, other empty → walletFieldRequired; notPositive → amountNotPositive; malformed → invalidAmount; tooManyDecimals → amountTooManyDecimals; aboveMaximum → amountAboveMaximum; archived → walletArchived; wrongType → categoryWrongType; inFuture → dateInFuture; tooLong → noteTooLong; sameAsSource → transferSameWallet (AC-06.6); toWallet, amountReceived and fee reuse the texts above (P-8).
String transactionFieldErrorText(
  AppLocalizations loc,
  TransactionField field,
  TransactionFieldError error,
) => switch (error) {
  TransactionFieldError.empty =>
    field == TransactionField.type
        ? loc.txTypeRequired
        : loc.walletFieldRequired,
  TransactionFieldError.notPositive => loc.amountNotPositive,
  TransactionFieldError.malformed => loc.invalidAmount,
  TransactionFieldError.tooManyDecimals => loc.amountTooManyDecimals,
  TransactionFieldError.aboveMaximum => loc.amountAboveMaximum,
  TransactionFieldError.archived => loc.walletArchived,
  TransactionFieldError.wrongType => loc.categoryWrongType,
  TransactionFieldError.inFuture => loc.dateInFuture,
  TransactionFieldError.tooLong => loc.noteTooLong,
  TransactionFieldError.sameAsSource => throw UnimplementedError('B10-7'),
};
