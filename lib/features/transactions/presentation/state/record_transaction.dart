import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/providers/clock_provider.dart';
import '../../../../core/providers/database_providers.dart';
import '../../../../domain/categories/category.dart';
import '../../../../domain/persistence/unit_of_work.dart';
import '../../../../domain/time/clock.dart';
import '../../../../domain/time/local_date.dart';
import '../../../../domain/transactions/income_expense_validation.dart';
import '../../../../domain/transactions/overdraft.dart';
import '../../../../domain/transactions/transaction.dart';
import '../../../../domain/transactions/transaction_store.dart';
import '../../../../domain/wallets/wallet.dart';

sealed class RecordResult {
  const RecordResult();
}

final class RecordSaved extends RecordResult {
  const RecordSaved(this.id);

  final String id;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecordSaved &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

final class RecordRejected extends RecordResult {
  const RecordRejected(this.errors);

  final Map<TransactionField, TransactionFieldError> errors;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecordRejected &&
          runtimeType == other.runtimeType &&
          _mapEquals(errors, other.errors);

  @override
  int get hashCode => Object.hashAllUnordered(
    errors.entries.map((e) => Object.hash(e.key, e.value)),
  );
}

bool _mapEquals(Map a, Map b) {
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (!b.containsKey(key) || a[key] != b[key]) return false;
  }
  return true;
}

final class RecordNeedsConfirmation extends RecordResult {
  const RecordNeedsConfirmation();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecordNeedsConfirmation && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

final class RecordTransaction {
  RecordTransaction(this._uow, this._store, this._clock, this._newId);

  final UnitOfWork _uow;
  final TransactionStore _store;
  final Clock _clock;
  final String Function() _newId;

  /// AC-05.1, AC-05.3, AC-05.6, P-6, P-9, R-11: one UnitOfWork.run. validateIncomeExpense(id: _newId(), today: _clock.localToday(), ...) →
  /// InvalidIncomeExpense → RecordRejected(errors), nothing written. Valid Expense and !overdraftConfirmed → checkOverdraft(tx, await balanceOf(walletId));
  /// needsConfirmation → RecordNeedsConfirmation(), nothing written (UI shows MSG-06, then calls again with overdraftConfirmed: true). Income never asks.
  /// Otherwise create(tx) → RecordSaved(id). Store errors (StateError, ArgumentError, CorruptStoredValueException) are rethrown, not mapped here.
  Future<RecordResult> call({
    IncomeExpenseType? type,
    String? amountText,
    Wallet? wallet,
    Category? category,
    LocalDate? date,
    String noteText = '',
    bool overdraftConfirmed = false,
  }) {
    return _uow.run(() async {
      final validation = validateIncomeExpense(
        id: _newId(),
        type: type,
        amountText: amountText,
        wallet: wallet,
        category: category,
        date: date,
        noteText: noteText,
        today: _clock.localToday(),
      );
      switch (validation) {
        case InvalidIncomeExpense(:final errors):
          return RecordRejected(errors);
        case ValidIncomeExpense(:final value):
          if (!overdraftConfirmed && value is Expense) {
            final balance = await _store.balanceOf(value.walletId);
            if (checkOverdraft(value, balance) ==
                OverdraftCheck.needsConfirmation) {
              return const RecordNeedsConfirmation();
            }
          }
          await _store.create(value);
          return RecordSaved(value.id);
      }
    });
  }
}

/// Same wiring as createWalletUseCaseProvider: unitOfWorkProvider, transactionStoreProvider, domainClockProvider, transactionIdProvider.
final recordTransactionProvider = FutureProvider.autoDispose<RecordTransaction>(
  (ref) async {
    final uow = await ref.watch(unitOfWorkProvider.future);
    final store = await ref.watch(transactionStoreProvider.future);
    final clock = ref.watch(domainClockProvider);
    final newId = ref.watch(transactionIdProvider);

    return RecordTransaction(uow, store, clock, newId);
  },
);
