/// Store enum для MVP.
///
/// В Firestore хранится как строка через [StoreKey.value].
enum StoreKey {
  walmart('Walmart'),
  kroger('Kroger'),
  other('Other');

  const StoreKey(this.label);

  /// Человекочитаемое название для UI.
  final String label;

  /// Значение для Firestore.
  String get value => name;

  static StoreKey fromValue(String? value) {
    return StoreKey.values.firstWhere(
      (store) => store.value == value,
      orElse: () => StoreKey.other,
    );
  }
}

/// Alias, чтобы в коде можно было использовать и имя Store.
typedef Store = StoreKey;