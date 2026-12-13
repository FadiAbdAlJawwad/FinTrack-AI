import 'dart:ui';

import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/features/transactions/presentation/utils/transaction_field_error_text.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('P-6 AC-05.2..AC-05.6 #59: each field error maps to its text (en)', () {
    final loc = lookupAppLocalizations(const Locale('en'));
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.type,
        TransactionFieldError.empty,
      ),
      equals(loc.txTypeRequired),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.amount,
        TransactionFieldError.empty,
      ),
      equals(loc.walletFieldRequired),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.wallet,
        TransactionFieldError.empty,
      ),
      equals(loc.walletFieldRequired),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.category,
        TransactionFieldError.empty,
      ),
      equals(loc.walletFieldRequired),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.date,
        TransactionFieldError.empty,
      ),
      equals(loc.walletFieldRequired),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.amount,
        TransactionFieldError.notPositive,
      ),
      equals(loc.amountNotPositive),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.amount,
        TransactionFieldError.malformed,
      ),
      equals(loc.invalidAmount),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.amount,
        TransactionFieldError.tooManyDecimals,
      ),
      equals(loc.amountTooManyDecimals),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.amount,
        TransactionFieldError.aboveMaximum,
      ),
      equals(loc.amountAboveMaximum),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.wallet,
        TransactionFieldError.archived,
      ),
      equals(loc.walletArchived),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.category,
        TransactionFieldError.wrongType,
      ),
      equals(loc.categoryWrongType),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.date,
        TransactionFieldError.inFuture,
      ),
      equals(loc.dateInFuture),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.note,
        TransactionFieldError.tooLong,
      ),
      equals(loc.noteTooLong),
    );
  });

  test('AC-05.5 AC-05.11 #60: the Arabic texts are the approved ones', () {
    final loc = lookupAppLocalizations(const Locale('ar'));
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.date,
        TransactionFieldError.inFuture,
      ),
      equals('لا يمكن أن يكون التاريخ في المستقبل'),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.note,
        TransactionFieldError.tooLong,
      ),
      equals('الملاحظة أطول من 500 حرف'),
    );
    expect(
      transactionFieldErrorText(
        loc,
        TransactionField.type,
        TransactionFieldError.empty,
      ),
      equals('اختر دخلًا أو مصروفًا'),
    );
  });
}
