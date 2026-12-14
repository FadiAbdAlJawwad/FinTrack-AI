import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/overdraft.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('checkOverdraft for Transfer', () {
    final date = LocalDate(2026, 11, 15);

    Transfer transfer({required Money sent, Money? received, Money? fee}) =>
        Transfer(
          id: 'tr-1',
          fromWalletId: 'w-1',
          toWalletId: 'w-2',
          sent: sent,
          received: received ?? sent,
          fee: fee,
          date: date,
          note: null,
        );

    test(
      'AC-06.8 R-11 #17: sent plus fee above the balance needs confirmation',
      () {
        expect(
          checkOverdraft(
            transfer(
              sent: const Money(900, CurrencyCode.usd),
              fee: const Money(200, CurrencyCode.usd),
            ),
            const Money(1000, CurrencyCode.usd),
          ),
          equals(OverdraftCheck.needsConfirmation),
        );
        expect(
          checkOverdraft(
            transfer(sent: const Money(1001, CurrencyCode.usd)),
            const Money(1000, CurrencyCode.usd),
          ),
          equals(OverdraftCheck.needsConfirmation),
        );
        expect(
          checkOverdraft(
            transfer(sent: const Money(1, CurrencyCode.usd)),
            const Money(-500, CurrencyCode.usd),
          ),
          equals(OverdraftCheck.needsConfirmation),
        );
      },
    );

    test('R-11 #18: sent plus fee equal to or below the balance is clear', () {
      expect(
        checkOverdraft(
          transfer(
            sent: const Money(800, CurrencyCode.usd),
            fee: const Money(200, CurrencyCode.usd),
          ),
          const Money(1000, CurrencyCode.usd),
        ),
        equals(OverdraftCheck.clear),
      );
      expect(
        checkOverdraft(
          transfer(sent: const Money(1000, CurrencyCode.usd)),
          const Money(1000, CurrencyCode.usd),
        ),
        equals(OverdraftCheck.clear),
      );
      expect(
        checkOverdraft(
          transfer(
            sent: const Money(500, CurrencyCode.usd),
            fee: const Money(100, CurrencyCode.usd),
          ),
          const Money(1000, CurrencyCode.usd),
        ),
        equals(OverdraftCheck.clear),
      );
    });

    test(
      'R-11 #19: only the source currency counts; a currency mismatch throws',
      () {
        expect(
          checkOverdraft(
            transfer(
              sent: const Money(1000, CurrencyCode.usd),
              received: const Money(3620, CurrencyCode.ils),
            ),
            const Money(1000, CurrencyCode.usd),
          ),
          equals(OverdraftCheck.clear),
        );
        expect(
          () => checkOverdraft(
            transfer(
              sent: const Money(1000, CurrencyCode.usd),
              received: const Money(3620, CurrencyCode.ils),
              fee: const Money(100, CurrencyCode.usd),
            ),
            const Money(5000, CurrencyCode.ils),
          ),
          throwsArgumentError,
        );
      },
    );
  });
}
