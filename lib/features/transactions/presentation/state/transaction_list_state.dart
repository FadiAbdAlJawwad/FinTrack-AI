import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/providers/clock_provider.dart';
import '../../../../domain/time/local_date.dart';
import '../../../../domain/transactions/income_expense_validation.dart';
import '../../../../domain/transactions/transaction.dart';
import 'transaction_filters_provider.dart';
import 'transactions_list_provider.dart';

/// C5: day groups of the transactions list; enum order is display order.
enum TransactionDayGroup { upcoming, today, yesterday, thisMonth, earlier }

/// C3: type filter of the list; null = all.
final transactionKindFilterProvider =
    StateProvider.autoDispose<IncomeExpenseType?>((ref) => null);

/// C5: groups by date relative to [today]; enum order; empty groups omitted; input order kept inside a group.
Map<TransactionDayGroup, List<Transaction>> groupByDay(
  List<Transaction> transactions,
  LocalDate today,
) {
  final yesterdayDt = DateTime.utc(today.year, today.month, today.day - 1);
  final yesterday = LocalDate(
    yesterdayDt.year,
    yesterdayDt.month,
    yesterdayDt.day,
  );

  final buckets = <TransactionDayGroup, List<Transaction>>{};

  for (final tx in transactions) {
    final TransactionDayGroup group;
    if (tx.date.isAfter(today)) {
      group = TransactionDayGroup.upcoming;
    } else if (tx.date == today) {
      group = TransactionDayGroup.today;
    } else if (tx.date == yesterday) {
      group = TransactionDayGroup.yesterday;
    } else if (tx.date.year == today.year && tx.date.month == today.month) {
      group = TransactionDayGroup.thisMonth;
    } else {
      group = TransactionDayGroup.earlier;
    }
    (buckets[group] ??= []).add(tx);
  }

  final result = <TransactionDayGroup, List<Transaction>>{};
  for (final group in TransactionDayGroup.values) {
    final list = buckets[group];
    if (list != null && list.isNotEmpty) {
      result[group] = list;
    }
  }
  return result;
}

/// C1–C4: transactionsListProvider filtered by transactionEffectivePeriodProvider (inclusive days) and transactionKindFilterProvider, grouped by groupByDay with domainClockProvider.localToday(); AsyncError and AsyncLoading pass through.
final transactionGroupsProvider =
    Provider.autoDispose<
      AsyncValue<Map<TransactionDayGroup, List<Transaction>>>
    >((ref) {
      final listAsync = ref.watch(transactionsListProvider);
      final period = ref.watch(transactionEffectivePeriodProvider);
      final kind = ref.watch(transactionKindFilterProvider);
      final today = ref.watch(domainClockProvider).localToday();

      return listAsync.whenData((list) {
        final startLocalDate = LocalDate(
          period.start.year,
          period.start.month,
          period.start.day,
        );
        final endLocalDate = LocalDate(
          period.end.year,
          period.end.month,
          period.end.day,
        );
        final filtered = list.where((tx) {
          final dateMatch =
              tx.date.compareTo(startLocalDate) >= 0 &&
              tx.date.compareTo(endLocalDate) <= 0;
          final kindMatch = switch (kind) {
            null => true,
            IncomeExpenseType.income => tx is Income,
            IncomeExpenseType.expense => tx is Expense,
          };
          return dateMatch && kindMatch;
        }).toList();

        return groupByDay(filtered, today);
      });
    });
