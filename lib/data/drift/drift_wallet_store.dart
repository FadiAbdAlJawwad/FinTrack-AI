import 'package:drift/drift.dart';

import '../../domain/money/currency_code.dart';
import '../../domain/money/money.dart';
import '../../domain/wallets/wallet.dart';
import '../../domain/wallets/wallet_store.dart';
import 'app_database.dart';
import 'corrupt_stored_value_exception.dart';
import 'wallets_writer.dart';

class DriftWalletStore implements WalletStore {
  DriftWalletStore(this._db, this._writer);

  final AppDatabase _db;
  final WalletsWriter _writer;

  @override
  Stream<List<Wallet>> watchActive() {
    return (_db.select(_db.wallets)
          ..where((w) => w.status.equals('active') & w.deleted.equals(false)))
        .watch()
        .map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Future<List<String>> activeNames() {
    return (_db.select(_db.wallets)
          ..where((w) => w.status.equals('active') & w.deleted.equals(false)))
        .map((row) => row.name)
        .get();
  }

  @override
  Future<void> create(Wallet wallet) {
    return _writer.create(_toDto(wallet));
  }

  Wallet _toDomain(WalletDto row) {
    final kind = WalletKind.values.asNameMap()[row.kind];
    if (kind == null) {
      throw CorruptStoredValueException('wallets', 'kind', row.kind);
    }

    final status = WalletStatus.values.asNameMap()[row.status];
    if (status == null) {
      throw CorruptStoredValueException('wallets', 'status', row.status);
    }

    final currency = CurrencyCode.fromIso(row.currency);
    if (currency == null) {
      throw CorruptStoredValueException('wallets', 'currency', row.currency);
    }

    final nameResult = WalletName.parse(row.name);
    if (nameResult is! ValidWalletName) {
      throw CorruptStoredValueException('wallets', 'name', row.name);
    }

    return Wallet(
      id: row.id,
      name: nameResult.value,
      kind: kind,
      openingBalance: Money(row.openingBalanceMinor, currency),
      status: status,
      createdOn: row.createdOn,
      hasTransactions: row.hasTransactions,
    );
  }

  WalletDto _toDto(Wallet wallet) {
    return WalletDto(
      id: wallet.id,
      name: wallet.name.value,
      kind: wallet.kind.name,
      currency: wallet.openingBalance.currency.isoCode,
      openingBalanceMinor: wallet.openingBalance.minor,
      status: wallet.status.name,
      createdOn: wallet.createdOn,
      hasTransactions: wallet.hasTransactions,
      deleted: false,
    );
  }
}
