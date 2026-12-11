import 'dart:math';

import 'package:intl/intl.dart';

import '../currency/app_currency.dart';

// Кэшированные форматтеры по локали — создаются один раз, переиспользуются везде.
final Map<String, NumberFormat> _intFormatters = <String, NumberFormat>{};
final Map<String, NumberFormat> _decimalFormatters = <String, NumberFormat>{};

String _resolveNumberLocale(String? locale) {
  final clean = locale?.trim();
  if (clean == null || clean.isEmpty) return 'en_US';
  if (clean == 'ru') return 'ru_RU';
  if (clean == 'en') return 'en_US';
  return clean;
}

NumberFormat _intFormatterFor(String locale) => _intFormatters.putIfAbsent(
      locale,
      () => NumberFormat('#,##0', locale),
    );

NumberFormat _decimalFormatterFor(String locale) =>
    _decimalFormatters.putIfAbsent(
      locale,
      () => NumberFormat('#,##0.00', locale),
    );

String _formatLocalizedNumber(
  NumberFormat formatter,
  num value, {
  required bool isRuLocale,
}) {
  final formatted = formatter.format(value);
  return isRuLocale ? formatted.replaceAll('\u00A0', ' ') : formatted;
}

String _attachCurrencySymbol(
  String numberPart,
  AppCurrency currency, {
  bool isNegative = false,
}) {
  final sign = isNegative ? '-' : '';
  final sep = currency.spaceBetween ? ' ' : '';
  if (currency.symbolOnRight) {
    return '$sign$numberPart$sep${currency.symbol}';
  }
  return '$sign${currency.symbol}$sep$numberPart';
}

/// Форматирует сумму в выбранной валюте с умным выбором представления
/// (целое, с долями, тысячи/миллионы).
///
/// Примеры для USD (`en_US`): 0 → '$0', 12.5 → '$12.50', 1500 → '$1,500', 2500000 → '$2.50M'
/// Примеры для RUB (`ru_RU`): 1500.5 → '1 500,50 ₽', 150000 → '150 тыс. ₽'
String formatCurrencySmart(
  double value, {
  bool compact = false,
  AppCurrency currency = AppCurrency.usd,
  String? locale,
}) {
  final effectiveLocale = _resolveNumberLocale(locale);
  final isRuLocale = effectiveLocale.startsWith('ru');

  if (value.isNaN || value.isInfinite) {
    return _attachCurrencySymbol('0', currency);
  }
  final isNegative = value < 0;
  final absVal = value.abs();

  if (absVal >= 1000000) {
    final m = absVal / 1000000;
    final raw = m.toStringAsFixed(m >= 10 ? 1 : 2);
    final numPart = isRuLocale ? '${raw.replaceAll('.', ',')} млн' : '${raw}M';
    return _attachCurrencySymbol(
      numPart,
      currency,
      isNegative: isNegative,
    );
  }
  if (absVal >= 100000 || compact) {
    if (absVal >= 1000) {
      final k = absVal / 1000;
      final raw = k.toStringAsFixed(k >= 100 ? 0 : 1);
      final numPart =
          isRuLocale ? '${raw.replaceAll('.', ',')} тыс.' : '${raw}k';
      return _attachCurrencySymbol(
        numPart,
        currency,
        isNegative: isNegative,
      );
    }
  }
  if (currency.decimalDigits == 0) {
    return _attachCurrencySymbol(
      _formatLocalizedNumber(
        _intFormatterFor(effectiveLocale),
        absVal.round(),
        isRuLocale: isRuLocale,
      ),
      currency,
      isNegative: isNegative,
    );
  }
  if (absVal >= 10000) {
    return _attachCurrencySymbol(
      _formatLocalizedNumber(
        _intFormatterFor(effectiveLocale),
        absVal.round(),
        isRuLocale: isRuLocale,
      ),
      currency,
      isNegative: isNegative,
    );
  }
  if (absVal >= 1000) {
    final formatted = absVal % 1 == 0
        ? _formatLocalizedNumber(
            _intFormatterFor(effectiveLocale),
            absVal.round(),
            isRuLocale: isRuLocale,
          )
        : _formatLocalizedNumber(
            _decimalFormatterFor(effectiveLocale),
            absVal,
            isRuLocale: isRuLocale,
          );
    return _attachCurrencySymbol(
      formatted,
      currency,
      isNegative: isNegative,
    );
  }
  if (absVal % 1 == 0) {
    return _attachCurrencySymbol(
      '${absVal.toInt()}',
      currency,
      isNegative: isNegative,
    );
  }
  final small = absVal.toStringAsFixed(2);
  return _attachCurrencySymbol(
    isRuLocale ? small.replaceAll('.', ',') : small,
    currency,
    isNegative: isNegative,
  );
}

/// Точное форматирование суммы с учётом разделителей тысяч и знаков после запятой.
String formatCurrencyExact(
  double value, {
  AppCurrency currency = AppCurrency.usd,
  String? locale,
}) {
  final effectiveLocale = _resolveNumberLocale(locale);
  final isRuLocale = effectiveLocale.startsWith('ru');
  if (value.isNaN || value.isInfinite) {
    final fallback = currency.decimalDigits == 0
        ? '0'
        : (isRuLocale ? '0,00' : '0.00');
    return _attachCurrencySymbol(fallback, currency);
  }
  final isNegative = value < 0;
  final absVal = value.abs();
  final formatted = currency.decimalDigits == 0
      ? _formatLocalizedNumber(
          _intFormatterFor(effectiveLocale),
          absVal.round(),
          isRuLocale: isRuLocale,
        )
      : _formatLocalizedNumber(
          _decimalFormatterFor(effectiveLocale),
          absVal,
          isRuLocale: isRuLocale,
        );
  return _attachCurrencySymbol(
    formatted,
    currency,
    isNegative: isNegative,
  );
}

/// Простое форматирование цены в USD вида `$12.50` с разделителями тысяч.
String formatUsd(double value) {
  return formatCurrencyExact(value, currency: AppCurrency.usd);
}

/// Генерирует криптостойкий 6-символьный код приглашения (A-Z без O,I + цифры без 0,1).
String generateInviteCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rng = Random.secure();
  return List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
}
