import '../../../../core/format/date_text.dart';
import '../../../../core/format/money_text.dart';
import '../../../../domain/time/local_date.dart';
import '../../../../domain/transactions/transaction.dart';
import '../../../../l10n/app_localizations.dart';
import '../state/transaction_list_state.dart';

/// Returns signed amount with currency ISO code (e.g. '- 1,234.500 JOD', '+ 5.00 USD').
String transactionAmountText(Transaction tx) {
  final (sign, amount) = switch (tx) {
    Income(:final amount) => ('+ ', amount),
    Expense(:final amount) => ('- ', amount),
    Transfer() => throw UnimplementedError('B10-9'),
  };
  return '$sign${formatMinor(amount.minor, amount.currency)} ${amount.currency.isoCode}';
}

/// Returns date formatted with month name in the UI language (e.g. '15 November 2026', '15 نوفمبر 2026').
String transactionDateText(AppLocalizations loc, LocalDate date) =>
    formatLocalDate(date, (m) => monthNameOf(loc, m));

/// Returns localized day group label (e.g. 'Upcoming', 'Today', 'Yesterday', 'This Month', 'Earlier').
String transactionDayGroupText(
  AppLocalizations loc,
  TransactionDayGroup group,
) => switch (group) {
  TransactionDayGroup.upcoming => loc.groupUpcoming,
  TransactionDayGroup.today => loc.groupToday,
  TransactionDayGroup.yesterday => loc.groupYesterday,
  TransactionDayGroup.thisMonth => loc.groupThisMonth,
  TransactionDayGroup.earlier => loc.groupEarlier,
};
