import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/providers/database_providers.dart';
import '../../../../domain/transactions/transaction.dart';

/// AC-05.7, P-4, P-13, OI-26: income and expense from TransactionStore.watchAll (newest first, effective category).
/// A row that cannot be decoded arrives as AsyncError; the screen maps it to MSG-16 (B09-13).
final transactionsListProvider = StreamProvider.autoDispose<List<Transaction>>((
  ref,
) async* {
  final store = await ref.watch(transactionStoreProvider.future);
  yield* store.watchAll();
});
