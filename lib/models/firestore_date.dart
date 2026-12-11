import 'package:cloud_firestore/cloud_firestore.dart';

/// Парсит дату из Firestore-документа.
///
/// Основной формат хранения в Firestore — [Timestamp].
/// [DateTime] поддерживается на случай локальных optimistic-обновлений.
/// Детерминированный fallback для отсутствующих или повреждённых дат из Firestore,
/// чтобы `copyWith`/сравнения не создавали искусственное «сейчас».
final DateTime firestoreEpochFallback = DateTime.fromMillisecondsSinceEpoch(
  0,
  isUtc: true,
);

DateTime parseFirestoreDate(dynamic value) {
  if (value is Timestamp) {
    return value.toDate();
  }

  if (value is DateTime) {
    return value;
  }

  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }

  if (value is String) {
    final parsed = DateTime.tryParse(value.trim());
    if (parsed != null) return parsed;
  }

  return firestoreEpochFallback;
}

/// Конвертирует DateTime в Firestore Timestamp.
Timestamp toFirestoreDate(DateTime date) {
  return Timestamp.fromDate(date);
}