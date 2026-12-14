import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/providers/database_providers.dart';
import '../../../../domain/categories/category.dart';
import '../../../../domain/wallets/wallet.dart';

/// C3: active wallets for the add sheet, from WalletStore.watchActive (archived and deleted not listed, I-13).
final activeWalletsProvider = StreamProvider.autoDispose<List<Wallet>>((
  ref,
) async* {
  final store = await ref.watch(walletStoreProvider.future);
  yield* store.watchActive();
});

/// C3, I-10: non-deleted categories of one type, from CategoryStore.watchActive; store order.
final activeCategoriesProvider = StreamProvider.autoDispose
    .family<List<Category>, CategoryType>((ref, type) async* {
      final store = await ref.watch(categoryStoreProvider.future);
      yield* store.watchActive(type);
    });
