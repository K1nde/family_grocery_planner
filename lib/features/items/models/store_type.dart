/// Тип магазина для встроенных магазинов.
///
/// Кастомные магазины всегда используют [StoreType.other] как базовый тип,
/// но идентифицируются по имени ([AppStore.id]).
enum StoreType {
  walmart,
  kroger,
  other;

  /// Строковый ключ для хранения в Firestore / SharedPreferences.
  String get key => name;

  /// Человекочитаемое название (без локализации).
  String get label => switch (this) {
        StoreType.walmart => 'Walmart',
        StoreType.kroger => 'Kroger',
        StoreType.other => 'Other',
      };

  /// Восстановление из строкового ключа Firestore.
  static StoreType fromKey(String? key) => switch (key?.toLowerCase()) {
        'kroger' => StoreType.kroger,
        'other' => StoreType.other,
        _ => StoreType.walmart,
      };
}
