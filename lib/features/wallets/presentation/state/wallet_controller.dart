import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/error/wallet_exception.dart';
import '../../../auth/presentation/state/auth_controller.dart';
import '../../data/repositories/firestore_wallet_repository.dart';
import '../../domain/models/wallet_model.dart';

final walletControllerProvider =
    StreamNotifierProvider.autoDispose<WalletController, List<WalletModel>>(
      WalletController.new,
    );

class WalletController extends AutoDisposeStreamNotifier<List<WalletModel>> {
  @override
  Stream<List<WalletModel>> build() async* {
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      throw WalletException(WalletErrorType.notAuthenticated);
    }

    yield* ref.watch(walletRepositoryProvider).getWalletsStream();
  }

  Future<void> addWallet(WalletModel wallet) async {
    try {
      await ref.read(walletRepositoryProvider).addWallet(wallet);
    } catch (e, st) {
      Error.throwWithStackTrace(translateWalletError(e), st);
    }
  }

  Future<void> updateWallet(WalletModel wallet) async {
    if (wallet.id == null) {
      throw WalletException(WalletErrorType.invalidData);
    }
    try {
      await ref.read(walletRepositoryProvider).upsertWallet(wallet.id!, wallet);
    } catch (e, st) {
      Error.throwWithStackTrace(translateWalletError(e), st);
    }
  }

  Future<void> deleteWallet(String id) async {
    try {
      await ref.read(walletRepositoryProvider).deleteWallet(id);
    } catch (e, st) {
      Error.throwWithStackTrace(translateWalletError(e), st);
    }
  }
}
