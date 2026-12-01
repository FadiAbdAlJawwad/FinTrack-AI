import '../../domain/wallets/wallet.dart';
import '../../domain/wallets/wallet_store.dart';
import 'app_database.dart';
import 'wallets_writer.dart';

class DriftWalletStore implements WalletStore {
  DriftWalletStore(this._db, this._writer);

  // ignore: unused_field
  final AppDatabase _db;
  // ignore: unused_field
  final WalletsWriter _writer;

  @override
  Stream<List<Wallet>> watchActive() {
    throw UnimplementedError();
  }

  @override
  Future<List<String>> activeNames() {
    throw UnimplementedError();
  }

  @override
  Future<void> create(Wallet wallet) {
    throw UnimplementedError();
  }
}
