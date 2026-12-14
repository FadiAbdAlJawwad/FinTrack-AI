import '../../../currency/domain/models/app_currency.dart';
import '../../../transactions/domain/usecases/calculate_totals_usecase.dart';
import '../../../transactions/domain/usecases/convert_totals_usecase.dart';
import '../models/wallet_model.dart';
import '../models/wallets_overview.dart';

/// Builds a [WalletsOverview] from [wallets] and their per-wallet balances in [balancesMinor].
///
/// Wallet balances are R-01 from TransactionStore, all time.
/// Conversion to the display currency stays legacy until B-12/B-13 (OI-31).
WalletsOverview buildWalletsOverview({
  required List<WalletModel> wallets,
  required Map<String, int> balancesMinor,
  required AppCurrency target,
  required double Function(AppCurrency from, AppCurrency to) rateBetween,
}) {
  final sortedWallets = List<WalletModel>.of(wallets);
  sortedWallets.sort((a, b) {
    if (a.isDefault && !b.isDefault) return -1;
    if (!a.isDefault && b.isDefault) return 1;
    final nameCompare = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    if (nameCompare != 0) return nameCompare;
    return (a.id ?? '').compareTo(b.id ?? '');
  });

  final walletBalances = <WalletBalance>[];
  int? totalMinor = 0;
  bool totalHasNull = false;

  for (final wallet in sortedWallets) {
    final minor = wallet.id != null
        ? (balancesMinor[wallet.id!] ?? wallet.openingBalanceMinor ?? 0)
        : (wallet.openingBalanceMinor ?? 0);

    final currency = wallet.openingBalanceCurrency;
    final walletCurrency = currency;
    final walletCurrencyBalanceMinor = currency == null ? null : minor;

    int? balanceMinor;
    if (currency == null) {
      balanceMinor = minor;
    } else {
      final totals = {
        currency: CurrencyTotals(
          incomeMinor: minor > 0 ? minor : 0,
          expenseMinor: minor < 0 ? -minor : 0,
        ),
      };
      final converted = convertTotals(totals, target, rateBetween);
      if (converted.incomeMinor != null && converted.expenseMinor != null) {
        balanceMinor = converted.incomeMinor! - converted.expenseMinor!;
      }
    }

    walletBalances.add(
      WalletBalance(
        wallet: wallet,
        balanceMinor: balanceMinor,
        walletCurrency: walletCurrency,
        walletCurrencyBalanceMinor: walletCurrencyBalanceMinor,
      ),
    );

    if (balanceMinor == null) {
      totalHasNull = true;
    } else if (!totalHasNull && totalMinor != null) {
      totalMinor += balanceMinor;
    }
  }

  return WalletsOverview(
    currency: target,
    wallets: walletBalances,
    unassignedMinor: 0,
    hasUnassigned: false,
    totalMinor: totalHasNull ? null : totalMinor,
  );
}
