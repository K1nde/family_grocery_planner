import '../../../ui/components/fields/store_selector.dart';

/// Результат разбора голосовой или текстовой фразы для добавления товара.
class ParsedItemData {
  const ParsedItemData({
    required this.name,
    this.quantity = 1,
    this.estimatedPrice,
    this.store = StoreType.walmart,
    this.note,
    this.rawTranscript = '',
  });

  final String name;
  final int quantity;
  final double? estimatedPrice;
  final StoreType store;
  final String? note;
  final String rawTranscript;

  ParsedItemData copyWith({
    String? name,
    int? quantity,
    double? estimatedPrice,
    StoreType? store,
    String? note,
    String? rawTranscript,
  }) {
    return ParsedItemData(
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      estimatedPrice: estimatedPrice ?? this.estimatedPrice,
      store: store ?? this.store,
      note: note ?? this.note,
      rawTranscript: rawTranscript ?? this.rawTranscript,
    );
  }
}

/// Сервис интеллектуального парсинга голосовых фраз естественного языка
class VoiceItemParser {
  static const Map<String, int> _wordNumbers = {
    'один': 1,
    'одна': 1,
    'одно': 1,
    'два': 2,
    'две': 2,
    'три': 3,
    'четыре': 4,
    'пять': 5,
    'шесть': 6,
    'семь': 7,
    'восемь': 8,
    'девять': 9,
    'десять': 10,
    'дюжина': 12,
    'пару': 2,
    'пара': 2,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'dozen': 12,
    'couple': 2,
  };

