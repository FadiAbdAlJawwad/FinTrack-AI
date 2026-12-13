import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../domain/categories/category.dart';
import '../../../../domain/wallets/wallet.dart';

/// C3: active wallets for the add sheet, from WalletStore.watchActive (archived and deleted not listed, I-13).
final activeWalletsProvider = StreamProvider.autoDispose<List<Wallet>>(
  (ref) => throw UnimplementedError('B09-12a'),
);

/// C3, I-10: non-deleted categories of one type, from CategoryStore.watchActive; store order.
final activeCategoriesProvider = StreamProvider.autoDispose
    .family<List<Category>, CategoryType>(
      (ref, type) => throw UnimplementedError('B09-12a'),
    );
