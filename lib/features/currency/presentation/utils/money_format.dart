import '../../../../core/format/money_text.dart';
import '../../../../domain/money/currency_code.dart';
import '../../domain/models/app_currency.dart';

/// BR-30, OI-28: symbol first, then the core integer formatter (lib/core/format);
/// '-' before the symbol; Intl.defaultLocale does not change the result. Adapter
/// for AppCurrency call sites (B09-6, merged with B09-7).
String formatMoney(int minor, AppCurrency currency) {
  final digits = formatBigMinor(BigInt.from(minor).abs(), _codeOf(currency));
  return minor < 0 ? '-${currency.symbol}$digits' : '${currency.symbol}$digits';
}

CurrencyCode _codeOf(AppCurrency c) => switch (c) {
  AppCurrency.usd => CurrencyCode.usd,
  AppCurrency.jod => CurrencyCode.jod,
  AppCurrency.ils => CurrencyCode.ils,
};
