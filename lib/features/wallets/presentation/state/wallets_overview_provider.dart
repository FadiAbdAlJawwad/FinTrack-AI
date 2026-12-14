import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/providers/database_providers.dart';
import '../../../currency/data/services/exchange_rate_service.dart';
import '../../../currency/domain/models/app_currency.dart';
import '../../../currency/presentation/state/currency_controller.dart';
import '../../domain/models/wallets_overview.dart';
import '../../domain/usecases/build_wallets_overview_usecase.dart';
import 'wallet_controller.dart';

final walletBalancesProvider = StreamProvider.autoDispose<Map<String, int>>((
  ref,
) async* {
  final wallets = await ref.watch(walletControllerProvider.future);
  final store = await ref.watch(transactionStoreProvider.future);
  yield* store.watchAll().asyncMap(
    (_) async => {
      for (final w in wallets)
        if (w.id != null) w.id!: (await store.balanceOf(w.id!)).minor,
    },
  );
});

final walletsOverviewProvider =
    Provider.autoDispose<AsyncValue<WalletsOverview>>((ref) {
      final walletBalancesAsync = ref.watch(walletBalancesProvider);
      final walletsAsync = ref.watch(walletControllerProvider);

      final appCurrency = appCurrencyFromCode(
        ref.watch(currencyControllerProvider).valueOrNull ?? 'USD',
      );

      // Watched only to recompute once rates finish loading.
      ref.watch(exchangeRatesBootstrapProvider);
      final rateService = ref.watch(exchangeRateServiceProvider);

      if (walletBalancesAsync is AsyncError) {
        return AsyncError(
          walletBalancesAsync.error!,
          walletBalancesAsync.stackTrace!,
        );
      }
      if (walletsAsync is AsyncError) {
        return AsyncError(walletsAsync.error!, walletsAsync.stackTrace!);
      }

      if (!walletBalancesAsync.hasValue || !walletsAsync.hasValue) {
        return const AsyncLoading();
      }

      final balancesMinor = walletBalancesAsync.requireValue;
      final wallets = walletsAsync.requireValue;

      final overview = buildWalletsOverview(
        wallets: wallets,
        balancesMinor: balancesMinor,
        target: appCurrency,
        rateBetween: (from, to) => rateService.rateBetween(from.code, to.code),
      );

      return AsyncData(overview);
    });
