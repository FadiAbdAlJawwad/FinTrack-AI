import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/record_transaction.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/record_transfer.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/transaction_list_state.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/transactions_list_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../support/drift_test_harness.dart';

Future<Map<TransactionDayGroup, List<Transaction>>> _groups(
  ProviderContainer c,
) async {
  c.listen(transactionGroupsProvider, (_, _) {});
  await c.read(transactionsListProvider.future);
  return c.read(transactionGroupsProvider).requireValue;
}

List<String> _ids(Map<TransactionDayGroup, List<Transaction>> map) =>
    map.values.expand((l) => l).map((t) => t.id).toList();

void main() {
  test('P-14 BR-09 M3 #54: Income and Expense filters exclude transfers; the fee stays an expense; all shows everything', () async {
    final db = openTestDb();
    await seedWallet(
      db,
      id: 'w1',
      currency: 'USD',
      openingBalanceMinor: 100000,
    );
    await seedWallet(db, id: 'w2', currency: 'USD', openingBalanceMinor: 0);
    await seedCategory(db, id: 'sys-fees', type: 'expense');
    await seedCategory(db, id: 'def-salary', type: 'income');
    final c = containerFor(db);

    final recordTransaction = await c.read(recordTransactionProvider.future);
    final incomeResult = await recordTransaction(
      type: IncomeExpenseType.income,
      amountText: '1',
      wallet: walletOf(id: 'w1', openingBalanceMinor: 100000),
      category: categoryOf(id: 'def-salary', type: CategoryType.income),
      date: LocalDate(2026, 12, 10),
    );
    expect(incomeResult, const RecordSaved('t-1'));

    final recordTransfer = await c.read(recordTransferProvider.future);
    final transferResult = await recordTransfer(
      from: walletOf(
        id: 'w1',
        currency: CurrencyCode.usd,
        openingBalanceMinor: 100000,
      ),
      to: walletOf(
        id: 'w2',
        currency: CurrencyCode.usd,
        openingBalanceMinor: 0,
      ),
      amountText: '5',
      feeText: '1',
      date: LocalDate(2026, 12, 10),
    );
    expect(transferResult, const RecordSaved('t-2'));

    final allMap = await _groups(c);
    expect(_ids(allMap).toSet(), equals({'t-1', 't-2', 't-2-fee'}));

    c.read(transactionKindFilterProvider.notifier).state =
        IncomeExpenseType.income;
    final incomeMap = await _groups(c);
    expect(_ids(incomeMap).toSet(), equals({'t-1'}));

    c.read(transactionKindFilterProvider.notifier).state =
        IncomeExpenseType.expense;
    final expenseMap = await _groups(c);
    expect(_ids(expenseMap).toSet(), equals({'t-2-fee'}));
  });
}
