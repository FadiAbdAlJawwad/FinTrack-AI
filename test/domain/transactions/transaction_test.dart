import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/note.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Transaction', () {
    test('AC-05.7 #5: an expense keeps its amount in the wallet currency and its note', () {
      final noteResult = Note.parse('lunch');
      final note = (noteResult as ValidNote).value;
      const amount = Money(2550, CurrencyCode.ils);
      final date = LocalDate(2026, 11, 15);

      final expense1 = Expense(
        id: 'tx-1',
        walletId: 'w-1',
        categoryId: 'def-food',
        amount: amount,
        date: date,
        note: note,
      );

      expect(expense1.id, equals('tx-1'));
      expect(expense1.walletId, equals('w-1'));
      expect(expense1.categoryId, equals('def-food'));
      expect(expense1.amount, equals(amount));
      expect(expense1.date, equals(date));
      expect(expense1.note, equals(note));

      final expense2 = Expense(
        id: 'tx-1',
        walletId: 'w-1',
        categoryId: 'def-food',
        amount: amount,
        date: date,
        note: note,
      );
      expect(expense1, equals(expense2));

      final expenseNoNote = Expense(
        id: 'tx-1',
        walletId: 'w-1',
        categoryId: 'def-food',
        amount: amount,
        date: date,
        note: null,
      );
      expect(expense1 == expenseNoNote, isFalse);
    });

    test('I-01 #6: a zero or negative amount throws ArgumentError', () {
      const zeroMoney = Money(0, CurrencyCode.ils);
      const negativeMoney = Money(-1, CurrencyCode.ils);
      final date = LocalDate(2026, 11, 15);

      expect(
        () => Income(
          id: 'tx-1',
          walletId: 'w-1',
          categoryId: 'def-inc',
          amount: zeroMoney,
          date: date,
        ),
        throwsArgumentError,
      );
      expect(
        () => Expense(
          id: 'tx-1',
          walletId: 'w-1',
          categoryId: 'def-food',
          amount: zeroMoney,
          date: date,
        ),
        throwsArgumentError,
      );

      expect(
        () => Income(
          id: 'tx-1',
          walletId: 'w-1',
          categoryId: 'def-inc',
          amount: negativeMoney,
          date: date,
        ),
        throwsArgumentError,
      );
      expect(
        () => Expense(
          id: 'tx-1',
          walletId: 'w-1',
          categoryId: 'def-food',
          amount: negativeMoney,
          date: date,
        ),
        throwsArgumentError,
      );
    });

    test('M2 #7: Income and Expense are distinct kinds of Transaction', () {
      final noteResult = Note.parse('lunch');
      final note = (noteResult as ValidNote).value;
      const amount = Money(2550, CurrencyCode.ils);
      final date = LocalDate(2026, 11, 15);

      final income = Income(
        id: 'tx-1',
        walletId: 'w-1',
        categoryId: 'def-food',
        amount: amount,
        date: date,
        note: note,
      );

      final expense = Expense(
        id: 'tx-1',
        walletId: 'w-1',
        categoryId: 'def-food',
        amount: amount,
        date: date,
        note: note,
      );

      expect(income == expense, isFalse);

      String describe(Transaction t) => switch (t) {
        Income() => 'income',
        Expense() => 'expense',
        Transfer() => 'transfer',
      };

      expect(describe(income), equals('income'));
      expect(describe(expense), equals('expense'));
    });
  });
}
