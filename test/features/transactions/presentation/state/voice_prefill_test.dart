import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/features/transactions/domain/models/transaction_model.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/voice_prefill.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('P-11 #62: legacy categories map to default ids by type', () {
    final cases = [
      (
        TransactionType.expense,
        TransactionCategory.food,
        IncomeExpenseType.expense,
        'def-food',
      ),
      (
        TransactionType.expense,
        TransactionCategory.transport,
        IncomeExpenseType.expense,
        'def-transport',
      ),
      (
        TransactionType.expense,
        TransactionCategory.shopping,
        IncomeExpenseType.expense,
        'def-shopping',
      ),
      (
        TransactionType.expense,
        TransactionCategory.entertainment,
        IncomeExpenseType.expense,
        'def-entertainment',
      ),
      (
        TransactionType.income,
        TransactionCategory.salary,
        IncomeExpenseType.income,
        'def-salary',
      ),
      (
        TransactionType.expense,
        TransactionCategory.other,
        IncomeExpenseType.expense,
        'sys-other-expense',
      ),
      (
        TransactionType.income,
        TransactionCategory.other,
        IncomeExpenseType.income,
        'sys-other-income',
      ),
    ];

    for (final (type, cat, expectedType, expectedCatId) in cases) {
      final draft = TransactionDraft(
        amount: 10.0,
        title: 'test',
        type: type,
        category: cat,
      );
      final prefill = prefillFromDraft(draft, decimals: 2);
      expect(prefill.type, equals(expectedType));
      expect(prefill.categoryId, equals(expectedCatId));
    }
  });

  test('P-11 C-13 #63: amount, date and note of the draft', () {
    final draft1 = TransactionDraft(
      amount: 12.5,
      title: 'lunch',
      type: TransactionType.expense,
      category: TransactionCategory.food,
      date: DateTime(2026, 11, 15, 18, 30),
    );

    expect(
      prefillFromDraft(draft1, decimals: 2),
      equals(
        SheetPrefill(
          type: IncomeExpenseType.expense,
          amountText: '12.50',
          categoryId: 'def-food',
          date: LocalDate(2026, 11, 15),
          noteText: 'lunch',
        ),
      ),
    );

    expect(prefillFromDraft(draft1, decimals: 3).amountText, equals('12.500'));

    final draftNoDate = TransactionDraft(
      amount: 12.5,
      title: 'lunch',
      type: TransactionType.expense,
      category: TransactionCategory.food,
      date: null,
    );
    expect(prefillFromDraft(draftNoDate, decimals: 2).date, isNull);

    final draftNan = TransactionDraft(
      amount: double.nan,
      title: 'lunch',
      type: TransactionType.expense,
      category: TransactionCategory.food,
    );
    expect(prefillFromDraft(draftNan, decimals: 2).amountText, equals(''));
  });
}
