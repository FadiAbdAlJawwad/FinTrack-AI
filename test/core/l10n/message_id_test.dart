import 'dart:ui';

import 'package:fin_track_ai/core/l10n/message_id.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('M1 MSG-16 en messageText for msg16 matches English unknownError', () {
    final loc = lookupAppLocalizations(const Locale('en'));
    expect(messageText(loc, MessageId.msg16), equals(loc.unknownError));
  });

  test('M2 MSG-16 ar messageText for msg16 matches Arabic unknownError', () {
    final loc = lookupAppLocalizations(const Locale('ar'));
    expect(messageText(loc, MessageId.msg16), equals(loc.unknownError));
  });
}
