/// Источник разбора рецепта.
enum RecipeParseSource {
  ai,
  local,
}

/// Категории ошибок при импорте и разборе рецепта.
enum RecipeImportErrorKind {
  emptyInput,
  invalidUrl,
  siteBlocked,
  networkError,
  noIngredientsFound,
}

/// Исключение при разборе ссылки или текста рецепта.
class RecipeImportException implements Exception {
  const RecipeImportException(this.kind, [this.details]);

  final RecipeImportErrorKind kind;
  final String? details;

  @override
  String toString() =>
      'RecipeImportException($kind${details != null ? ': $details' : ''})';
}

/// Один распознанный ингредиент из рецепта до создания списка покупок.
class RecipeIngredient {
  const RecipeIngredient({
    required this.id,
    required this.name,
    this.quantity = 1,
    this.note,
    this.selected = true,
  });

  final String id;
  final String name;
  final int quantity;
  final String? note;
  final bool selected;

  RecipeIngredient copyWith({
    String? id,
    String? name,
    int? quantity,
    String? note,
    bool clearNote = false,
    bool? selected,
  }) {
    return RecipeIngredient(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      note: clearNote ? null : (note ?? this.note),
      selected: selected ?? this.selected,
    );
  }

  factory RecipeIngredient.fromMap(
    Map<String, dynamic> map, {
    required String id,
  }) {
    final rawName = (map['name'] as String? ?? '').trim();
    final safeName =
        rawName.length > 200 ? rawName.substring(0, 200).trim() : rawName;
    final rawQty = (map['quantity'] as num?)?.toInt() ?? 1;
    final safeQty = rawQty.clamp(1, 999);
    final rawNote = (map['note'] as String?)?.trim();
    final safeNote = (rawNote != null && rawNote.isNotEmpty)
        ? (rawNote.length > 500 ? rawNote.substring(0, 500).trim() : rawNote)
        : null;
    final selected = map['selected'] as bool? ?? true;

    return RecipeIngredient(
      id: id,
      name: safeName,
      quantity: safeQty,
      note: safeNote,
      selected: selected,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecipeIngredient &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          quantity == other.quantity &&
          note == other.note &&
          selected == other.selected;

  @override
  int get hashCode => Object.hash(id, name, quantity, note, selected);
}

/// Итоговый разобранный рецепт для предпросмотра перед созданием списка.
class ParsedRecipe {
  const ParsedRecipe({
    required this.title,
    required this.suggestedIcon,
    required this.ingredients,
    required this.source,
    this.sourceUrl,
  });

  final String title;
  final String suggestedIcon;
  final List<RecipeIngredient> ingredients;
  final RecipeParseSource source;
  final String? sourceUrl;
}
