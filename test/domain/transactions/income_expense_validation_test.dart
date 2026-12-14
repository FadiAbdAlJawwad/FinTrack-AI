import 'package:fin_track_ai/domain/categories/default_categories.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = LocalDate(2026, 11, 15);

  final wIls = Wallet(
    id: 'w-ils',
    name: (WalletName.parse('Main ILS') as ValidWalletName).value,
    kind: WalletKind.cash,
    openingBalance: const Money(0, CurrencyCode.ils),
    status: WalletStatus.active,
    createdOn: LocalDate(2026, 1, 1),
    hasTransactions: false,
  );

  final wOld = Wallet(
    id: 'w-old',
    name: (WalletName.parse('Old ILS') as ValidWalletName).value,
    kind: WalletKind.cash,
    openingBalance: const Money(0, CurrencyCode.ils),
    status: WalletStatus.archived,
    createdOn: LocalDate(2026, 1, 1),
    hasTransactions: false,
  );

  final wJod = Wallet(
    id: 'w-jod',
    name: (WalletName.parse('JOD Wallet') as ValidWalletName).value,
    kind: WalletKind.cash,
    openingBalance: const Money(0, CurrencyCode.jod),
    status: WalletStatus.active,
    createdOn: LocalDate(2026, 1, 1),
    hasTransactions: false,
  );

  final food = defaultCategories.firstWhere((c) => c.id == 'def-food');
  final salary = defaultCategories.firstWhere((c) => c.id == 'def-salary');

  group('validateIncomeExpense', () {
    test(
      'AC-05.1 #15: a valid expense becomes an Expense in the wallet currency',
      () {
        final result = validateIncomeExpense(
          id: 'tx-1',
          type: IncomeExpenseType.expense,
          amountText: '25.50',
          wallet: wIls,
          category: food,
          date: today,
          noteText: '',
          today: today,
        );
        expect(
          result,
          ValidIncomeExpense(
            Expense(
              id: 'tx-1',
              walletId: 'w-ils',
              categoryId: 'def-food',
              amount: const Money(2550, CurrencyCode.ils),
              date: today,
              note: null,
            ),
          ),
        );
      },
    );

    test('AC-05.2 #16: no type is invalid', () {
      final result = validateIncomeExpense(
        id: 'tx-1',
        type: null,
        amountText: '25.50',
        wallet: wIls,
        category: food,
        date: today,
        noteText: '',
        today: today,
      );
      expect(
        result,
        const InvalidIncomeExpense({
          TransactionField.type: TransactionFieldError.empty,
        }),
      );
    });

    test('AC-05.3 #17: each missing field is invalid at once', () {
      final result = validateIncomeExpense(
        id: 'tx-1',
        type: IncomeExpenseType.expense,
        amountText: '',
        wallet: null,
        category: null,
        date: today,
        today: today,
      );
      expect(
        result,
        const InvalidIncomeExpense({
          TransactionField.amount: TransactionFieldError.empty,
          TransactionField.wallet: TransactionFieldError.empty,
          TransactionField.category: TransactionFieldError.empty,
        }),
      );
    });

    test('AC-05.4 #18: zero, negative and too many decimals are invalid', () {
      for (final text in ['0', '0.00', '-5']) {
        final res = validateIncomeExpense(
          id: 'tx-1',
          type: IncomeExpenseType.expense,
          amountText: text,
          wallet: wIls,
          category: food,
          date: today,
          today: today,
        );
        expect(
          res,
          const InvalidIncomeExpense({
            TransactionField.amount: TransactionFieldError.notPositive,
          }),
        );
      }

      final resTooManyDec = validateIncomeExpense(
        id: 'tx-1',
        type: IncomeExpenseType.expense,
        amountText: '1.234',
        wallet: wIls,
        category: food,
        date: today,
        today: today,
      );
      expect(
        resTooManyDec,
        const InvalidIncomeExpense({
          TransactionField.amount: TransactionFieldError.tooManyDecimals,
        }),
      );

      final resJodValid = validateIncomeExpense(
        id: 'tx-1',
        type: IncomeExpenseType.expense,
        amountText: '1.234',
        wallet: wJod,
        category: food,
        date: today,
        today: today,
      );
      expect(
        resJodValid,
        ValidIncomeExpense(
          Expense(
            id: 'tx-1',
            walletId: 'w-jod',
            categoryId: 'def-food',
            amount: const Money(1234, CurrencyCode.jod),
            date: today,
            note: null,
          ),
        ),
      );
    });

    test(
      'AC-05.5 #19: a date after local today is invalid; today is valid',
      () {
        final futureDate = LocalDate(2026, 11, 16);
        final resFuture = validateIncomeExpense(
          id: 'tx-1',
          type: IncomeExpenseType.expense,
          amountText: '25.50',
          wallet: wIls,
          category: food,
          date: futureDate,
          today: today,
        );
        expect(
          resFuture,
          const InvalidIncomeExpense({
            TransactionField.date: TransactionFieldError.inFuture,
          }),
        );

        final resToday = validateIncomeExpense(
          id: 'tx-1',
          type: IncomeExpenseType.expense,
          amountText: '25.50',
          wallet: wIls,
          category: food,
          date: today,
          today: today,
        );
        expect(
          resToday,
          ValidIncomeExpense(
            Expense(
              id: 'tx-1',
              walletId: 'w-ils',
              categoryId: 'def-food',
              amount: const Money(2550, CurrencyCode.ils),
              date: today,
              note: null,
            ),
          ),
        );
      },
    );

    test('I-10 #20: an income needs an income category', () {
      final resWrong = validateIncomeExpense(
        id: 'tx-1',
        type: IncomeExpenseType.income,
        amountText: '25.50',
        wallet: wIls,
        category: food,
        date: today,
        today: today,
      );
      expect(
        resWrong,
        const InvalidIncomeExpense({
          TransactionField.category: TransactionFieldError.wrongType,
        }),
      );

      final resValidIncome = validateIncomeExpense(
        id: 'tx-1',
        type: IncomeExpenseType.income,
        amountText: '25.50',
        wallet: wIls,
        category: salary,
        date: today,
        today: today,
      );
      expect(
        resValidIncome,
        ValidIncomeExpense(
          Income(
            id: 'tx-1',
            walletId: 'w-ils',
            categoryId: 'def-salary',
            amount: const Money(2550, CurrencyCode.ils),
            date: today,
            note: null,
          ),
        ),
      );
    });

    test('I-13 #21: an archived wallet is invalid', () {
      final result = validateIncomeExpense(
        id: 'tx-1',
        type: IncomeExpenseType.expense,
        amountText: '25.50',
        wallet: wOld,
        category: food,
        date: today,
        today: today,
      );
      expect(
        result,
        const InvalidIncomeExpense({
          TransactionField.wallet: TransactionFieldError.archived,
        }),
      );
    });

    test('AC-05.11 AC-05.12 #22: note length and amount maximum', () {
      final resNoteTooLong = validateIncomeExpense(
        id: 'tx-1',
        type: IncomeExpenseType.expense,
        amountText: '25.50',
        wallet: wIls,
        category: food,
        date: today,
        noteText: 'a' * 501,
        today: today,
      );
      expect(
        resNoteTooLong,
        const InvalidIncomeExpense({
          TransactionField.note: TransactionFieldError.tooLong,
        }),
      );

      final resWhitespaceNote = validateIncomeExpense(
        id: 'tx-1',
        type: IncomeExpenseType.expense,
        amountText: '25.50',
        wallet: wIls,
        category: food,
        date: today,
        noteText: '   ',
        today: today,
      );
      expect(
        resWhitespaceNote,
        ValidIncomeExpense(
          Expense(
            id: 'tx-1',
            walletId: 'w-ils',
            categoryId: 'def-food',
            amount: const Money(2550, CurrencyCode.ils),
            date: today,
            note: null,
          ),
        ),
      );

      final resAmountAboveMax = validateIncomeExpense(
        id: 'tx-1',
        type: IncomeExpenseType.expense,
        amountText: '10000000000.01',
        wallet: wIls,
        category: food,
        date: today,
        today: today,
      );
      expect(
        resAmountAboveMax,
        const InvalidIncomeExpense({
          TransactionField.amount: TransactionFieldError.aboveMaximum,
        }),
      );
    });
  });
}
