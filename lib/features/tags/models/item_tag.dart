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

  /// Нормализует устаревшие hex-цвета к каноничной палитре Notion.
  static int normalizeColorValue(int colorValue) => switch (colorValue) {
        0xFF10B981 || 0xFF14B8A6 || 0xFF84CC16 => 0xFF448361,
        0xFF0EA5E9 || 0xFF3B82F6 => 0xFF337EA9,
        0xFF6366F1 || 0xFF8B5CF6 => 0xFF9065B0,
        0xFFEC4899 || 0xFFF43F5E => 0xFFC14C8A,
        0xFFEF4444 => 0xFFD44C47,
        0xFFF97316 => 0xFFD9730D,
        0xFFF59E0B => 0xFFCB912F,
        _ => colorValue,
      };

  /// Цвет для отображения в UI (с мягкой нормализацией под палитру Notion).
  Color get color => Color(normalizeColorValue(colorValue));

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

    final safeName = trimmed.length > 8 ? trimmed.substring(0, 8) : trimmed;
    return ItemTag(
      id: safeName.toLowerCase(),
      name: safeName,
      colorValue: presetColorValues.first,
    );
  }

  /// Список 14 каноничных приглушённых цветов Notion Light Mode для тегов.
  static const List<int> presetColorValues = [
    // Ряд 1 — природные и холодные оттенки (7)
    0xFF448361, // Notion Green (Sage)
    0xFF7A8B3C, // Olive Moss
    0xFF2F8583, // Muted Teal
    0xFF337EA9, // Notion Blue
    0xFF5468A8, // Muted Indigo
    0xFF9065B0, // Notion Purple
    0xFFC14C8A, // Notion Pink
    // Ряд 2 — тёплые и нейтральные оттенки (7)
    0xFF9E475B, // Dusty Berry
    0xFFD44C47, // Notion Red
    0xFFD9730D, // Notion Orange
    0xFFCB912F, // Notion Yellow (Ochre)
    0xFF9F6B53, // Notion Brown
    0xFF787774, // Notion Grey (Warm Stone)
    0xFF37352F, // Notion Ink (Warm Charcoal)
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