  /// Выполняет парсинг фразы на составляющие: название, количество, цена, магазин, заметка
  static ParsedItemData parse(String transcript) {
    if (transcript.trim().isEmpty) {
      return const ParsedItemData(name: '');
    }

    String workingText = transcript.trim();
    int quantity = 1;
    double? price;
    StoreType store = StoreType.walmart;
    String? note;

    // 1. Определение заметки по разделителям (запятая/точка с запятой или ключевые слова)
    // Если после запятой идет пояснение (жирность, свежее, по акции, заметка...)
    final noteKeywordRegex = RegExp(
      r'(?:^|[\s,;.-])(?:заметка|запиши|примечание|взять|выбрать|жирность|по\s+акции|со\s+скидкой|note|take|get|fresh|organic)\s*[:,-]?\s*(.+)$',
      caseSensitive: false,
    );
    final noteMatch = noteKeywordRegex.firstMatch(workingText);
    if (noteMatch != null) {
      final matchedNote = noteMatch.group(0)?.replaceAll(RegExp(r'^[,\s;.-]+'), '').trim();
      if (matchedNote != null && matchedNote.isNotEmpty) {
        note = matchedNote;
        workingText = workingText.substring(0, noteMatch.start).trim();
      }
    } else if (workingText.contains(',') && workingText.split(',').length == 2) {
      final parts = workingText.split(',');
      final secondPart = parts[1].trim();
      if (secondPart.isNotEmpty && !secondPart.contains(RegExp(r'\b(руб|usd|\$|kroger|walmart)\b', caseSensitive: false))) {
        note = secondPart;
        workingText = parts[0].trim();
      }
    }

    // 2. Определение магазина (Store)
    final lower = workingText.toLowerCase();
    if (lower.contains('крогер') ||
        lower.contains('кроджер') ||
        lower.contains('в крогере') ||
        lower.contains('kroger')) {
      store = StoreType.kroger;
      workingText = workingText.replaceAll(
        RegExp(r'(?:^|\s)(?:в\s+)?(?:крогере|крогер|кроджер|kroger)(?:$|\s|[.,;])', caseSensitive: false),
        ' ',
      );
    } else if (lower.contains('волмарт') ||
        lower.contains('воллмарт') ||
        lower.contains('в волмарте') ||
        lower.contains('walmart')) {
      store = StoreType.walmart;
      workingText = workingText.replaceAll(
        RegExp(r'(?:^|\s)(?:в\s+)?(?:волмарте|волмарт|воллмарт|walmart)(?:$|\s|[.,;])', caseSensitive: false),
        ' ',
      );
    } else if (lower.contains('другой') ||
        lower.contains('другом') ||
        lower.contains('в другом') ||
        lower.contains('other')) {
      store = StoreType.other;
      workingText = workingText.replaceAll(
        RegExp(r'(?:^|\s)(?:в\s+)?(?:другой|другом|other)(?:$|\s|[.,;])', caseSensitive: false),
        ' ',
      );
    }

    // 3. Определение цены (Price)
    // Паттерны: "по 150 руб", "за 2.50$", "$3.50", "150 рублей", "по 85.5", "цена 300"
    final priceRegex1 = RegExp(
      r'(?:^|\s)(?:по|за|цена|стоимость|стоят|стоит|for|price|at)\s*[\$₽]?\s*(\d+(?:[.,]\d+)?)\s*(?:руб(?:лей|ля|ь)?|р\.?|₽|usd|\$|доллар(?:ов|а)?)?(?:$|\s|[.,;])',
      caseSensitive: false,
    );
    final priceRegex2 = RegExp(
      r'(?:^|\s)(\d+(?:[.,]\d+)?)\s*(?:руб(?:лей|ля|ь)|р\b|₽|usd|\$|доллар(?:ов|а))(?:$|\s|[.,;])',
      caseSensitive: false,
    );
    final priceRegexDollarPrefix = RegExp(
      r'(?:^|\s)\$\s*(\d+(?:[.,]\d+)?)(?:$|\s|[.,;])',
      caseSensitive: false,
    );

    Match? priceMatch = priceRegex1.firstMatch(workingText);
    if (priceMatch != null) {
      final rawVal = priceMatch.group(1)?.replaceAll(',', '.');
      if (rawVal != null) {
        price = double.tryParse(rawVal);
        workingText = workingText.replaceRange(priceMatch.start, priceMatch.end, ' ');
      }
    } else {
      priceMatch = priceRegex2.firstMatch(workingText);
      if (priceMatch != null) {
        final rawVal = priceMatch.group(1)?.replaceAll(',', '.');
        if (rawVal != null) {
          price = double.tryParse(rawVal);
          workingText = workingText.replaceRange(priceMatch.start, priceMatch.end, ' ');
        }
      } else {
        priceMatch = priceRegexDollarPrefix.firstMatch(workingText);
        if (priceMatch != null) {
          final rawVal = priceMatch.group(1)?.replaceAll(',', '.');
          if (rawVal != null) {
            price = double.tryParse(rawVal);
            workingText = workingText.replaceRange(priceMatch.start, priceMatch.end, ' ');
          }
        }
      }
    }

    // 4. Определение количества (Quantity)
    // Цифровые числительные: "2 шт", "3 пачки", "5 кг", "2 штуки", "1", "3 packs"
    final qtyNumberRegex = RegExp(
      r'(?:^|\s)(\d+)\s*(?:шт(?:ук[аи]?|уки)?|пач(?:ка|ки|ек)|упаков(?:ка|ки|ок)|бутыл(?:ка|ки|ок)|кг|килограмм(?:а|ов)?|литр(?:а|ов)?|packs?|items?|bottles?|kg|pcs)?(?:$|\s|[.,;])',
      caseSensitive: false,
    );

    final qtyMatch = qtyNumberRegex.firstMatch(workingText);
    if (qtyMatch != null) {
      final numStr = qtyMatch.group(1);
      if (numStr != null) {
        final parsedQty = int.tryParse(numStr);
        if (parsedQty != null && parsedQty > 0) {
          quantity = parsedQty;
          workingText = workingText.replaceRange(qtyMatch.start, qtyMatch.end, ' ');
        }
      }
    } else {
      // Поиск текстовых числительных (без \b, с поддержкой кириллицы)
      for (final entry in _wordNumbers.entries) {
        final wordRegex = RegExp(
          r'(?:^|\s)' +
              entry.key +
              r'\s*(?:шт(?:ук[аи]?|уки)?|пач(?:ка|ки|ек)|упаков(?:ка|ки|ок)|бутыл(?:ка|ки|ок)|кг|килограмм(?:а|ов)?|литр(?:а|ов)?|packs?|items?|bottles?|kg|pcs)?(?:$|\s|[.,;])',
          caseSensitive: false,
        );
        final match = wordRegex.firstMatch(workingText);
        if (match != null) {
          quantity = entry.value;
          workingText = workingText.replaceRange(match.start, match.end, ' ');
          break;
        }
      }
    }

    // 5. Очистка вводных слов и получение названия продукта (Name)
    workingText = workingText.replaceAll(
      RegExp(
        r'(?:^|\s)(?:купить|добавить|надо|нужно|возьми|взять|в\s+список|пожалуйста|buy|add|need|please|to\s+list)(?:$|\s|[.,;])',
        caseSensitive: false,
      ),
      ' ',
    );

    // Удаляем лишние знаки препинания и множественные пробелы
    String name = workingText
        .replaceAll(RegExp(r'[,;.!?]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (name.isNotEmpty) {
      name = name[0].toUpperCase() + name.substring(1);
    } else {
      name = transcript.trim();
    }

    return ParsedItemData(
      name: name,
      quantity: quantity,
      estimatedPrice: price,
      store: store,
      note: note,
      rawTranscript: transcript,
    );
  }
}
