import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:fin_track_ai/features/transactions/presentation/utils/transaction_texts.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final enLoc = lookupAppLocalizations(const Locale('en'));
  final arLoc = lookupAppLocalizations(const Locale('ar'));

  group('transferTexts', () {
    test('P-13 C1 #50: a transfer amount is the sent amount without sign', () {
      final sameCurrency = Transfer(
        id: 'x',
        fromWalletId: 'a',
        toWalletId: 'b',
        sent: Money(10000, CurrencyCode.ils),
        received: Money(10000, CurrencyCode.ils),
        date: LocalDate(2026, 12, 10),
      );
      expect(transactionAmountText(sameCurrency), '100.00 ILS');

      final crossCurrency = Transfer(
        id: 'y',
        fromWalletId: 'a',
        toWalletId: 'b',
        sent: Money(10000, CurrencyCode.usd),
        received: Money(36200, CurrencyCode.ils),
        fee: Money(200, CurrencyCode.usd),
        date: LocalDate(2026, 12, 10),
      );
      expect(transactionAmountText(crossCurrency), '100.00 USD');
    });

    test('P-13 C2 #51: the row title names both wallets; other types keep the category', () {
      final transfer = Transfer(
        id: 't',
        fromWalletId: 'a',
        toWalletId: 'b',
        sent: Money(100, CurrencyCode.usd),
        received: Money(100, CurrencyCode.usd),
        date: LocalDate(2026, 12, 10),
      );

      expect(
        transactionRowTitle(
          enLoc,
          transfer,
          categoryNames: const {},
          walletNames: const {'a': 'Cash', 'b': 'Bank'},
        ),
        'Cash to Bank',
      );

      expect(
        transactionRowTitle(
          enLoc,
          transfer,
          categoryNames: const {},
          walletNames: const {'a': 'Cash'},
        ),
        'Cash to ${enLoc.unknownWallet}',
      );

      final expense = Expense(
        id: 'e',
        walletId: 'a',
        categoryId: 'def-food',
        amount: Money(100, CurrencyCode.usd),
        date: LocalDate(2026, 12, 10),
      );
      expect(
        transactionRowTitle(
          enLoc,
          expense,
          categoryNames: const {'def-food': 'Food'},
          walletNames: const {},
        ),
        'Food',
      );

      expect(
        transactionRowTitle(
          arLoc,
          transfer,
          categoryNames: const {},
          walletNames: const {'a': 'Cash', 'b': 'Bank'},
        ),
        arLoc.transferListTitle('Cash', 'Bank'),
      );
    });
  });
}
