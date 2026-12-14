import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/overdraft.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('checkOverdraft', () {
    final date = LocalDate(2026, 11, 15);

    Expense expense(int minor, CurrencyCode currency) => Expense(
      id: 'tx-1',
      walletId: 'w-1',
      categoryId: 'def-food',
      amount: Money(minor, currency),
      date: date,
      note: null,
    );

    Income income(int minor, CurrencyCode currency) => Income(
      id: 'tx-1',
      walletId: 'w-1',
      categoryId: 'def-salary',
      amount: Money(minor, currency),
      date: date,
      note: null,
    );

    test(
      'AC-05.6 R-11 #23: an expense above the balance needs confirmation',
      () {
        expect(
          checkOverdraft(
            expense(1500, CurrencyCode.usd),
            const Money(1000, CurrencyCode.usd),
          ),
          equals(OverdraftCheck.needsConfirmation),
        );
        expect(
          checkOverdraft(
            expense(1, CurrencyCode.usd),
            const Money(-500, CurrencyCode.usd),
          ),
          equals(OverdraftCheck.needsConfirmation),
        );
        expect(
          checkOverdraft(
            expense(1, CurrencyCode.usd),
            const Money(0, CurrencyCode.usd),
          ),
          equals(OverdraftCheck.needsConfirmation),
        );
      },
    );

    test('R-11 #24: an expense equal to or below the balance is clear', () {
      expect(
        checkOverdraft(
          expense(1000, CurrencyCode.usd),
          const Money(1000, CurrencyCode.usd),
        ),
        equals(OverdraftCheck.clear),
      );
      expect(
        checkOverdraft(
          expense(999, CurrencyCode.usd),
          const Money(1000, CurrencyCode.usd),
        ),
        equals(OverdraftCheck.clear),
      );
    });

    test('R-11 #25: income is always clear; a currency mismatch throws', () {
      expect(
        checkOverdraft(
          income(1500, CurrencyCode.usd),
          const Money(1000, CurrencyCode.usd),
        ),
        equals(OverdraftCheck.clear),
      );
      expect(
        checkOverdraft(
          income(1, CurrencyCode.usd),
          const Money(-500, CurrencyCode.usd),
        ),
        equals(OverdraftCheck.clear),
      );
      expect(
        () => checkOverdraft(
          expense(1, CurrencyCode.ils),
          const Money(1000, CurrencyCode.usd),
        ),
        throwsArgumentError,
      );
    });
  });
}
