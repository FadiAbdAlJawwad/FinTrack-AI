import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../domain/usecases/create_wallet_usecase.dart';

final createWalletUseCaseProvider =
    FutureProvider.autoDispose<CreateWalletUseCase>(
      (ref) => throw UnimplementedError(),
    );
