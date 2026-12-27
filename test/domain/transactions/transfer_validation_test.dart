import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:fin_track_ai/domain/transactions/transfer_validation.dart';
import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = LocalDate(2026, 11, 15);
  final date = LocalDate(2026, 11, 15);

  final wIls = Wallet(
    id: 'w-ils',
    name: (WalletName.parse('Main ILS') as ValidWalletName).value,
    kind: WalletKind.cash,
    openingBalance: const Money(0, CurrencyCode.ils),
    status: WalletStatus.active,
    createdOn: LocalDate(2026, 1, 1),
    hasTransactions: false,
  );

  final wIls2 = Wallet(
    id: 'w-ils2',
    name: (WalletName.parse('Second ILS') as ValidWalletName).value,
    kind: WalletKind.cash,
    openingBalance: const Money(0, CurrencyCode.ils),
    status: WalletStatus.active,
    createdOn: LocalDate(2026, 1, 1),
    hasTransactions: false,
  );

  final wUsd = Wallet(
    id: 'w-usd',
    name: (WalletName.parse('USD Wallet') as ValidWalletName).value,
    kind: WalletKind.cash,
    openingBalance: const Money(0, CurrencyCode.usd),
    status: WalletStatus.active,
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

  final wOld = Wallet(
    id: 'w-old',
    name: (WalletName.parse('Old ILS') as ValidWalletName).value,
    kind: WalletKind.cash,
    openingBalance: const Money(0, CurrencyCode.ils),
    status: WalletStatus.archived,
    createdOn: LocalDate(2026, 1, 1),
    hasTransactions: false,
  );

  final wOld2 = Wallet(
    id: 'w-old2',
    name: (WalletName.parse('Old ILS 2') as ValidWalletName).value,
    kind: WalletKind.cash,
    openingBalance: const Money(0, CurrencyCode.ils),
    status: WalletStatus.archived,
    createdOn: LocalDate(2026, 1, 1),
    hasTransactions: false,
  );

  group('validateTransfer', () {
    test(
      'AC-06.1 #8: a same-currency transfer is valid and received equals sent',
      () {
        final result = validateTransfer(
          id: 'tx-1',
          from: wIls,
          to: wIls2,
          amountText: '100',
          receivedText: '999',
          date: date,
          today: today,
        );
        expect(
          result,
          ValidTransfer(
            Transfer(
              id: 'tx-1',
              fromWalletId: 'w-ils',
              toWalletId: 'w-ils2',
              sent: const Money(10000, CurrencyCode.ils),
              received: const Money(10000, CurrencyCode.ils),
              fee: null,
              date: date,
              note: null,
            ),
          ),
        );
      },
    );

    test('AC-06.2 #9: a cross-currency transfer keeps the received amount', () {
      final result = validateTransfer(
        id: 'tx-1',
        from: wUsd,
        to: wIls,
        amountText: '100',
        receivedText: '362.00',
        date: date,
        today: today,
      );
      expect(
        result,
        ValidTransfer(
          Transfer(
            id: 'tx-1',
            fromWalletId: 'w-usd',
            toWalletId: 'w-ils',
            sent: const Money(10000, CurrencyCode.usd),
            received: const Money(36200, CurrencyCode.ils),
            fee: null,
            date: date,
            note: null,
          ),
        ),
      );
    });

    test('AC-06.4 #10: a fee is parsed in the source currency; blank or 0 is no fee', () {
      final resFee = validateTransfer(
        id: 'tx-1',
        from: wUsd,
        to: wIls,
        amountText: '100',
        receivedText: '362',
        feeText: '2',
        date: date,
        today: today,
      );
      expect(
        resFee,
        ValidTransfer(
          Transfer(
            id: 'tx-1',
            fromWalletId: 'w-usd',
            toWalletId: 'w-ils',
            sent: const Money(10000, CurrencyCode.usd),
            received: const Money(36200, CurrencyCode.ils),
            fee: const Money(200, CurrencyCode.usd),
            date: date,
            note: null,
          ),
        ),
      );

      for (final feeStr in ['', '0']) {
        final resNoFee = validateTransfer(
          id: 'tx-1',
          from: wUsd,
          to: wIls,
          amountText: '100',
          receivedText: '362',
          feeText: feeStr,
          date: date,
          today: today,
        );
        expect(
          resNoFee,
          ValidTransfer(
            Transfer(
              id: 'tx-1',
              fromWalletId: 'w-usd',
              toWalletId: 'w-ils',
              sent: const Money(10000, CurrencyCode.usd),
              received: const Money(36200, CurrencyCode.ils),
              fee: null,
              date: date,
              note: null,
            ),
          ),
        );
      }
    });

    test(
      'AC-06.6 #11: the same wallet as source and destination is invalid',
      () {
        final result = validateTransfer(
          id: 'tx-1',
          from: wIls,
          to: wIls,
          amountText: '100',
          date: date,
          today: today,
        );
        expect(
          result,
          const InvalidTransfer({
            TransactionField.toWallet: TransactionFieldError.sameAsSource,
          }),
        );
      },
    );

    test('AC-06.7 #12: cross-currency with no received amount is invalid', () {
      for (final receivedStr in [null, '  ']) {
        final result = validateTransfer(
          id: 'tx-1',
          from: wUsd,
          to: wIls,
          amountText: '100',
          receivedText: receivedStr,
          date: date,
          today: today,
        );
        expect(
          result,
          const InvalidTransfer({
            TransactionField.amountReceived: TransactionFieldError.empty,
          }),
        );
      }
    });

    test('BR-06 #13: each missing field is invalid at once', () {
      final result = validateTransfer(
        id: 'tx-1',
        from: null,
        to: null,
        amountText: null,
        receivedText: null,
        feeText: null,
        date: null,
        today: today,
      );
      expect(
        result,
        const InvalidTransfer({
          TransactionField.wallet: TransactionFieldError.empty,
          TransactionField.toWallet: TransactionFieldError.empty,
          TransactionField.amount: TransactionFieldError.empty,
          TransactionField.date: TransactionFieldError.empty,
        }),
      );
    });

    test(
      'AC-06.2 #14: received amount errors use the destination currency',
      () {
        for (final text in ['-5', '0']) {
          final res = validateTransfer(
            id: 'tx-1',
            from: wUsd,
            to: wIls,
            amountText: '100',
            receivedText: text,
            date: date,
            today: today,
          );
          expect(
            res,
            const InvalidTransfer({
              TransactionField.amountReceived:
                  TransactionFieldError.notPositive,
            }),
          );
        }

        final resTooManyDec = validateTransfer(
          id: 'tx-1',
          from: wUsd,
          to: wIls,
          amountText: '100',
          receivedText: '1.234',
          date: date,
          today: today,
        );
        expect(
          resTooManyDec,
          const InvalidTransfer({
            TransactionField.amountReceived:
                TransactionFieldError.tooManyDecimals,
          }),
        );

        final resMalformed = validateTransfer(
          id: 'tx-1',
          from: wUsd,
          to: wIls,
          amountText: '100',
          receivedText: 'abc',
          date: date,
          today: today,
        );
        expect(
          resMalformed,
          const InvalidTransfer({
            TransactionField.amountReceived: TransactionFieldError.malformed,
          }),
        );

        final resJodValid = validateTransfer(
          id: 'tx-1',
          from: wUsd,
          to: wJod,
          amountText: '100',
          receivedText: '1.234',
          date: date,
          today: today,
        );
        expect(
          resJodValid,
          ValidTransfer(
            Transfer(
              id: 'tx-1',
              fromWalletId: 'w-usd',
              toWalletId: 'w-jod',
              sent: const Money(10000, CurrencyCode.usd),
              received: const Money(1234, CurrencyCode.jod),
              fee: null,
              date: date,
              note: null,
            ),
          ),
        );
      },
    );

    test('AC-06.4 #15: fee errors use the source currency', () {
      final resNotPositive = validateTransfer(
        id: 'tx-1',
        from: wUsd,
        to: wIls,
        amountText: '100',
        receivedText: '362',
        feeText: '-1',
        date: date,
        today: today,
      );
      expect(
        resNotPositive,
        const InvalidTransfer({
          TransactionField.fee: TransactionFieldError.notPositive,
        }),
      );

      final resTooManyDec = validateTransfer(
        id: 'tx-1',
        from: wUsd,
        to: wIls,
        amountText: '100',
        receivedText: '362',
        feeText: '1.234',
        date: date,
        today: today,
      );
      expect(
        resTooManyDec,
        const InvalidTransfer({
          TransactionField.fee: TransactionFieldError.tooManyDecimals,
        }),
      );

      final resMalformed = validateTransfer(
        id: 'tx-1',
        from: wUsd,
        to: wIls,
        amountText: '100',
        receivedText: '362',
        feeText: 'x',
        date: date,
        today: today,
      );
      expect(
        resMalformed,
        const InvalidTransfer({
          TransactionField.fee: TransactionFieldError.malformed,
        }),
      );

      final resAboveMax = validateTransfer(
        id: 'tx-1',
        from: wUsd,
        to: wIls,
        amountText: '100',
        receivedText: '362',
        feeText: '10000000000.01',
        date: date,
        today: today,
      );
      expect(
        resAboveMax,
        const InvalidTransfer({
          TransactionField.fee: TransactionFieldError.aboveMaximum,
        }),
      );
    });

    test('I-13 I-09 #16: archived wallets, a future date and a long note are invalid', () {
      final futureDate = LocalDate(2026, 11, 16);
      final result = validateTransfer(
        id: 'tx-1',
        from: wOld,
        to: wOld2,
        amountText: '100',
        date: futureDate,
        noteText: 'a' * 501,
        today: today,
      );
      expect(
        result,
        const InvalidTransfer({
          TransactionField.wallet: TransactionFieldError.archived,
          TransactionField.toWallet: TransactionFieldError.archived,
          TransactionField.date: TransactionFieldError.inFuture,
          TransactionField.note: TransactionFieldError.tooLong,
        }),
      );
    });
  });
}
