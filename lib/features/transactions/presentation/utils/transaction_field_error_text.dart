import '../../../../domain/transactions/income_expense_validation.dart';
import '../../../../l10n/app_localizations.dart';

/// AC-05.2..AC-05.6, AC-05.11, AC-05.12, P-6: user text of one field error; type empty → txTypeRequired, other empty → walletFieldRequired; notPositive → amountNotPositive; malformed → invalidAmount; tooManyDecimals → amountTooManyDecimals; aboveMaximum → amountAboveMaximum; archived → walletArchived; wrongType → categoryWrongType; inFuture → dateInFuture; tooLong → noteTooLong.
String transactionFieldErrorText(
  AppLocalizations loc,
  TransactionField field,
  TransactionFieldError error,
) => throw UnimplementedError('B09-12a');
