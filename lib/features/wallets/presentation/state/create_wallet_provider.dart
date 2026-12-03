import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/providers/clock_provider.dart';
import '../../../../core/providers/database_providers.dart';
import '../../domain/usecases/create_wallet_usecase.dart';

final createWalletUseCaseProvider =
    FutureProvider.autoDispose<CreateWalletUseCase>((ref) async {
      final uow = await ref.watch(unitOfWorkProvider.future);
      final store = await ref.watch(walletStoreProvider.future);
      final clock = ref.watch(domainClockProvider);
      final newId = ref.watch(walletIdProvider);

      return CreateWalletUseCase(uow, store, clock, newId);
    });
