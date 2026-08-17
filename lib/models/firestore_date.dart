import 'package:cloud_firestore/cloud_firestore.dart';

/// Парсит дату из Firestore-документа.
///
/// Основной формат хранения в Firestore — [Timestamp].
/// [DateTime] поддерживается на случай локальных optimistic-обновлений.
DateTime parseFirestoreDate(dynamic value) {
  if (value is Timestamp) {
    return value.toDate();
  }

  if (value is DateTime) {
    return value;
  }

  // Fallback для MVP.
  // Если поле отсутствует, считаем, что это текущий момент.
  return DateTime.now();
}

/// Конвертирует DateTime в Firestore Timestamp.
Timestamp toFirestoreDate(DateTime date) {
  return Timestamp.fromDate(date);
}