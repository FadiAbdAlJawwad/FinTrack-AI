import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/providers/database_providers.dart';
import '../../../../domain/wallets/wallet.dart';
// ignore: unused_import
import '../../../auth/presentation/state/auth_controller.dart';
import '../../domain/models/wallet_model.dart';

final walletControllerProvider =
    StreamNotifierProvider.autoDispose<WalletController, List<WalletModel>>(
      WalletController.new,
    );

class WalletController extends AutoDisposeStreamNotifier<List<WalletModel>> {
  @override
  Stream<List<WalletModel>> build() async* {
    final store = await ref.watch(walletStoreProvider.future);
    yield* store.watchActive().map((wallets) => wallets.map(_toModel).toList());
  }
}

WalletModel _toModel(Wallet wallet) {
  final (type, icon) = switch (wallet.kind) {
    WalletKind.cash => ('cash', 'payments'),
    WalletKind.bank => ('bank', 'account_balance'),
    WalletKind.eWallet => ('eWallet', 'account_balance_wallet'),
  };

  return WalletModel.fromJson({
    'id': wallet.id,
    'name': wallet.name.value,
    'type': type,
    'icon': icon,
    'isDefault': false,
    if (wallet.openingBalance.minor != 0)
      'openingBalanceMinor': wallet.openingBalance.minor,
    'openingBalanceCurrency': wallet.openingBalance.currency.isoCode,
  });
}
