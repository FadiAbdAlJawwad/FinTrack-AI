import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/providers/clock_provider.dart';

final transactionDateRangeFilterProvider =
    StateProvider.autoDispose<DateTimeRange?>((ref) => null);

final transactionEffectivePeriodProvider = Provider.autoDispose<DateTimeRange>((
  ref,
) {
  final dateFilter = ref.watch(transactionDateRangeFilterProvider);
  if (dateFilter != null) return dateFilter;
  final today = ref.watch(domainClockProvider).localToday();
  return DateTimeRange(
    start: DateTime(today.year, today.month, 1),
    end: DateTime(today.year, today.month + 1, 0),
  );
});
