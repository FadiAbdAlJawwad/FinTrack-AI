import '../../domain/money/currency_code.dart';

/// BR-30, OI-28: integer-only; Latin digits 0–9, '.' decimal separator, ',' every 3 integer digits, exactly currency.decimals fraction digits,
/// leading '-' for negative values; no currency symbol; no locale input, so Intl.defaultLocale cannot change the result.
String formatMinor(int minor, CurrencyCode currency) =>
    formatBigMinor(BigInt.from(minor), currency);

/// OI-4 (ADR-0009: ExactAmount.roundToMinor() returns BigInt): same rules for any BigInt; formatMinor delegates here.
String formatBigMinor(BigInt minor, CurrencyCode currency) {
  final negative = minor < BigInt.zero;
  final abs = minor.abs();
  final factor = BigInt.from(currency.minorFactor);
  final whole = abs ~/ factor;
  final fraction = (abs % factor).toString().padLeft(currency.decimals, '0');
  final grouped = _groupDigits(whole.toString());
  return '${negative ? '-' : ''}$grouped.$fraction';
}

String _groupDigits(String digits) {
  if (digits.length <= 3) return digits;
  final buffer = StringBuffer();
  final len = digits.length;
  final firstGroupLen = len % 3;
  if (firstGroupLen > 0) {
    buffer.write(digits.substring(0, firstGroupLen));
  }
  for (var i = firstGroupLen; i < len; i += 3) {
    if (buffer.isNotEmpty) {
      buffer.write(',');
    }
    buffer.write(digits.substring(i, i + 3));
  }
  return buffer.toString();
}
