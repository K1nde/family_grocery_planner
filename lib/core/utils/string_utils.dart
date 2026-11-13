import 'dart:math';

import 'package:intl/intl.dart';

// Кэшированные форматтеры — создаются один раз, переиспользуются везде.
final _intFormatter = NumberFormat('#,##0', 'en_US');
final _decimalFormatter = NumberFormat('#,##0.00', 'en_US');

/// Форматирует сумму в USD с умным выбором представления
/// (целое, с центами, тысячи/миллионы).
///
/// Пример: 0 → '$0', 12.5 → '$12.50', 1500 → '$1,500', 2500000 → '$2.50M'
String formatCurrencySmart(double value, {bool compact = false}) {
  if (value.isNaN || value.isInfinite) return r'$0';
  if (value >= 1000000) {
    final m = value / 1000000;
    return '\$${m.toStringAsFixed(m >= 10 ? 1 : 2)}M';
  }
  if (value >= 100000 || compact) {
    if (value >= 1000) {
      final k = value / 1000;
      return '\$${k.toStringAsFixed(k >= 100 ? 0 : 1)}k';
    }
  }
  if (value >= 10000) {
    return '\$${_intFormatter.format(value.round())}';
  }
  if (value >= 1000) {
    return value % 1 == 0
        ? '\$${_intFormatter.format(value.round())}'
        : '\$${_decimalFormatter.format(value)}';
  }
  if (value % 1 == 0) return '\$${value.toInt()}';
  return '\$${value.toStringAsFixed(2)}';
}

/// Простое форматирование цены вида `$12.50` с разделителями тысяч.
String formatUsd(double value) {
  if (value.isNaN || value.isInfinite) return r'$0.00';
  return '\$${_decimalFormatter.format(value)}';
}

/// Генерирует уникальный 6-символьный код приглашения (A-Z без O,I + цифры без 0,1).
String generateInviteCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rng = Random();
  return List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
}
