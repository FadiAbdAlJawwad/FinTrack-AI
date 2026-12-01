import '../money/money.dart';
import '../time/local_date.dart';

enum WalletKind { cash, eWallet, bank }

enum WalletStatus { active, archived }

enum WalletNameError { empty, tooLong }

sealed class WalletNameResult {
  const WalletNameResult();
}

final class ValidWalletName extends WalletNameResult {
  const ValidWalletName(this.value);

  final WalletName value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValidWalletName &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class InvalidWalletName extends WalletNameResult {
  const InvalidWalletName(this.error);

  final WalletNameError error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvalidWalletName &&
          runtimeType == other.runtimeType &&
          error == other.error;

  @override
  int get hashCode => error.hashCode;
}

final class WalletName {
  const WalletName._(this.value);

  final String value;
  static const maxCodePoints = 50;

  static WalletNameResult parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const InvalidWalletName(WalletNameError.empty);
    }
    if (trimmed.runes.length > maxCodePoints) {
      return const InvalidWalletName(WalletNameError.tooLong);
    }
    return ValidWalletName(WalletName._(trimmed));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WalletName &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class Wallet {
  const Wallet({
    required this.id,
    required this.name,
    required this.kind,
    required this.openingBalance,
    required this.status,
    required this.createdOn,
    required this.hasTransactions,
  });

  final String id;
  final WalletName name;
  final WalletKind kind;
  final Money openingBalance;
  final WalletStatus status;
  final LocalDate createdOn;
  final bool hasTransactions;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Wallet &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          kind == other.kind &&
          openingBalance == other.openingBalance &&
          status == other.status &&
          createdOn == other.createdOn &&
          hasTransactions == other.hasTransactions;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    kind,
    openingBalance,
    status,
    createdOn,
    hasTransactions,
  );
}
