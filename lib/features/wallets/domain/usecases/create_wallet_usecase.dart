import '../../../../domain/money/currency_code.dart';
import '../../../../domain/persistence/unit_of_work.dart';
import '../../../../domain/time/clock.dart';
import '../../../../domain/wallets/new_wallet_validation.dart';
import '../../../../domain/wallets/wallet.dart';
import '../../../../domain/wallets/wallet_store.dart';

sealed class CreateWalletResult {
  const CreateWalletResult();
}

final class WalletCreated extends CreateWalletResult {
  const WalletCreated(this.id);

  final String id;
}

final class WalletRejected extends CreateWalletResult {
  const WalletRejected(this.errors);

  final Map<WalletField, WalletFieldError> errors;
}

final class CreateWalletUseCase {
  CreateWalletUseCase(this._uow, this._store, this._clock, this._newId);

  final UnitOfWork _uow;
  final WalletStore _store;
  final Clock _clock;
  final String Function() _newId;

  Future<CreateWalletResult> call({
    String? name,
    WalletKind? kind,
    CurrencyCode? currency,
    String? openingBalanceText,
  }) {
    return _uow.run(() async {
      final names = await _store.activeNames();
      final validation = validateNewWallet(
        name: name,
        kind: kind,
        currency: currency,
        openingBalanceText: openingBalanceText,
        activeNames: names,
      );
      switch (validation) {
        case InvalidNewWallet(:final errors):
          return WalletRejected(errors);
        case ValidNewWallet v:
          final id = _newId();
          await _store.create(
            Wallet(
              id: id,
              name: v.name,
              kind: v.kind,
              openingBalance: v.openingBalance,
              status: WalletStatus.active,
              createdOn: _clock.localToday(),
              hasTransactions: false,
            ),
          );
          return WalletCreated(id);
      }
    });
  }
}
