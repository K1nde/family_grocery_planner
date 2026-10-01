import 'dart:convert';
import 'package:flutter/material.dart';

/// Модель пользовательского тега для товаров.
class ItemTag {
  const ItemTag({
    required this.id,
    required this.name,
    required this.colorValue,
  });

  /// Уникальный идентификатор тега.
  final String id;

  /// Название тега (максимум 10 символов).
  final String name;

  /// Цвет иконки в формате ARGB int (например, 0xFF10B981).
  final int colorValue;

  /// Цвет для отображения в UI.
  Color get color => Color(colorValue);

  /// Копирование с изменением полей.
  ItemTag copyWith({
    String? id,
    String? name,
    int? colorValue,
  }) {
    return ItemTag(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'color': colorValue,
      };

  factory ItemTag.fromMap(Map<String, dynamic> map) {
    return ItemTag(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      colorValue: (map['color'] as num?)?.toInt() ?? presetColorValues.first,
    );
  }

  String toJson() => jsonEncode(toMap());

  /// Десериализует тег из JSON строки или плоского названия.
  static ItemTag? fromRaw(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final map = jsonDecode(trimmed) as Map<String, dynamic>;
        final tag = ItemTag.fromMap(map);
        if (tag.name.isNotEmpty) return tag;
      } catch (_) {}
    }

    final safeName = trimmed.length > 10 ? trimmed.substring(0, 10) : trimmed;
    return ItemTag(
      id: safeName.toLowerCase(),
      name: safeName,
      colorValue: presetColorValues.first,
    );
  }

  /// Список рекомендуемых пастельных/ярких цветов для тегов.
  static const List<int> presetColorValues = [
    0xFF10B981, // Изумрудный (Emerald)
    0xFF0EA5E9, // Небесно-голубой (Sky Blue)
    0xFF3B82F6, // Синий (Blue)
    0xFF6366F1, // Индиго (Indigo)
    0xFF8B5CF6, // Фиолетовый (Purple)
    0xFFEC4899, // Розовый (Pink)
    0xFFF43F5E, // Коралловый (Rose)
    0xFFEF4444, // Красный (Red)
    0xFFF97316, // Оранжевый (Orange)
    0xFFF59E0B, // Янтарный (Amber)
    0xFF14B8A6, // Бирюзовый (Teal)
    0xFF84CC16, // Лайм (Lime)
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemTag &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          colorValue == other.colorValue;

  @override
  int get hashCode => id.hashCode ^ name.hashCode ^ colorValue.hashCode;
}
