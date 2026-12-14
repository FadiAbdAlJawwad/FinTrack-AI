import 'package:drift/drift.dart' hide isNull;
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/record_transaction.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/transaction_filters_provider.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/transaction_list_state.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/transactions_list_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../support/drift_test_harness.dart';

Future<void> _rec(
  ProviderContainer c,
  IncomeExpenseType type,
  LocalDate date,
) async {
  final record = await c.read(recordTransactionProvider.future);
  final category = switch (type) {
    IncomeExpenseType.expense => categoryOf(
      id: 'def-food',
      type: CategoryType.expense,
    ),
    IncomeExpenseType.income => categoryOf(
      id: 'def-salary',
      type: CategoryType.income,
    ),
  };
  final result = await record(
    type: type,
    amountText: '1',
    wallet: walletOf(id: 'w1', openingBalanceMinor: 100000),
    category: category,
    date: date,
  );
  expect(result, isA<RecordSaved>());
}

Future<Map<TransactionDayGroup, List<Transaction>>> _groups(
  ProviderContainer c,
) async {
  c.listen(transactionGroupsProvider, (_, _) {});
  await c.read(transactionsListProvider.future);
  return c.read(transactionGroupsProvider).requireValue;
}

List<String> _ids(Map<TransactionDayGroup, List<Transaction>> map) =>
    map.values.expand((l) => l).map((t) => t.id).toList();

Expense _tx(String id, LocalDate date) => Expense(
  id: id,
  walletId: 'w1',
  categoryId: 'def-food',
  amount: Money(100, CurrencyCode.usd),
  date: date,
);

void main() {
  late AppDatabase db;
  late ProviderContainer c;

  setUp(() async {
    db = openTestDb();
    await seedWallet(
      db,
      id: 'w1',
      currency: 'USD',
      openingBalanceMinor: 100000,
    );
    await seedCategory(db, id: 'def-food', type: 'expense');
    await seedCategory(db, id: 'def-salary', type: 'income');
    c = containerFor(db);
  });

  test('AC-05.7 P-4 #84: the list shows this month newest first', () async {
    await _rec(c, IncomeExpenseType.expense, LocalDate(2026, 11, 30));
    await _rec(c, IncomeExpenseType.income, LocalDate(2026, 12, 1));
    await _rec(c, IncomeExpenseType.expense, LocalDate(2026, 12, 10));

    final map = await _groups(c);
    expect(_ids(map), equals(['t-3', 't-2']));
  });

  test('P-4 #85: a date range replaces the current month', () async {
    await _rec(c, IncomeExpenseType.expense, LocalDate(2026, 11, 30));
    await _rec(c, IncomeExpenseType.income, LocalDate(2026, 12, 1));
    await _rec(c, IncomeExpenseType.expense, LocalDate(2026, 12, 10));

    c.read(transactionDateRangeFilterProvider.notifier).state = DateTimeRange(
      start: DateTime(2026, 11, 1),
      end: DateTime(2026, 11, 30),
    );

    final map = await _groups(c);
    expect(_ids(map), equals(['t-1']));
  });

  test('P-4 #86: the type filter keeps one type', () async {
    await _rec(c, IncomeExpenseType.expense, LocalDate(2026, 11, 30));
    await _rec(c, IncomeExpenseType.income, LocalDate(2026, 12, 1));
    await _rec(c, IncomeExpenseType.expense, LocalDate(2026, 12, 10));

    c.read(transactionKindFilterProvider.notifier).state =
        IncomeExpenseType.income;

    final map = await _groups(c);
    expect(_ids(map), equals(['t-2']));
  });

  test(
    'P-4 #87: groups are today, yesterday, this month and earlier',
    () async {
      await _rec(c, IncomeExpenseType.expense, LocalDate(2026, 12, 10));
      await _rec(c, IncomeExpenseType.expense, LocalDate(2026, 12, 9));
      await _rec(c, IncomeExpenseType.expense, LocalDate(2026, 12, 1));
      await _rec(c, IncomeExpenseType.expense, LocalDate(2026, 11, 30));

      c.read(transactionDateRangeFilterProvider.notifier).state = DateTimeRange(
        start: DateTime(2026, 11, 1),
        end: DateTime(2026, 12, 10),
      );

      final map = await _groups(c);
      expect(
        map.keys.toList(),
        equals([
          TransactionDayGroup.today,
          TransactionDayGroup.yesterday,
          TransactionDayGroup.thisMonth,
          TransactionDayGroup.earlier,
        ]),
      );
      expect(
        map[TransactionDayGroup.today]?.map((t) => t.id).toList(),
        equals(['t-1']),
      );
      expect(
        map[TransactionDayGroup.yesterday]?.map((t) => t.id).toList(),
        equals(['t-2']),
      );
      expect(
        map[TransactionDayGroup.thisMonth]?.map((t) => t.id).toList(),
        equals(['t-3']),
      );
      expect(
        map[TransactionDayGroup.earlier]?.map((t) => t.id).toList(),
        equals(['t-4']),
      );
    },
  );

  test(
    'P-13 OI-26 #88: an undecodable row is an AsyncError, not an empty list',
    () async {
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'corrupt-1',
              kind: 'expense',
              date: LocalDate(2026, 12, 1),
              walletId: const Value('w1'),
              categoryId: const Value('def-food'),
              amountMinor: const Value(0),
              currency: const Value('USD'),
            ),
          );

      c.listen(transactionGroupsProvider, (_, _) {});

      await expectLater(
        c.read(transactionsListProvider.future),
        throwsA(anything),
      );
      expect(c.read(transactionGroupsProvider), isA<AsyncError>());
    },
  );

  test('P-4 #89: yesterday crosses the month and a later date is upcoming', () {
    final map = groupByDay([
      _tx('a', LocalDate(2026, 12, 2)),
      _tx('b', LocalDate(2026, 12, 1)),
      _tx('c', LocalDate(2026, 11, 30)),
      _tx('d', LocalDate(2026, 11, 15)),
    ], LocalDate(2026, 12, 1));

    expect(
      map.keys.toList(),
      equals([
        TransactionDayGroup.upcoming,
        TransactionDayGroup.today,
        TransactionDayGroup.yesterday,
        TransactionDayGroup.earlier,
      ]),
    );
    expect(
      map[TransactionDayGroup.upcoming]?.map((t) => t.id).toList(),
      equals(['a']),
    );
    expect(
      map[TransactionDayGroup.today]?.map((t) => t.id).toList(),
      equals(['b']),
    );
    expect(
      map[TransactionDayGroup.yesterday]?.map((t) => t.id).toList(),
      equals(['c']),
    );
    expect(
      map[TransactionDayGroup.earlier]?.map((t) => t.id).toList(),
      equals(['d']),
    );
  });

  test(
    'P-4 #90: order inside a group is kept and empty groups are omitted',
    () {
      final map = groupByDay([
        _tx('b', LocalDate(2026, 12, 10)),
        _tx('a', LocalDate(2026, 12, 10)),
      ], LocalDate(2026, 12, 10));

      expect(map.keys.toList(), equals([TransactionDayGroup.today]));
      expect(
        map[TransactionDayGroup.today]?.map((t) => t.id).toList(),
        equals(['b', 'a']),
      );
    },
  );
}
