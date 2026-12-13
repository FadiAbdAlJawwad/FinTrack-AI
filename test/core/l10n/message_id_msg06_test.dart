import 'dart:ui';

import 'package:fin_track_ai/core/l10n/message_id.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('MSG-06 #61: messageText for msg06 is the overdraft confirmation in en and ar', () {
    final locEn = lookupAppLocalizations(const Locale('en'));
    expect(
      messageText(locEn, MessageId.msg06),
      equals(locEn.overdraftConfirmMessage),
    );
    expect(
      messageText(locEn, MessageId.msg06),
      equals('This amount is more than the wallet balance. Save anyway?'),
    );

    final locAr = lookupAppLocalizations(const Locale('ar'));
    expect(
      messageText(locAr, MessageId.msg06),
      equals('هذا المبلغ أكبر من رصيد المحفظة. هل تريد الحفظ على أي حال؟'),
    );
  });
}
