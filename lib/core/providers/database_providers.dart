import 'dart:io';

import '../../data/drift/app_database.dart';
import '../../domain/persistence/unit_of_work.dart';
import '../../domain/wallets/wallet_store.dart';

import 'package:hooks_riverpod/hooks_riverpod.dart';

final appSupportDirProvider = FutureProvider<Directory>((ref) async => throw UnimplementedError());

final databaseProvider = FutureProvider<AppDatabase?>((ref) async => throw UnimplementedError());

final unitOfWorkProvider = FutureProvider<UnitOfWork>((ref) async => throw UnimplementedError());

final walletStoreProvider = FutureProvider<WalletStore>((ref) async => throw UnimplementedError());

final walletIdProvider = Provider<String Function()>((ref) {
  throw UnimplementedError();
});
