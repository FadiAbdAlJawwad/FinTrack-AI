import 'currency_code.dart';
import 'money.dart';

/// Raw input cap, counted before trimming (OI-27 KR-2).
const int maxAmountInputLength = 32;

enum AmountError { empty, malformed, tooManyDecimals, aboveMaximum }

sealed class ParseMoneyResult {
  const ParseMoneyResult();
}

final class ParsedMoney extends ParseMoneyResult {
  const ParsedMoney(this.money);

  final Money money;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ParsedMoney &&
          runtimeType == other.runtimeType &&
          money == other.money;

  @override
  int get hashCode => money.hashCode;
}

final class InvalidAmount extends ParseMoneyResult {
  const InvalidAmount(this.error);

  final AmountError error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvalidAmount &&
          runtimeType == other.runtimeType &&
          error == other.error;

  @override
  int get hashCode => error.hashCode;
}

final RegExp _amountPattern = RegExp(r'^(\d*)(?:\.(\d*))?$');
final RegExp _leadingZeros = RegExp(r'^0+');

String _normalizeDigits(String text) {
  final buffer = StringBuffer();
  for (final unit in text.codeUnits) {
    if (unit >= 0x0660 && unit <= 0x0669) {
      buffer.writeCharCode(0x30 + (unit - 0x0660));
    } else if (unit >= 0x06F0 && unit <= 0x06F9) {
      buffer.writeCharCode(0x30 + (unit - 0x06F0));
    } else if (unit == 0x066B) {
      buffer.write('.');
    } else {
      buffer.writeCharCode(unit);
    }
  }
  return buffer.toString();
}

/// Parses an amount input string into [Money] for [currency].
///
/// Accepted digit sets: ASCII ('0'-'9'), Arabic-Indic (U+0660..U+0669), and
/// extended Arabic-Indic (U+06F0..U+06F9).
/// Accepted decimal separators: '.' and Arabic decimal separator (U+066B).
/// Grouping characters (e.g. ',' or U+066C) are not accepted and result in
/// [AmountError.malformed].
/// Raw input cap is 32 characters before trimming (OI-27 KR-2).
/// Entry bound is [maxMinorUnits] (10^12 minor units).
ParseMoneyResult parseMoney(String text, CurrencyCode currency) {
  if (text.length > maxAmountInputLength) {
    return const InvalidAmount(AmountError.malformed);
  }

  final trimmed = _normalizeDigits(text).trim();
  if (trimmed.isEmpty) {
    return const InvalidAmount(AmountError.empty);
  }
  if (trimmed == '.') {
    return const InvalidAmount(AmountError.malformed);
  }

  final match = _amountPattern.firstMatch(trimmed);
  if (match == null) {
    return const InvalidAmount(AmountError.malformed);
  }

  final whole = match.group(1)!;
  final fraction = match.group(2) ?? '';
  if (whole.isEmpty && fraction.isEmpty) {
    return const InvalidAmount(AmountError.empty);
  }

  if (fraction.length > currency.decimals) {
    return const InvalidAmount(AmountError.tooManyDecimals);
  }

  final trimmedWhole = whole.replaceFirst(_leadingZeros, '');
  if (trimmedWhole.length > 13) {
    return const InvalidAmount(AmountError.aboveMaximum);
  }

  final wholeValue = trimmedWhole.isEmpty ? 0 : int.parse(trimmedWhole);
  final fractionPadded = fraction.padRight(currency.decimals, '0');
  final fractionValue = fractionPadded.isEmpty ? 0 : int.parse(fractionPadded);
  final minor = wholeValue * currency.minorFactor + fractionValue;

  if (minor > maxMinorUnits) {
    return const InvalidAmount(AmountError.aboveMaximum);
  }

  return ParsedMoney(Money(minor, currency));
}
