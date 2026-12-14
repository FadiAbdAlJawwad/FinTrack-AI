import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/drift/app_database.dart';
import '../../data/drift/categories_writer.dart';
import '../../data/drift/database_factory.dart';
import '../../data/drift/drift_category_store.dart';
import '../../data/drift/drift_transaction_store.dart';
import '../../data/drift/drift_unit_of_work.dart';
import '../../data/drift/drift_wallet_store.dart';
import '../../data/drift/transactions_writer.dart';
import '../../data/drift/wallets_writer.dart';
import '../../domain/categories/category_store.dart';
import '../../domain/persistence/unit_of_work.dart';
import '../../domain/transactions/transaction_store.dart';
import '../../domain/wallets/wallet_store.dart';
import 'clock_provider.dart';
import 'firebase_providers.dart';

final appSupportDirProvider = FutureProvider<Directory>((ref) async {
  return getApplicationSupportDirectory();
});

final _pendingCloses = <String, Future<void>>{};

void _closeLater(String path, AppDatabase db) {
  late final Future<void> closeFuture;
  closeFuture = db
      .close()
      .catchError((Object e) {
        debugPrint('[Database] close failed: ${e.runtimeType}');
      })
      .whenComplete(() {
        if (_pendingCloses[path] == closeFuture) {
          _pendingCloses.remove(path);
        }
      });
  _pendingCloses[path] = closeFuture;
}

final databaseProvider = FutureProvider<AppDatabase?>((ref) async {
  if (ref.read(authStateChangesProvider).isLoading) {
    await ref.read(authStateChangesProvider.future);
  }
  final uid = ref.watch(
    authStateChangesProvider.select((s) => s.valueOrNull?.uid),
  );
  if (uid == null) {
    return null;
  }

  final dir = await ref.read(appSupportDirProvider.future);
  final path = '${dir.path}${Platform.pathSeparator}fintrack_$uid.sqlite';

  final pendingClose = _pendingCloses[path];
  if (pendingClose != null) {
    await pendingClose;
  }

  final db = openFile(File(path));
  ref.onDispose(() {
    _closeLater(path, db);
  });
  await db.customSelect('SELECT 1').get();

  return db;
});

final unitOfWorkProvider = FutureProvider<UnitOfWork>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  if (db == null) {
    throw StateError('No signed-in user');
  }
  return DriftUnitOfWork(db);
});

final walletStoreProvider = FutureProvider<WalletStore>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  if (db == null) {
    throw StateError('No signed-in user');
  }
  return DriftWalletStore(db, WalletsWriter(db, ref.watch(clockProvider)));
});

/// P-12: same lifetime as databaseProvider (per uid).
final categoryStoreProvider = FutureProvider<CategoryStore>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  if (db == null) {
    throw StateError('No signed-in user');
  }
  return DriftCategoryStore(db, CategoriesWriter(db, ref.watch(clockProvider)));
});

/// P-10, ADR-0001: same lifetime as databaseProvider (per uid). Builds DriftTransactionStore with its own TransactionsWriter(db, clockProvider);
/// no writer provider is exposed (features use the TransactionStore port only). Signed out → StateError('No signed-in user').
final transactionStoreProvider = FutureProvider<TransactionStore>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  if (db == null) {
    throw StateError('No signed-in user');
  }
  return DriftTransactionStore(
    db,
    TransactionsWriter(db, ref.watch(clockProvider)),
  );
});

final walletIdProvider = Provider<String Function()>((ref) {
  final random = Random.secure();
  const chars =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  return () {
    return String.fromCharCodes(
      Iterable.generate(
        20,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  };
});

/// D11, F6: id of a new custom category; same shape as walletIdProvider (20 chars, Random.secure).
final categoryIdProvider = Provider<String Function()>((ref) {
  final random = Random.secure();
  const chars =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  return () {
    return String.fromCharCodes(
      Iterable.generate(
        20,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  };
});

/// P-10: id of a new income or expense; same shape as walletIdProvider (20 chars, Random.secure).
final transactionIdProvider = Provider<String Function()>((ref) {
  final random = Random.secure();
  const chars =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  return () {
    return String.fromCharCodes(
      Iterable.generate(
        20,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  };
});
