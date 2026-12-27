import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/note.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Transfer', () {
    test('AC-06.1 #1: a same-currency transfer keeps its fields', () {
      final noteResult = Note.parse('rent share');
      final note = (noteResult as ValidNote).value;
      const sent = Money(10000, CurrencyCode.ils);
      const received = Money(10000, CurrencyCode.ils);
      final date = LocalDate(2026, 12, 1);

      final transfer1 = Transfer(
        id: 'tr-1',
        fromWalletId: 'w-a',
        toWalletId: 'w-b',
        sent: sent,
        received: received,
        date: date,
        note: note,
      );

      expect(transfer1.id, equals('tr-1'));
      expect(transfer1.fromWalletId, equals('w-a'));
      expect(transfer1.toWalletId, equals('w-b'));
      expect(transfer1.sent, equals(sent));
      expect(transfer1.received, equals(received));
      expect(transfer1.fee, isNull);
      expect(transfer1.date, equals(date));
      expect(transfer1.note, equals(note));

      final transfer2 = Transfer(
        id: 'tr-1',
        fromWalletId: 'w-a',
        toWalletId: 'w-b',
        sent: sent,
        received: received,
        date: date,
        note: note,
      );
      expect(transfer1, equals(transfer2));
      expect(transfer1.hashCode, equals(transfer2.hashCode));

      final transferDifferentToWallet = Transfer(
        id: 'tr-1',
        fromWalletId: 'w-a',
        toWalletId: 'w-c',
        sent: sent,
        received: received,
        date: date,
        note: note,
      );
      expect(transfer1 == transferDifferentToWallet, isFalse);
    });

    test('AC-06.2 #2: a cross-currency transfer keeps both amounts', () {
      const sent = Money(10000, CurrencyCode.usd);
      const received = Money(36200, CurrencyCode.ils);
      final date = LocalDate(2026, 12, 1);

      final transfer = Transfer(
        id: 'tr-1',
        fromWalletId: 'w-a',
        toWalletId: 'w-b',
        sent: sent,
        received: received,
        date: date,
      );

      expect(transfer.sent, equals(sent));
      expect(transfer.received, equals(received));
    });

    test('I-01 #3: a zero or negative sent or received amount throws ArgumentError', () {
      const zeroIls = Money(0, CurrencyCode.ils);
      const negIls = Money(-1, CurrencyCode.ils);
      const posIls = Money(10000, CurrencyCode.ils);
      const posUsd = Money(100, CurrencyCode.usd);
      final date = LocalDate(2026, 12, 1);

      expect(
        () => Transfer(
          id: 'tr-1',
          fromWalletId: 'w-a',
          toWalletId: 'w-b',
          sent: zeroIls,
          received: zeroIls,
          date: date,
        ),
        throwsArgumentError,
      );

      expect(
        () => Transfer(
          id: 'tr-1',
          fromWalletId: 'w-a',
          toWalletId: 'w-b',
          sent: negIls,
          received: negIls,
          date: date,
        ),
        throwsArgumentError,
      );

      expect(
        () => Transfer(
          id: 'tr-1',
          fromWalletId: 'w-a',
          toWalletId: 'w-b',
          sent: zeroIls,
          received: posIls,
          date: date,
        ),
        throwsArgumentError,
      );

      expect(
        () => Transfer(
          id: 'tr-1',
          fromWalletId: 'w-a',
          toWalletId: 'w-b',
          sent: posUsd,
          received: zeroIls,
          date: date,
        ),
        throwsArgumentError,
      );
    });

    test(
      'I-04 #4: the same wallet as source and destination throws ArgumentError',
      () {
        const sent = Money(10000, CurrencyCode.ils);
        const received = Money(10000, CurrencyCode.ils);
        final date = LocalDate(2026, 12, 1);

        expect(
          () => Transfer(
            id: 'tr-1',
            fromWalletId: 'w-a',
            toWalletId: 'w-a',
            sent: sent,
            received: received,
            date: date,
          ),
          throwsArgumentError,
        );
      },
    );

    test('I-05 #5: a same-currency transfer with received different from sent throws ArgumentError', () {
      const sent = Money(10000, CurrencyCode.ils);
      const received = Money(9900, CurrencyCode.ils);
      final date = LocalDate(2026, 12, 1);

      expect(
        () => Transfer(
          id: 'tr-1',
          fromWalletId: 'w-a',
          toWalletId: 'w-b',
          sent: sent,
          received: received,
          date: date,
        ),
        throwsArgumentError,
      );
    });

    test('AC-06.4 #6: a fee is kept in the source currency; zero, negative or another currency throws', () {
      const sent = Money(10000, CurrencyCode.usd);
      const received = Money(36200, CurrencyCode.ils);
      const validFee = Money(200, CurrencyCode.usd);
      final date = LocalDate(2026, 12, 1);

      final transfer = Transfer(
        id: 'tr-1',
        fromWalletId: 'w-a',
        toWalletId: 'w-b',
        sent: sent,
        received: received,
        fee: validFee,
        date: date,
      );
      expect(transfer.fee, equals(validFee));

      const zeroFee = Money(0, CurrencyCode.usd);
      const negFee = Money(-1, CurrencyCode.usd);
      const ilsFee = Money(200, CurrencyCode.ils);

      expect(
        () => Transfer(
          id: 'tr-1',
          fromWalletId: 'w-a',
          toWalletId: 'w-b',
          sent: sent,
          received: received,
          fee: zeroFee,
          date: date,
        ),
        throwsArgumentError,
      );

      expect(
        () => Transfer(
          id: 'tr-1',
          fromWalletId: 'w-a',
          toWalletId: 'w-b',
          sent: sent,
          received: received,
          fee: negFee,
          date: date,
        ),
        throwsArgumentError,
      );

      expect(
        () => Transfer(
          id: 'tr-1',
          fromWalletId: 'w-a',
          toWalletId: 'w-b',
          sent: sent,
          received: received,
          fee: ilsFee,
          date: date,
        ),
        throwsArgumentError,
      );
    });

    test(
      'M2 M3 #7: a fee is an Expense with transferId; Transfer is a third kind',
      () {
        const amount = Money(250, CurrencyCode.ils);
        final date = LocalDate(2026, 12, 1);

        final feeExpense = Expense(
          id: 'fee-1',
          walletId: 'w-a',
          categoryId: 'sys-fees',
          amount: amount,
          date: date,
          transferId: 'tr-1',
        );

        expect(feeExpense.transferId, equals('tr-1'));

        final plainExpense = Expense(
          id: 'fee-1',
          walletId: 'w-a',
          categoryId: 'sys-fees',
          amount: amount,
          date: date,
        );

        expect(feeExpense == plainExpense, isFalse);

        final transfer = Transfer(
          id: 'tr-1',
          fromWalletId: 'w-a',
          toWalletId: 'w-b',
          sent: amount,
          received: amount,
          date: date,
        );

        String describe(Transaction t) => switch (t) {
          Income() => 'income',
          Expense() => 'expense',
          Transfer() => 'transfer',
        };

        expect(describe(transfer), equals('transfer'));
      },
    );
  });
}
