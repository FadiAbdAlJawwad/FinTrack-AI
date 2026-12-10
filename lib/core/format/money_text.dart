import '../../domain/money/currency_code.dart';

/// BR-30, OI-28: integer-only; Latin digits 0–9, '.' decimal separator, ',' every 3 integer digits, exactly currency.decimals fraction digits,
/// leading '-' for negative values; no currency symbol; no locale input, so Intl.defaultLocale cannot change the result.
String formatMinor(int minor, CurrencyCode currency) =>
    throw UnimplementedError('B09-5');

/// OI-4 (ADR-0009: ExactAmount.roundToMinor() returns BigInt): same rules for any BigInt; formatMinor delegates here.
String formatBigMinor(BigInt minor, CurrencyCode currency) =>
    throw UnimplementedError('B09-5');
