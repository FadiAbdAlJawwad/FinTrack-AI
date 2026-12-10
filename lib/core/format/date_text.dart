import '../../domain/time/local_date.dart';
import '../../l10n/app_localizations.dart';

/// Month name for month 1..12 in the UI language.
typedef MonthName = String Function(int month);

/// BR-32, AC-05.10: '`<day> <month name> <year>`', Gregorian, Latin digits, day without zero padding, year with 4 digits (for example '15 November 2026', '15 نوفمبر 2026').
String formatLocalDate(LocalDate date, MonthName monthName) =>
    throw UnimplementedError('B09-5');

/// BR-32: month 1..12 → the ARB getter monthJanuary..monthDecember of [l10n] (Arabic: يناير … ديسمبر). month outside 1..12 → ArgumentError.
String monthNameOf(AppLocalizations l10n, int month) =>
    throw UnimplementedError('B09-5');
