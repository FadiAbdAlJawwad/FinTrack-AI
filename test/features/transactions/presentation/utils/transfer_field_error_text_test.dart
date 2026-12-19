import 'dart:ui';

import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/features/transactions/presentation/utils/transaction_field_error_text.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AC-06.6 P-8 #38: transfer field errors map to their texts (en)', () {
    final loc = lookupAppLocalizations(const Locale('en'));
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.toWallet,
        TransactionFieldError.sameAsSource,
      ),
      equals(loc.transferSameWallet),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.toWallet,
        TransactionFieldError.sameAsSource,
      ),
      equals('Choose a wallet other than the source'),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.toWallet,
        TransactionFieldError.empty,
      ),
      equals(loc.walletFieldRequired),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.amountReceived,
        TransactionFieldError.empty,
      ),
      equals(loc.walletFieldRequired),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.amountReceived,
        TransactionFieldError.tooManyDecimals,
      ),
      equals(loc.amountTooManyDecimals),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.fee,
        TransactionFieldError.malformed,
      ),
      equals(loc.invalidAmount),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.fee,
        TransactionFieldError.notPositive,
      ),
      equals(loc.amountNotPositive),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.fee,
        TransactionFieldError.aboveMaximum,
      ),
      equals(loc.amountAboveMaximum),
    );
  });

  test('AC-06.6 #39: the Arabic transfer texts are the approved ones', () {
    final loc = lookupAppLocalizations(const Locale('ar'));
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.toWallet,
        TransactionFieldError.sameAsSource,
      ),
      equals('اختر محفظة غير محفظة المصدر'),
    );
    expect(loc.transferType, equals('تحويل'));
    expect(loc.transferFromWallet, equals('من المحفظة'));
    expect(loc.transferToWallet, equals('إلى المحفظة'));
    expect(loc.transferAmountSent, equals('المبلغ المرسل'));
    expect(loc.transferAmountReceived, equals('المبلغ المستلم'));
    expect(loc.transferFee, equals('الرسوم (اختياري)'));
  });
}
