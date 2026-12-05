import 'wallet.dart';

/// Persistence port for managing active wallets.
///
/// Note: [create] must run only inside `UnitOfWork.run` (ADR-0010 rule 5).
abstract interface class WalletStore {
  Stream<List<Wallet>> watchActive();
  Future<List<String>> activeNames();
  Future<void> create(Wallet wallet);
}
