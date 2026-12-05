import '../../../currency/domain/models/app_currency.dart';
import 'wallet_model.dart';

class WalletBalance {
  const WalletBalance({
    required this.wallet,
    required this.balanceMinor,
    this.walletCurrency,
    this.walletCurrencyBalanceMinor,
  });

  final WalletModel wallet;
  final int? balanceMinor;

  /// Wallet currency (P-29); null when the wallet has no openingBalanceCurrency (D14).
  final AppCurrency? walletCurrency;

  /// Opening + income - expense in the wallet currency, no conversion (P-29).
  /// Null when walletCurrency is null (D14) or any of the wallet's transactions is in another currency (D13, I-03).
  final int? walletCurrencyBalanceMinor;
}

class WalletsOverview {
  const WalletsOverview({
    required this.currency,
    required this.wallets,
    required this.unassignedMinor,
    required this.hasUnassigned,
    required this.totalMinor,
  });

  final AppCurrency currency;
  final List<WalletBalance> wallets;
  final int? unassignedMinor;
  final bool hasUnassigned;
  final int? totalMinor;
}
