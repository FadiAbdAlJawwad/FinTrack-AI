import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../domain/time/local_date.dart';
import '../../../../domain/transactions/income_expense_validation.dart';
import '../../../../domain/transactions/transaction.dart';

/// C5: day groups of the transactions list; enum order is display order.
enum TransactionDayGroup { upcoming, today, yesterday, thisMonth, earlier }

/// C3: type filter of the list; null = all.
final transactionKindFilterProvider =
    StateProvider.autoDispose<IncomeExpenseType?>((ref) => null);

/// C5: groups by date relative to [today]; enum order; empty groups omitted; input order kept inside a group.
Map<TransactionDayGroup, List<Transaction>> groupByDay(
  List<Transaction> transactions,
  LocalDate today,
) => throw UnimplementedError('B09-13b');

/// C1–C4: transactionsListProvider filtered by transactionEffectivePeriodProvider (inclusive days) and transactionKindFilterProvider, grouped by groupByDay with domainClockProvider.localToday(); AsyncError and AsyncLoading pass through.
final transactionGroupsProvider =
    Provider.autoDispose<
      AsyncValue<Map<TransactionDayGroup, List<Transaction>>>
    >((ref) => throw UnimplementedError('B09-13b'));
