import 'dart:math';

import 'package:intl/intl.dart';

import '../currency/app_currency.dart';

// Кэшированные форматтеры — создаются один раз, переиспользуются везде.
final _intFormatter = NumberFormat('#,##0', 'en_US');
final _decimalFormatter = NumberFormat('#,##0.00', 'en_US');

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
/// Примеры для USD: 0 → '$0', 12.5 → '$12.50', 1500 → '$1,500', 2500000 → '$2.50M'
/// Примеры для RUB: 0 → '0 ₽', 12.5 → '12.50 ₽', 1500 → '1,500 ₽'
String formatCurrencySmart(
  double value, {
  bool compact = false,
  AppCurrency currency = AppCurrency.usd,
}) {
  if (value.isNaN || value.isInfinite) {
    return _attachCurrencySymbol('0', currency);
  }
  final isNegative = value < 0;
  final absVal = value.abs();

  if (absVal >= 1000000) {
    final m = absVal / 1000000;
    return _attachCurrencySymbol(
      '${m.toStringAsFixed(m >= 10 ? 1 : 2)}M',
      currency,
      isNegative: isNegative,
    );
  }
  if (absVal >= 100000 || compact) {
    if (absVal >= 1000) {
      final k = absVal / 1000;
      return _attachCurrencySymbol(
        '${k.toStringAsFixed(k >= 100 ? 0 : 1)}k',
        currency,
        isNegative: isNegative,
      );
    }
  }
  if (currency.decimalDigits == 0) {
    return _attachCurrencySymbol(
      _intFormatter.format(absVal.round()),
      currency,
      isNegative: isNegative,
    );
  }
  if (absVal >= 10000) {
    return _attachCurrencySymbol(
      _intFormatter.format(absVal.round()),
      currency,
      isNegative: isNegative,
    );
  }
  if (absVal >= 1000) {
    final formatted = absVal % 1 == 0
        ? _intFormatter.format(absVal.round())
        : _decimalFormatter.format(absVal);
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
  return _attachCurrencySymbol(
    absVal.toStringAsFixed(2),
    currency,
    isNegative: isNegative,
  );
}

/// Точное форматирование суммы с учётом разделителей тысяч и знаков после запятой.
String formatCurrencyExact(
  double value, {
  AppCurrency currency = AppCurrency.usd,
}) {
  if (value.isNaN || value.isInfinite) {
    final fallback = currency.decimalDigits == 0 ? '0' : '0.00';
    return _attachCurrencySymbol(fallback, currency);
  }
  final isNegative = value < 0;
  final absVal = value.abs();
  final formatted = currency.decimalDigits == 0
      ? _intFormatter.format(absVal.round())
      : _decimalFormatter.format(absVal);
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
