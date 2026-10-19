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

  /// Цвет для отображения в UI (с мягкой нормализацией под палитру Notion).
  Color get color => switch (colorValue) {
        0xFF10B981 || 0xFF14B8A6 || 0xFF84CC16 => const Color(0xFF448361),
        0xFF0EA5E9 || 0xFF3B82F6 => const Color(0xFF337EA9),
        0xFF6366F1 || 0xFF8B5CF6 => const Color(0xFF9065B0),
        0xFFEC4899 || 0xFFF43F5E => const Color(0xFFC14C8A),
        0xFFEF4444 => const Color(0xFFD44C47),
        0xFFF97316 => const Color(0xFFD9730D),
        0xFFF59E0B => const Color(0xFFCB912F),
        _ => Color(colorValue),
      };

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

  /// Список каноничных приглушённых цветов Notion Light Mode для тегов.
  static const List<int> presetColorValues = [
    0xFF448361, // Notion Green
    0xFF337EA9, // Notion Blue
    0xFF9065B0, // Notion Purple
    0xFFC14C8A, // Notion Pink
    0xFFD44C47, // Notion Red
    0xFFD9730D, // Notion Orange
    0xFFCB912F, // Notion Yellow
    0xFF9F6B53, // Notion Brown
    0xFF787774, // Notion Grey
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
