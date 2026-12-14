import 'package:drift/drift.dart' hide isNull;
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/corrupt_stored_value_exception.dart';
import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/record_transaction.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/transactions_list_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../support/drift_test_harness.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late RecordTransaction record;

  setUp(() async {
    db = openTestDb();
    await seedWallet(db, id: 'w1', currency: 'USD', openingBalanceMinor: 10000);
    await seedCategory(db, id: 'def-food', type: 'expense');
    await seedCategory(db, id: 'def-salary', type: 'income');
    container = containerFor(db);
    record = await container.read(recordTransactionProvider.future);
  });

  test('AC-05.7 #57: the list shows saved transactions newest first', () async {
    await record(
      type: IncomeExpenseType.expense,
      amountText: '1.00',
      wallet: walletOf(id: 'w1'),
      category: categoryOf(id: 'def-food', type: CategoryType.expense),
      date: LocalDate(2026, 12, 1),
    );
    await record(
      type: IncomeExpenseType.income,
      amountText: '2.00',
      wallet: walletOf(id: 'w1'),
      category: categoryOf(id: 'def-salary', type: CategoryType.income),
      date: LocalDate(2026, 12, 5),
    );

    container.listen(transactionsListProvider, (_, _) {});
    final list = await container.read(transactionsListProvider.future);
    expect(list.map((t) => t.id).toList(), equals(['t-2', 't-1']));
    expect(list.first, isA<Income>());
  });

  test(
    'OI-26 P-13 #58: a stored row that cannot be decoded is an AsyncError',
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

      container.listen(transactionsListProvider, (_, _) {});

      await expectLater(
        container.read(transactionsListProvider.future),
        throwsA(isA<CorruptStoredValueException>()),
      );
      expect(container.read(transactionsListProvider), isA<AsyncError>());
    },
  );
}
