import '../money/currency_code.dart';
import '../money/money.dart';
import '../money/parse_money.dart';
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
  int get hashCode => Object.hashAllUnordered(
    errors.entries.map((e) => Object.hash(e.key, e.value)),
  );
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
}) {
  final errors = <WalletField, WalletFieldError>{};

  WalletName? validName;
  if (name == null) {
    errors[WalletField.name] = WalletFieldError.empty;
  } else {
    final nameResult = WalletName.parse(name);
    switch (nameResult) {
      case ValidWalletName(:final value):
        final trimmedLower = value.value.toLowerCase();
        final isDuplicate = activeNames.any(
          (active) => active.trim().toLowerCase() == trimmedLower,
        );
        if (isDuplicate) {
          errors[WalletField.name] = WalletFieldError.duplicateName;
        } else {
          validName = value;
        }
      case InvalidWalletName(:final error):
        errors[WalletField.name] = switch (error) {
          WalletNameError.empty => WalletFieldError.empty,
          WalletNameError.tooLong => WalletFieldError.tooLong,
        };
    }
  }

  if (kind == null) {
    errors[WalletField.kind] = WalletFieldError.empty;
  }

  if (currency == null) {
    errors[WalletField.currency] = WalletFieldError.empty;
  }

  Money? validMoney;
  if (openingBalanceText == null) {
    errors[WalletField.openingBalance] = WalletFieldError.empty;
  } else {
    final trimmedBalance = openingBalanceText.trim();
    if (trimmedBalance.isEmpty) {
      errors[WalletField.openingBalance] = WalletFieldError.empty;
    } else if (trimmedBalance.startsWith('-')) {
      errors[WalletField.openingBalance] = WalletFieldError.negative;
    } else if (currency != null) {
      final parseResult = parseMoney(trimmedBalance, currency);
      switch (parseResult) {
        case ParsedMoney(:final money):
          validMoney = money;
        case InvalidAmount(:final error):
          errors[WalletField.openingBalance] = switch (error) {
            AmountError.empty => WalletFieldError.empty,
            AmountError.malformed => WalletFieldError.malformed,
            AmountError.tooManyDecimals => WalletFieldError.tooManyDecimals,
            AmountError.aboveMaximum => WalletFieldError.aboveMaximum,
          };
      }
    }
  }

  if (errors.isEmpty &&
      validName != null &&
      kind != null &&
      validMoney != null) {
    return ValidNewWallet(validName, kind, validMoney);
  }

  return InvalidNewWallet(errors);
}
