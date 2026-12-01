import '../money/currency_code.dart';
import '../money/money.dart';
import 'wallet.dart';

enum WalletField { name, kind, currency, openingBalance }

enum WalletFieldError {
  empty,
  tooLong,
  duplicateName,
  negative,
  malformed,
  tooManyDecimals,
  aboveMaximum,
}

sealed class NewWalletValidation {
  const NewWalletValidation();
}

final class ValidNewWallet extends NewWalletValidation {
  const ValidNewWallet(this.name, this.kind, this.openingBalance);

  final WalletName name;
  final WalletKind kind;
  final Money openingBalance;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValidNewWallet &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          kind == other.kind &&
          openingBalance == other.openingBalance;

  @override
  int get hashCode => Object.hash(name, kind, openingBalance);
}

final class InvalidNewWallet extends NewWalletValidation {
  const InvalidNewWallet(this.errors);

  final Map<WalletField, WalletFieldError> errors;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvalidNewWallet &&
          runtimeType == other.runtimeType &&
          _mapEquals(errors, other.errors);

  @override
  int get hashCode => Object.hashAll(errors.entries);
}

bool _mapEquals(Map a, Map b) {
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (!b.containsKey(key) || a[key] != b[key]) return false;
  }
  return true;
}

NewWalletValidation validateNewWallet({
  String? name,
  WalletKind? kind,
  CurrencyCode? currency,
  String? openingBalanceText,
  required Iterable<String> activeNames,
}) => throw UnimplementedError();
