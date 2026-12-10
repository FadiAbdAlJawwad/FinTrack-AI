import 'dart:ui';

import 'package:fin_track_ai/core/format/date_text.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatLocalDate', () {
    test('AC-05.10 #31: Arabic and English month names with Latin digits', () {
      final ar = lookupAppLocalizations(const Locale('ar'));
      final en = lookupAppLocalizations(const Locale('en'));
      final date = LocalDate(2026, 11, 15);

      expect(
        formatLocalDate(date, (m) => monthNameOf(ar, m)),
        '15 نوفمبر 2026',
      );
      expect(
        formatLocalDate(date, (m) => monthNameOf(en, m)),
        '15 November 2026',
      );
    });

    test('BR-32 #32: all twelve months and no zero padding', () {
      final en = lookupAppLocalizations(const Locale('en'));
      final ar = lookupAppLocalizations(const Locale('ar'));

      final enMonths = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ];
      final arMonths = [
        'يناير',
        'فبراير',
        'مارس',
        'أبريل',
        'مايو',
        'يونيو',
        'يوليو',
        'أغسطس',
        'سبتمبر',
        'أكتوبر',
        'نوفمبر',
        'ديسمبر',
      ];

      for (var i = 1; i <= 12; i++) {
        final date = LocalDate(2026, i, 5);
        expect(
          formatLocalDate(date, (m) => monthNameOf(en, m)),
          '5 ${enMonths[i - 1]} 2026',
        );
        expect(
          formatLocalDate(date, (m) => monthNameOf(ar, m)),
          '5 ${arMonths[i - 1]} 2026',
        );
      }

      expect(() => monthNameOf(en, 0), throwsArgumentError);
      expect(() => monthNameOf(en, 13), throwsArgumentError);
    });
  });
}
