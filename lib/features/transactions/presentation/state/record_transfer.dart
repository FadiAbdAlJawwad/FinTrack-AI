import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/providers/clock_provider.dart';
import '../../../../core/providers/database_providers.dart';
import '../../../../domain/persistence/unit_of_work.dart';
import '../../../../domain/time/clock.dart';
import '../../../../domain/time/local_date.dart';
import '../../../../domain/transactions/transaction_store.dart';
import '../../../../domain/wallets/wallet.dart';
import 'record_transaction.dart';

final class RecordTransfer {
  RecordTransfer(this._uow, this._store, this._clock, this._newId);

  // ignore: unused_field
  final UnitOfWork _uow;
  // ignore: unused_field
  final TransactionStore _store;
  // ignore: unused_field
  final Clock _clock;
  // ignore: unused_field
  final String Function() _newId;

  /// AC-06.1, AC-06.2, AC-06.4, AC-06.8, P-8, P-9, R-11: one UnitOfWork.run. validateTransfer(id: _newId(), today: _clock.localToday(), ...) →
  /// InvalidTransfer → RecordRejected(errors), nothing written. ValidTransfer and !overdraftConfirmed → checkOverdraft(transfer, await balanceOf(fromWalletId));
  /// needsConfirmation → RecordNeedsConfirmation(), nothing written (UI shows MSG-06, then calls again with overdraftConfirmed: true).
  /// Otherwise create(transfer) → RecordSaved(id). Store errors are rethrown, not mapped here.
  Future<RecordResult> call({
    Wallet? from,
    Wallet? to,
    String? amountText,
    String? receivedText,
    String? feeText,
    LocalDate? date,
    String noteText = '',
    bool overdraftConfirmed = false,
  }) {
    throw UnimplementedError('B10-6');
  }
}

/// Same wiring as recordTransactionProvider.
final recordTransferProvider = FutureProvider.autoDispose<RecordTransfer>((
  ref,
) async {
  final uow = await ref.watch(unitOfWorkProvider.future);
  final store = await ref.watch(transactionStoreProvider.future);
  final clock = ref.watch(domainClockProvider);
  final newId = ref.watch(transactionIdProvider);

  return RecordTransfer(uow, store, clock, newId);
});
