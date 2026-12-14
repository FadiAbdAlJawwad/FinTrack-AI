import '../../domain/time/local_date.dart';
import '../../l10n/app_localizations.dart';

/// Month name for month 1..12 in the UI language.
typedef MonthName = String Function(int month);

/// BR-32, AC-05.10: '`<day> <month name> <year>`', Gregorian, Latin digits, day without zero padding, year with 4 digits (for example '15 November 2026', '15 نوفمبر 2026').
String formatLocalDate(LocalDate date, MonthName monthName) =>
    '${date.day} ${monthName(date.month)} ${date.year.toString().padLeft(4, '0')}';

/// BR-32: month 1..12 → the ARB getter monthJanuary..monthDecember of [l10n] (Arabic: يناير … ديسمبر). month outside 1..12 → ArgumentError.
String monthNameOf(AppLocalizations l10n, int month) {
  switch (month) {
    case 1:
      return l10n.monthJanuary;
    case 2:
      return l10n.monthFebruary;
    case 3:
      return l10n.monthMarch;
    case 4:
      return l10n.monthApril;
    case 5:
      return l10n.monthMay;
    case 6:
      return l10n.monthJune;
    case 7:
      return l10n.monthJuly;
    case 8:
      return l10n.monthAugust;
    case 9:
      return l10n.monthSeptember;
    case 10:
      return l10n.monthOctober;
    case 11:
      return l10n.monthNovember;
    case 12:
      return l10n.monthDecember;
    default:
      throw ArgumentError.value(month, 'month', 'must be 1..12');
  }
}
