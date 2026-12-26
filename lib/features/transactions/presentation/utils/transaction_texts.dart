import '../../../../core/format/date_text.dart';
import '../../../../core/format/money_text.dart';
import '../../../../domain/money/money.dart';
import '../../../../domain/time/local_date.dart';
import '../../../../domain/transactions/transaction.dart';
import '../../../../l10n/app_localizations.dart';
import '../state/transaction_list_state.dart';

/// Returns the amount with its currency ISO code (e.g. '1,234.500 JOD').
String moneyWithCodeText(Money money) =>
    '${formatMinor(money.minor, money.currency)} ${money.currency.isoCode}';

/// Returns signed amount with currency ISO code (e.g. '- 1,234.500 JOD', '+ 5.00 USD'); a transfer has no sign and shows the sent amount.
String transactionAmountText(Transaction tx) {
  final (sign, amount) = switch (tx) {
    Income(:final amount) => ('+ ', amount),
    Expense(:final amount) => ('- ', amount),
    Transfer(:final sent) => ('', sent),
  };
  return '$sign${moneyWithCodeText(amount)}';
}

/// Returns date formatted with month name in the UI language (e.g. '15 November 2026', '15 نوفمبر 2026').
String transactionDateText(AppLocalizations loc, LocalDate date) =>
    formatLocalDate(date, (m) => monthNameOf(loc, m));

/// P-13, C2: list and details title. Income or Expense → categoryNames[categoryId] or ''; Transfer → loc.transferListTitle(walletNames[fromWalletId] ?? loc.unknownWallet, walletNames[toWalletId] ?? loc.unknownWallet).
String transactionRowTitle(
  AppLocalizations loc,
  Transaction tx, {
  required Map<String, String> categoryNames,
  required Map<String, String> walletNames,
}) => switch (tx) {
  Income(:final categoryId) => categoryNames[categoryId] ?? '',
  Expense(:final categoryId) => categoryNames[categoryId] ?? '',
  Transfer(:final fromWalletId, :final toWalletId) => loc.transferListTitle(
    walletNames[fromWalletId] ?? loc.unknownWallet,
    walletNames[toWalletId] ?? loc.unknownWallet,
  ),
};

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
