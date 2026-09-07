import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../ui/components/fields/store_selector.dart';

/// Результат разбора голосовой или текстовой фразы для добавления товара.
class ParsedItemData {
  const ParsedItemData({
    required this.name,
    this.quantity = 1,
    this.unit,
    this.estimatedPrice,
    this.store = StoreType.walmart,
    this.note,
    this.imageUrl,
    this.rawTranscript = '',
    this.confidence = 1.0,
    this.isAiParsed = false,
  });

  final String name;
  final int quantity;
  final String? unit;
  final double? estimatedPrice;
  final StoreType store;
  final String? note;
  final String? imageUrl;
  final String rawTranscript;
  final double confidence;
  final bool isAiParsed;

  ParsedItemData copyWith({
    String? name,
    int? quantity,
    String? unit,
    double? estimatedPrice,
    StoreType? store,
    String? note,
    String? imageUrl,
    String? rawTranscript,
    double? confidence,
    bool? isAiParsed,
  }) {
    return ParsedItemData(
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      estimatedPrice: estimatedPrice ?? this.estimatedPrice,
      store: store ?? this.store,
      note: note ?? this.note,
      imageUrl: imageUrl ?? this.imageUrl,
      rawTranscript: rawTranscript ?? this.rawTranscript,
      confidence: confidence ?? this.confidence,
      isAiParsed: isAiParsed ?? this.isAiParsed,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'quantity': quantity,
      'unit': unit,
      'estimatedPrice': estimatedPrice,
      'store': store.name,
      'note': note,
      'imageUrl': imageUrl,
      'rawTranscript': rawTranscript,
      'confidence': confidence,
      'isAiParsed': isAiParsed,
    };
  }

  factory ParsedItemData.fromMap(Map<String, dynamic> map) {
    final storeStr = map['store']?.toString().toLowerCase() ?? '';
    final storeType = storeStr.contains('kroger')
        ? StoreType.kroger
        : (storeStr.contains('other') ? StoreType.other : StoreType.walmart);

    return ParsedItemData(
      name: (map['name'] as String?)?.trim() ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      unit: map['unit'] as String?,
      estimatedPrice: (map['estimatedPrice'] as num?)?.toDouble() ??
          (map['price'] as num?)?.toDouble(),
      store: storeType,
      note: map['note'] as String?,
      imageUrl: map['imageUrl'] as String?,
      rawTranscript: map['rawTranscript'] as String? ?? '',
      confidence: (map['confidence'] as num?)?.toDouble() ?? 1.0,
      isAiParsed: map['isAiParsed'] as bool? ?? false,
    );
  }

  @override
  String toString() {
    return 'ParsedItemData(name: "$name", qty: $quantity ${unit ?? "шт"}, price: \$$estimatedPrice, store: ${store.name}, note: "$note", ai: $isAiParsed)';
  }
}

/// Сервис интеллектуального парсинга голосовых фраз естественного языка.
class VoiceItemParser {
  // Словарь русских числительных
  static const Map<String, int> _ruUnits = {
    'ноль': 0,
    'один': 1,
    'одна': 1,
    'одно': 1,
    'одну': 1,
    'два': 2,
    'две': 2,
    'три': 3,
    'четыре': 4,
    'пять': 5,
    'шесть': 6,
    'семь': 7,
    'восемь': 8,
    'девять': 9,
  };

  static const Map<String, int> _ruTeens = {
    'десять': 10,
    'одиннадцать': 11,
    'двенадцать': 12,
    'тринадцать': 13,
    'четырнадцать': 14,
    'пятнадцать': 15,
    'шестнадцать': 16,
    'семнадцать': 17,
    'восемнадцать': 18,
    'девятнадцать': 19,
  };

  static const Map<String, int> _ruTens = {
    'двадцать': 20,
    'тридцать': 30,
    'сорок': 40,
    'пятьдесят': 50,
    'шестьдесят': 60,
    'семьдесят': 70,
    'восемьдесят': 80,
    'девяносто': 90,
  };

  static const Map<String, int> _ruHundreds = {
    'сто': 100,
    'двести': 200,
    'триста': 300,
    'четыреста': 400,
    'пятьсот': 500,
    'шестьсот': 600,
    'семьсот': 700,
    'восемьсот': 800,
    'девятьсот': 900,
  };

  static const Map<String, int> _ruSpecialQuantities = {
    'дюжина': 12,
    'дюжину': 12,
    'дюжины': 12,
    'десяток': 10,
    'десятка': 10,
    'десятков': 10,
    'пара': 2,
    'пару': 2,
    'пары': 2,
    'тройка': 3,
    'тройку': 3,
    'полтора': 2,
    'полторы': 2,
    'полкило': 1,
    'полкилограмма': 1,
    'пол-литра': 1,
    'поллитра': 1,
  };

  // Словарь английских числительных
  static const Map<String, int> _enUnits = {
    'zero': 0,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
  };

  static const Map<String, int> _enTeens = {
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
    'thirteen': 13,
    'fourteen': 14,
    'fifteen': 15,
    'sixteen': 16,
    'seventeen': 17,
    'eighteen': 18,
    'nineteen': 19,
  };

  static const Map<String, int> _enTens = {
    'twenty': 20,
    'thirty': 30,
    'forty': 40,
    'fifty': 50,
    'sixty': 60,
    'seventy': 70,
    'eighty': 80,
    'ninety': 90,
  };

  static const Map<String, int> _enSpecialQuantities = {
    'dozen': 12,
    'dozens': 12,
    'couple': 2,
    'pair': 2,
    'half': 1,
  };

  // Словарь лемматизации популярных продуктов
  static const Map<String, String> _lemmatizationDictionary = {
    'молока': 'Молоко',
    'молоко': 'Молоко',
    'хлеба': 'Хлеб',
    'хлеб': 'Хлеб',
    'батона': 'Батон',
    'батон': 'Батон',
    'сыра': 'Сыр',
    'сыр': 'Сыр',
    'масла': 'Масло',
    'масло': 'Масло',
    'творога': 'Творог',
    'творог': 'Творог',
    'сметаны': 'Сметана',
    'сметану': 'Сметана',
    'сметана': 'Сметана',
    'кефира': 'Кефир',
    'кефир': 'Кефир',
    'яиц': 'Яйца',
    'яйца': 'Яйца',
    'яйцо': 'Яйца',
    'яблок': 'Яблоки',
    'яблоки': 'Яблоки',
    'яблока': 'Яблоки',
    'бананов': 'Бананы',
    'бананы': 'Бананы',
    'банан': 'Бананы',
    'помидоров': 'Помидоры',
    'помидоры': 'Помидоры',
    'томатов': 'Томаты',
    'томаты': 'Томаты',
    'огурцов': 'Огурцы',
    'огурцы': 'Огурцы',
    'огурец': 'Огурцы',
    'картошки': 'Картофель',
    'картофеля': 'Картофель',
    'картофель': 'Картофель',
    'моркови': 'Морковь',
    'морковки': 'Морковь',
    'морковь': 'Морковь',
    'лука': 'Лук',
    'лук': 'Лук',
    'чеснока': 'Чеснок',
    'чеснок': 'Чеснок',
    'капусты': 'Капуста',
    'капусту': 'Капуста',
    'капуста': 'Капуста',
    'курицы': 'Курица',
    'курицу': 'Курица',
    'курица': 'Курица',
    'говядины': 'Говядина',
    'говядину': 'Говядина',
    'говядина': 'Говядина',
    'свинины': 'Свинина',
    'свинину': 'Свинина',
    'свинина': 'Свинина',
    'фарша': 'Фарш',
    'фарш': 'Фарш',
    'рыбы': 'Рыба',
    'рыбу': 'Рыба',
    'рыба': 'Рыба',
    'колбасы': 'Колбаса',
    'колбасу': 'Колбаса',
    'колбаса': 'Колбаса',
    'сосисок': 'Сосиски',
    'сосиски': 'Сосиски',
    'чая': 'Чай',
    'чай': 'Чай',
    'кофе': 'Кофе',
    'воды': 'Вода',
    'воду': 'Вода',
    'вода': 'Вода',
    'сока': 'Сок',
    'сок': 'Сок',
    'сахара': 'Сахар',
    'сахар': 'Сахар',
    'соли': 'Соль',
    'соль': 'Соль',
    'муки': 'Мука',
    'муку': 'Мука',
    'мука': 'Мука',
    'макарон': 'Макароны',
    'макароны': 'Макароны',
    'риса': 'Рис',
    'рис': 'Рис',
    'гречки': 'Гречка',
    'гречку': 'Гречка',
    'гречка': 'Гречка',
    'овсянки': 'Овсянка',
    'печенья': 'Печенье',
    'печенье': 'Печенье',
    'шоколада': 'Шоколад',
    'шоколад': 'Шоколад',
    'конфет': 'Конфеты',
    'конфеты': 'Конфеты',
    'чипсов': 'Чипсы',
    'чипсы': 'Чипсы',
  };

  /// Главная точка входа парсинга одиночной фразы.
  static ParsedItemData parse(String transcript) {
    return parseLocal(transcript);
  }

  /// Локальный высокоточный NLU-парсер.
  static ParsedItemData parseLocal(String transcript) {
    if (transcript.trim().isEmpty) {
      return const ParsedItemData(name: '');
    }

    String workingText = transcript.trim();
    int quantity = 1;
    String? unit;
    double? price;
    StoreType store = StoreType.walmart;
    String? note;

    // 1. Определение заметок и примечаний
    // А. Префиксные заметки (например: "заметка: свежее", "note: take fresh", "примечание жирность 3.2%")
    final prefixNoteRegex = RegExp(
      r'(?:^|[\s,;.-])(?:заметка|запиши|примечание|note)\s*[:,-]?\s*(.+)$',
      caseSensitive: false,
    );
    // Б. Атрибутные заметки (например: "fresh", "organic", "жирность 3.2%", "со скидкой", "по акции", "без сахара")
    final attrNoteRegex = RegExp(
      r'(?:^|[\s,;.-])(fresh|organic|без\s+сахара|со\s+скидкой|по\s+акции|жирность\s*\d+(?:\.\d+)?%?)(?:$|\s|[.,;])',
      caseSensitive: false,
    );

    final prefixMatch = prefixNoteRegex.firstMatch(workingText);
    if (prefixMatch != null) {
      final matchedNote = prefixMatch
          .group(1)
          ?.replaceAll(RegExp(r'^[,\s;.-]+'), '')
          .trim();
      if (matchedNote != null && matchedNote.isNotEmpty) {
        note = matchedNote;
        workingText = workingText.substring(0, prefixMatch.start).trim();
      }
    } else {
      final attrMatch = attrNoteRegex.firstMatch(workingText);
      if (attrMatch != null) {
        note = attrMatch.group(1)?.trim();
        workingText = workingText.replaceRange(
            attrMatch.start, attrMatch.end, ' ');
      } else if (workingText.contains(',') &&
          workingText.split(',').length == 2) {
        final parts = workingText.split(',');
        final secondPart = parts[1].trim();
        if (secondPart.isNotEmpty &&
            !secondPart.contains(
              RegExp(r'(руб|usd|\$|kroger|walmart|цена|стоит)',
                  caseSensitive: false),
            )) {
          note = secondPart;
          workingText = parts[0].trim();
        }
      }
    }

    // 2. Определение магазина (Store)
    final lower = workingText.toLowerCase();
    if (lower.contains('крогер') ||
        lower.contains('кроджер') ||
        lower.contains('в крогере') ||
        lower.contains('из крогера') ||
        lower.contains('kroger')) {
      store = StoreType.kroger;
      workingText = workingText.replaceAll(
        RegExp(
            r'(?:^|\s)(?:в\s+|из\s+)?(?:крогере|крогер|кроджер|kroger)(?:$|\s|[.,;])',
            caseSensitive: false),
        ' ',
      );
    } else if (lower.contains('волмарт') ||
        lower.contains('воллмарт') ||
        lower.contains('в волмарте') ||
        lower.contains('из волмарта') ||
        lower.contains('walmart')) {
      store = StoreType.walmart;
      workingText = workingText.replaceAll(
        RegExp(
            r'(?:^|\s)(?:в\s+|из\s+)?(?:волмарте|волмарт|воллмарт|walmart)(?:$|\s|[.,;])',
            caseSensitive: false),
        ' ',
      );
    } else if (lower.contains('другой') ||
        lower.contains('другом') ||
        lower.contains('в другом') ||
        lower.contains('рынок') ||
        lower.contains('на рынке') ||
        lower.contains('other')) {
      store = StoreType.other;
      workingText = workingText.replaceAll(
        RegExp(
            r'(?:^|\s)(?:в\s+|на\s+)?(?:другой|другом|рынке|рынок|other)(?:$|\s|[.,;])',
            caseSensitive: false),
        ' ',
      );
    }

    // 3. Определение цены (Price)
    final priceRegexRuComplex = RegExp(
      r'(?:^|\s)(?:по|за|цена|стоимость|стоят|стоит|price|for)?\s*(\d+)\s*(?:руб(?:лей|ля|ь)?|р\.?|₽)\s*(\d{1,2})\s*(?:коп(?:еек|ейки)?|к\.?)(?:$|\s|[.,;])',
      caseSensitive: false,
    );
    final priceRegex1 = RegExp(
      r'(?:^|\s)(?:по|за|цена|стоимость|стоят|стоит|for|price|at)\s*[\$₽]?\s*(\d+(?:[.,]\d+)?)\s*(?:руб(?:лей|ля|ь)?|р\.?|₽|usd|\$|доллар(?:ов|а)?|bucks?|dollars?)?(?:$|\s|[.,;])',
      caseSensitive: false,
    );
    final priceRegex2 = RegExp(
      r'(?:^|\s)(\d+(?:[.,]\d+)?)\s*(?:руб(?:лей|ля|ь)?|р(?=$|\s|[.,;])|₽|usd|\$|доллар(?:ов|а)?|bucks?|dollars?)(?:$|\s|[.,;])',
      caseSensitive: false,
    );
    final priceRegexDollarPrefix = RegExp(
      r'(?:^|\s)\$\s*(\d+(?:[.,]\d+)?)(?:$|\s|[.,;])',
      caseSensitive: false,
    );

    Match? complexPriceMatch = priceRegexRuComplex.firstMatch(workingText);
    if (complexPriceMatch != null) {
      final rub = double.tryParse(complexPriceMatch.group(1) ?? '0') ?? 0;
      final kop = double.tryParse(complexPriceMatch.group(2) ?? '0') ?? 0;
      price = rub + (kop / 100.0);
      workingText = workingText.replaceRange(
          complexPriceMatch.start, complexPriceMatch.end, ' ');
    } else {
      Match? priceMatch = priceRegex1.firstMatch(workingText);
      if (priceMatch != null) {
        final rawVal = priceMatch.group(1)?.replaceAll(',', '.');
        if (rawVal != null) {
          price = double.tryParse(rawVal);
          workingText =
              workingText.replaceRange(priceMatch.start, priceMatch.end, ' ');
        }
      } else {
        priceMatch = priceRegex2.firstMatch(workingText);
        if (priceMatch != null) {
          final rawVal = priceMatch.group(1)?.replaceAll(',', '.');
          if (rawVal != null) {
            price = double.tryParse(rawVal);
            workingText =
                workingText.replaceRange(priceMatch.start, priceMatch.end, ' ');
          }
        } else {
          priceMatch = priceRegexDollarPrefix.firstMatch(workingText);
          if (priceMatch != null) {
            final rawVal = priceMatch.group(1)?.replaceAll(',', '.');
            if (rawVal != null) {
              price = double.tryParse(rawVal);
              workingText = workingText.replaceRange(
                  priceMatch.start, priceMatch.end, ' ');
            }
          }
        }
      }
    }

    // 4. Определение количества и единиц измерения (Quantity & Units)
    // Шаблон единиц без \b, которые ломают кириллицу
    final unitRegexPattern =
        r'(?:шт(?:ук[аи]?|уки|ек)?|пач(?:ка|ки|ек|ок|ку)?|упаков(?:ка|ки|ок|ку)?|бутыл(?:ка|ки|ок|ку)?|бан(?:ка|ки|ок|очек|ку)?|короб(?:ка|ки|ок|ку)?|булк(?:а|и|у|ек)?|бухан(?:ка|ки|ку|ок)?|пакет(?:а|ов|ик|ика)?|кг|килограмм(?:а|ов)?|гр|грамм(?:а|ов)?|литр(?:а|ов)?|л|packs?|items?|bottles?|cans?|boxes?|kg|lbs?|oz|pcs)';

    // А. Цифровые числительные: "2 шт", "3 пачки", "5 кг", "10"
    final qtyDigitRegex = RegExp(
      r'(?:^|\s)(\d+)\s*(' + unitRegexPattern + r')?(?:$|\s|[.,;])',
      caseSensitive: false,
    );

    final digitMatch = qtyDigitRegex.firstMatch(workingText);
    if (digitMatch != null) {
      final numStr = digitMatch.group(1);
      final rawUnit = digitMatch.group(2);
      if (numStr != null) {
        final parsedQty = int.tryParse(numStr);
        if (parsedQty != null && parsedQty > 0) {
          quantity = parsedQty;
          if (rawUnit != null && rawUnit.isNotEmpty) {
            unit = _normalizeUnit(rawUnit);
          }
          workingText =
              workingText.replaceRange(digitMatch.start, digitMatch.end, ' ');
        }
      }
    } else {
      // Б. Составные текстовые числительные (например: "двадцать пять", "пару банок кофе")
      final words = workingText.split(RegExp(r'\s+'));
      int compoundSum = 0;
      int consumedWordsCount = 0;
      int startIndex = -1;
      String? foundUnit;

      for (int i = 0; i < words.length; i++) {
        final rawW = words[i];
        final w = _cleanWord(rawW);
        final val = _resolveWordNumber(w);
        if (val != null) {
          if (startIndex == -1) startIndex = i;
          compoundSum += val;
          consumedWordsCount++;
        } else if (startIndex != -1) {
          // Проверяем следующее слово на единицу измерения
          if (_isUnitWord(w)) {
            foundUnit = _normalizeUnit(w);
            consumedWordsCount++;
          }
          break;
        }
      }

      if (compoundSum > 0 && startIndex != -1) {
        quantity = compoundSum;
        unit = foundUnit;
        final wordsToRemove =
            words.sublist(startIndex, startIndex + consumedWordsCount).join(' ');
        workingText = workingText.replaceFirst(wordsToRemove, ' ');
      }
    }

    // 5. Очистка вводных служебных слов и команд
    workingText = workingText.replaceAll(
      RegExp(
        r'(?:^|\s)(?:купить|добавить|надо|нужно|возьми|взять|выбрать|запиши|в\s+список|пожалуйста|хочу|принеси|buy|add|need|please|to\s+list|get|take|pick|choose)(?:$|\s|[.,;])',
        caseSensitive: false,
      ),
      ' ',
    );

    // Удаляем лишние служебные предлоги ("в", "по", "за", "из", "of", "from", "at")
    workingText = workingText.replaceAll(
      RegExp(
        r'(?:^|\s)(?:в|на|из|по|за|для|of|from|at|in|for)(?:$|\s)',
        caseSensitive: false,
      ),
      ' ',
    );

    // 6. Очистка названия и интеллектуальная лемматизация
    String name = workingText
        .replaceAll(RegExp(r'[,;.!?]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (name.isNotEmpty) {
      name = _applyLemmatization(name);
    } else {
      name = transcript.trim();
    }

    if (name.length > 60) {
      name = name.substring(0, 60).trim();
    }

    if (note != null && note.length > 80) {
      note = note.substring(0, 80).trim();
    }

    if (quantity > 9999) {
      quantity = 9999;
    }

    return ParsedItemData(
      name: name,
      quantity: quantity,
      unit: unit,
      estimatedPrice: price,
      store: store,
      note: note,
      rawTranscript: transcript,
      confidence: 0.95,
      isAiParsed: false,
    );
  }

  /// Парсит список из нескольких товаров, надиктованных в одной фразе
  /// (например: "молоко две пачки 30 рублей хлеб одна булка масло растительное",
  /// "купи 2 молока и хлеб в крогер", "сыр, масло, яйца и сок").
  static List<ParsedItemData> parseMultiple(String transcript) {
    if (transcript.trim().isEmpty) return [];

    // 1. Определяем общий магазин для фразы (если задан в конце или начале)
    StoreType defaultStore = StoreType.walmart;
    final lower = transcript.toLowerCase();
    if (lower.contains('крогер') ||
        lower.contains('кроджер') ||
        lower.contains('в крогере') ||
        lower.contains('из крогера') ||
        lower.contains('kroger')) {
      defaultStore = StoreType.kroger;
    } else if (lower.contains('волмарт') ||
        lower.contains('воллмарт') ||
        lower.contains('в волмарте') ||
        lower.contains('из волмарта') ||
        lower.contains('walmart')) {
      defaultStore = StoreType.walmart;
    } else if (lower.contains('другой') ||
        lower.contains('другом') ||
        lower.contains('в другом') ||
        lower.contains('рынок') ||
        lower.contains('на рынке') ||
        lower.contains('other')) {
      defaultStore = StoreType.other;
    }

    // 2. Первичное разделение по явным пунктуационным и союзным разделителям
    final primarySegments = transcript.split(
      RegExp(
        r'(?:\r?\n|;|\s+(?:и|а\s+также|еще\s+и|еще|плюс|and|also|plus)\s+|,\s*)',
        caseSensitive: false,
      ),
    );

    // 3. Вторичное интеллектуальное разделение сплошной диктовки без пунктуации
    final List<String> refinedSegments = [];
    for (final seg in primarySegments) {
      final trimmed = seg.trim();
      if (trimmed.isEmpty) continue;
      final subSegments = _splitContinuousSegments(trimmed);
      refinedSegments.addAll(subSegments);
    }

    final List<ParsedItemData> items = [];
    for (final seg in refinedSegments) {
      final trimmed = seg.trim();
      if (trimmed.isNotEmpty) {
        // Очищаем сегмент от остаточных вводных союзов
        final cleanSeg = trimmed.replaceAll(
          RegExp(r'^(?:и|а\s+также|еще|плюс|and|also)\s+', caseSensitive: false),
          '',
        ).trim();

        if (cleanSeg.isNotEmpty) {
          final parsed = parseLocal(cleanSeg);
          if (parsed.name.isNotEmpty &&
              !_isJustCommandOrStopWords(parsed.name)) {
            // Если в сегменте магазин не был явно переопределен, наследуем общий
            final finalStore =
                _segmentContainsExplicitStore(cleanSeg) ? parsed.store : defaultStore;
            items.add(parsed.copyWith(store: finalStore));
          }
        }
      }
    }

    return items.isEmpty ? [parseLocal(transcript)] : items;
  }

  /// Интеллектуальное разделение сплошной диктовки без знаков препинания на отдельные товары.
  static List<String> _splitContinuousSegments(String text) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length <= 1) return [text];

    final List<String> segments = [];
    List<String> currentChunk = [];
    bool currentHasProduct = false;
    bool currentHasQtyOrPrice = false;

    for (int i = 0; i < words.length; i++) {
      final rawW = words[i];
      final w = _cleanWord(rawW);

      final isUnit = _isUnitWord(w);
      final isProduct = _isGroceryProductHeadword(w) && !isUnit;
      final isQty = _isQuantityOrNumberWord(w);
      final isPrice = _isCurrencyOrPriceWord(w) || _isPriceIntroducer(w);
      final isAdj = _isAdjectiveOrModifier(w);

      // Проверяем следующее слово (lookahead)
      final nextWord = i + 1 < words.length ? _cleanWord(words[i + 1]) : '';
      final nextIsUnit = nextWord.isNotEmpty && _isUnitWord(nextWord);
      final nextIsProduct = nextWord.isNotEmpty && _isGroceryProductHeadword(nextWord) && !nextIsUnit;

      // Проверяем, нужно ли начать новый сегмент
      bool shouldSplit = false;

      if (currentChunk.isNotEmpty) {
        // Условие 1: В текущем чанке уже есть товар, и встретился новый товар (не прилагательное)
        if (currentHasProduct && isProduct) {
          shouldSplit = true;
        }
        // Условие 2: В текущем чанке уже есть товар, и встретилось количество перед новым товаром
        else if (currentHasProduct && isQty && nextIsProduct) {
          shouldSplit = true;
        }
        // Условие 3: В текущем чанке уже есть товар и количество/цена, и встретилось прилагательное перед новым товаром
        else if (currentHasProduct && currentHasQtyOrPrice && isAdj && nextIsProduct) {
          shouldSplit = true;
        }
      }

      if (shouldSplit) {
        segments.add(currentChunk.join(' '));
        currentChunk = [rawW];
        currentHasProduct = isProduct;
        currentHasQtyOrPrice = isQty || isUnit || isPrice;
      } else {
        currentChunk.add(rawW);
        if (isProduct) currentHasProduct = true;
        if (isQty || isUnit || isPrice) currentHasQtyOrPrice = true;
      }
    }

    if (currentChunk.isNotEmpty) {
      segments.add(currentChunk.join(' '));
    }

    return segments.isEmpty ? [text] : segments;
  }

  static bool _segmentContainsExplicitStore(String text) {
    final l = text.toLowerCase();
    return l.contains('крогер') ||
        l.contains('kroger') ||
        l.contains('волмарт') ||
        l.contains('walmart') ||
        l.contains('рынок') ||
        l.contains('other');
  }

  static bool _isJustCommandOrStopWords(String text) {
    final t = text.trim().toLowerCase();
    return t.isEmpty ||
        t == 'купи' ||
        t == 'купить' ||
        t == 'взять' ||
        t == 'добавить' ||
        t == 'надо' ||
        t == 'нужно' ||
        t == 'buy' ||
        t == 'add' ||
        t == 'and' ||
        t == 'и';
  }

  /// Парсинг с использованием Gemini AI Structured Output
  static Future<ParsedItemData> parseWithAi(
    String transcript, {
    String? apiKey,
    http.Client? client,
  }) async {
    if (transcript.trim().isEmpty) {
      return const ParsedItemData(name: '');
    }

    if (apiKey == null || apiKey.isEmpty) {
      return parseLocal(transcript);
    }

    final httpClient = client ?? http.Client();
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$apiKey',
    );

    final prompt = '''
You are an expert grocery shopping list parser.
Extract structured product data from this user voice transcript: "$transcript".
Respond ONLY with a JSON object following this strict schema:
{
  "name": "Standardized capitalized product name (in the same language as input, nominative case)",
  "quantity": 1 (integer, minimum 1),
  "unit": "unit of measurement if specified (e.g. шт, кг, л, пач, pack, kg, etc.) or null",
  "estimatedPrice": 0.00 (float or null),
  "store": "walmart" | "kroger" | "other",
  "note": "any extra attributes like fat %, brand, organic, flavor or null"
}
''';

    try {
      final response = await httpClient
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ],
              'generationConfig': {
                'response_mime_type': 'application/json',
                'temperature': 0.1,
              }
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final candidates = data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final content = candidates[0]['content'];
          final parts = content['parts'] as List?;
          if (parts != null && parts.isNotEmpty) {
            final jsonStr = parts[0]['text'] as String;
            final parsedMap = jsonDecode(jsonStr) as Map<String, dynamic>;
            parsedMap['rawTranscript'] = transcript;
            parsedMap['isAiParsed'] = true;
            parsedMap['confidence'] = 0.99;
            return ParsedItemData.fromMap(parsedMap);
          }
        }
      }
    } catch (e) {
      debugPrint('AI Voice Parser fallback: $e');
    } finally {
      if (client == null) {
        httpClient.close();
      }
    }

    return parseLocal(transcript);
  }

  /// Парсинг одного или нескольких товаров из голосовой фразы с использованием Gemini AI.
  /// При отсутствии сети, ключа или ошибках гарантированно переключается на встроенный офлайн-парсер.
  static Future<List<ParsedItemData>> parseMultipleWithAi(
    String transcript, {
    String? apiKey,
    http.Client? client,
  }) async {
    final clean = transcript.trim();
    if (clean.isEmpty) return [];

    if (apiKey == null || apiKey.isEmpty) {
      return parseMultiple(clean);
    }

    final httpClient = client ?? http.Client();
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$apiKey',
    );

    final prompt = '''
You are an expert grocery shopping list parser.
Extract structured product data from this user voice transcript: "$clean".
A user may dictate multiple products separated by words like "и", "также", commas, or spoken naturally.
Respond ONLY with a JSON array of items following this strict schema:
[
  {
    "name": "Standardized capitalized product name in nominative case (e.g. Молоко, Яблоки, Хлеб)",
    "quantity": 1,
    "unit": "unit of measurement if specified (e.g. шт, кг, л, пач) or null",
    "estimatedPrice": 0.00,
    "store": "walmart" | "kroger" | "other",
    "note": "any extra attributes like fat %, organic, flavor or null"
  }
]
''';

    try {
      final response = await httpClient
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ],
              'generationConfig': {
                'response_mime_type': 'application/json',
                'temperature': 0.1,
              }
            }),
          )
          .timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final candidates = data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final content = candidates[0]['content'];
          final parts = content['parts'] as List?;
          if (parts != null && parts.isNotEmpty) {
            final jsonStr = parts[0]['text'] as String;
            final decoded = jsonDecode(jsonStr);
            final List<dynamic> itemsList = decoded is List ? decoded : [decoded];
            final result = <ParsedItemData>[];
            for (final raw in itemsList) {
              if (raw is Map<String, dynamic>) {
                raw['rawTranscript'] = clean;
                raw['isAiParsed'] = true;
                raw['confidence'] = 0.99;
                final item = ParsedItemData.fromMap(raw);
                if (item.name.isNotEmpty) {
                  result.add(item);
                }
              }
            }
            if (result.isNotEmpty) {
              return result;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('AI Voice Multiple Parser fallback: $e');
    } finally {
      if (client == null) {
        httpClient.close();
      }
    }

    return parseMultiple(clean);
  }

  // ---------------------------------------------------------------------------
  // Вспомогательные методы и словари
  // ---------------------------------------------------------------------------

  static final Set<String> _groceryProductHeadwords = {
    // Молочные продукты
    'молоко', 'молока', 'молоку', 'молоком',
    'кефир', 'кефира', 'кефиру', 'кефиром',
    'ряженка', 'ряженки', 'ряженку',
    'сметана', 'сметаны', 'сметану', 'сметаной',
    'творог', 'творога', 'творогу', 'творогом',
    'сыр', 'сыра', 'сыру', 'сыром', 'сыры',
    'брынза', 'брынзы', 'брынзу',
    'масло', 'масла', 'маслу', 'маслом',
    'сливки', 'сливок', 'сливкам',
    'йогурт', 'йогурта', 'йогурту', 'йогурты',
    'сырок', 'сырка', 'сырки',
    'сгущенка', 'сгущенки', 'сгущенку',
    'маргарин', 'маргарина',

    // Хлеб и выпечка
    'хлеб', 'хлеба', 'хлебу', 'хлебом',
    'батон', 'батона', 'батону', 'батоном',
    'булка', 'булки', 'булку', 'булок',
    'булочка', 'булочки', 'булочек',
    'багет', 'багета', 'багеты',
    'лаваш', 'лаваша', 'лаваши',
    'лепешка', 'лепешки', 'лепешку',
    'круассан', 'круассана', 'круассаны',
    'сухари', 'сухарей', 'сушки',

    // Мясо, птица, рыба, колбасы
    'мясо', 'мяса', 'мясу', 'мясом',
    'говядина', 'говядины', 'говядину',
    'свинина', 'свинины', 'свинину',
    'курица', 'курицы', 'курицу', 'курицей', 'цыпленок',
    'индейка', 'индейки', 'индейку',
    'фарш', 'фарша', 'фаршу', 'фаршем',
    'филе',
    'грудка', 'грудки', 'грудку',
    'окорочка', 'окорочок', 'бедра', 'крылья', 'крылышки',
    'рыба', 'рыбы', 'рыбу', 'рыбой',
    'лосось', 'лосося', 'форель', 'форели',
    'минтай', 'минтая', 'треска', 'трески', 'сельдь', 'селедка',
    'креветки', 'креветок', 'кальмары',
    'сосиски', 'сосисок', 'сардельки', 'сарделек',
    'колбаса', 'колбасы', 'колбасу', 'колбасой',
    'ветчина', 'ветчины', 'ветчину',
    'бекон', 'бекона',

    // Овощи и зелень
    'картошка', 'картошки', 'картошку',
    'картофель', 'картофеля', 'картофелю',
    'морковь', 'моркови', 'морковка', 'морковки', 'морковку',
    'лук', 'лука', 'луку', 'лучок',
    'чеснок', 'чеснока', 'чесноку',
    'капуста', 'капусты', 'капусту',
    'брокколи',
    'помидоры', 'помидоров', 'помидор',
    'томаты', 'томатов', 'томат',
    'огурцы', 'огурцов', 'огурец', 'огурца',
    'перец', 'перца', 'перцы',
    'кабачки', 'кабачков', 'кабачок',
    'баклажаны', 'баклажанов', 'баклажан',
    'свекла', 'свеклы', 'свеклу',
    'зелень', 'зелени',
    'укроп', 'укропа', 'петрушка', 'петрушки', 'петрушку',
    'салат', 'салата', 'шпинат', 'шпината', 'руккола',
    'грибы', 'грибов', 'шампиньоны', 'шампиньонов',

    // Фрукты и ягоды
    'яблоки', 'яблок', 'яблоко', 'яблока',
    'груши', 'груш', 'груша', 'грушу',
    'бананы', 'бананов', 'банан', 'банана',
    'апельсины', 'апельсинов', 'апельсин', 'апельсина',
    'мандарины', 'мандаринов', 'мандарин',
    'лимоны', 'лимонов', 'лимон',
    'виноград', 'винограда',
    'ягоды', 'ягод', 'клубника', 'клубники', 'клубнику',
    'малина', 'малины', 'малину',
    'черника', 'черники', 'черешня', 'черешни', 'вишня', 'вишни',
    'арбуз', 'арбуза', 'дыня', 'дыни', 'дыню',
    'авокадо', 'персики', 'персиков', 'персик',
    'абрикосы', 'абрикосов', 'манго', 'ананас', 'ананаса',

    // Бакалея и крупы
    'яйца', 'яиц', 'яйцо',
    'сахар', 'сахара', 'сахару', 'песок',
    'соль', 'соли',
    'мука', 'муки', 'муку',
    'макароны', 'макарон', 'спагетти', 'вермишель',
    'рис', 'риса', 'рису',
    'гречка', 'гречки', 'гречку', 'греча', 'гречи',
    'овсянка', 'овсянки', 'овсянку', 'хлопья', 'геркулес',
    'пшено', 'пшена', 'манка', 'манки',
    'горох', 'гороха', 'фасоль', 'фасоли', 'чечевица',
    'уксус', 'соус', 'соуса', 'кетчуп', 'кетчупа', 'майонез', 'майонеза',
    'паста', 'пасты', 'специи', 'приправа', 'приправы',

    // Напитки
    'вода', 'воды', 'воду', 'водой', 'минералка', 'минералки',
    'сок', 'сока', 'соку', 'соком', 'соки',
    'морс', 'морса', 'компот', 'компота',
    'газировка', 'газировки', 'кола', 'колы',
    'чай', 'чая', 'чаю', 'чаем',
    'кофе',
    'какао',

    // Сладости и снеки
    'печенье', 'печенья', 'пряники', 'пряников', 'вафли', 'вафель',
    'шоколад', 'шоколада', 'шоколадка', 'шоколадки',
    'конфеты', 'конфет', 'конфета', 'конфету',
    'торт', 'торта', 'пирожное', 'пирожные',
    'мармелад', 'мармелада', 'зефир', 'зефира',
    'чипсы', 'чипсов', 'сухарики', 'сухариков',
    'орехи', 'орехов', 'семечки', 'семечек',

    // Бытовые товары
    'мыло', 'мыла', 'шампунь', 'шампуня', 'гель', 'геля',
    'порошок', 'порошка', 'губки', 'губок',
    'салфетки', 'салфеток', 'бумага', 'бумаги', 'бумагу',
    'пакеты', 'пакетов',

    // English grocery headwords
    'milk', 'bread', 'butter', 'cheese', 'eggs', 'egg',
    'yogurt', 'cream', 'sugar', 'salt', 'flour', 'rice', 'pasta', 'spaghetti',
    'meat', 'beef', 'pork', 'chicken', 'turkey', 'fish', 'salmon', 'tuna',
    'sausages', 'bacon', 'ham',
    'apples', 'apple', 'bananas', 'banana', 'oranges', 'orange',
    'tomatoes', 'tomato', 'cucumbers', 'cucumber', 'potatoes', 'potato',
    'onions', 'onion', 'garlic', 'carrots', 'carrot', 'cabbage',
    'coffee', 'tea', 'water', 'juice', 'soda', 'coke',
    'cookies', 'cookie', 'chocolate', 'candy', 'candies', 'chips',
    'oil', 'sauce', 'ketchup', 'mayo', 'soap', 'shampoo', 'napkins',
  };

  static bool _isGroceryProductHeadword(String word) {
    final w = _cleanWord(word);
    if (w.isEmpty) return false;
    if (_groceryProductHeadwords.contains(w)) return true;
    if (_lemmatizationDictionary.containsKey(w)) return true;
    return false;
  }

  static bool _isAdjectiveOrModifier(String word) {
    final w = _cleanWord(word);
    if (w.isEmpty) return false;
    if (w == 'растительное' ||
        w == 'растительного' ||
        w == 'растительный' ||
        w == 'сливочное' ||
        w == 'сливочного' ||
        w == 'подсолнечное' ||
        w == 'подсолнечного' ||
        w == 'оливковое' ||
        w == 'оливкового' ||
        w == 'бородинский' ||
        w == 'бородинского' ||
        w == 'докторская' ||
        w == 'докторской' ||
        w == 'докторскую' ||
        w == 'российский' ||
        w == 'свежее' ||
        w == 'свежий' ||
        w == 'свежая' ||
        w == 'белый' ||
        w == 'белого' ||
        w == 'черный' ||
        w == 'черного' ||
        w == 'красный' ||
        w == 'красного' ||
        w == 'зеленый' ||
        w == 'зеленого' ||
        w == 'обезжиренное' ||
        w == 'обезжиренный' ||
        w == 'органическое' ||
        w == 'органический' ||
        w == 'fresh' ||
        w == 'organic' ||
        w == 'white' ||
        w == 'black' ||
        w == 'red' ||
        w == 'green') {
      return true;
    }

    if (w.endsWith('ное') ||
        w.endsWith('ного') ||
        w.endsWith('ному') ||
        w.endsWith('ным') ||
        w.endsWith('ная') ||
        w.endsWith('ной') ||
        w.endsWith('ную') ||
        w.endsWith('ный') ||
        w.endsWith('ные') ||
        w.endsWith('ных') ||
        w.endsWith('ским') ||
        w.endsWith('ское') ||
        w.endsWith('ского') ||
        w.endsWith('ская') ||
        w.endsWith('ской') ||
        w.endsWith('скую') ||
        w.endsWith('ский') ||
        w.endsWith('ские') ||
        w.endsWith('ских')) {
      return true;
    }

    return false;
  }

  static bool _isQuantityOrNumberWord(String word) {
    final w = _cleanWord(word);
    if (w.isEmpty) return false;
    if (RegExp(r'^\d+$').hasMatch(w)) return true;
    return _resolveWordNumber(w) != null;
  }

  static bool _isCurrencyOrPriceWord(String word) {
    final w = _cleanWord(word);
    if (w.isEmpty) return false;
    return w.startsWith('руб') ||
        w == 'р' ||
        w == '₽' ||
        w.startsWith('коп') ||
        w == 'к' ||
        w.startsWith('доллар') ||
        w == 'usd' ||
        w == '\$' ||
        w == 'bucks' ||
        w == 'buck' ||
        w == 'dollar' ||
        w == 'dollars';
  }

  static bool _isPriceIntroducer(String word) {
    final w = _cleanWord(word);
    if (w.isEmpty) return false;
    return w == 'по' ||
        w == 'за' ||
        w == 'цена' ||
        w == 'стоимость' ||
        w == 'стоит' ||
        w == 'стоят' ||
        w == 'for' ||
        w == 'price' ||
        w == 'at';
  }

  static String _cleanWord(String word) {
    return word.toLowerCase().replaceAll(
          RegExp(r'[^\p{L}\p{N}]', unicode: true),
          '',
        );
  }

  static int? _resolveWordNumber(String word) {
    if (_ruUnits.containsKey(word)) return _ruUnits[word];
    if (_ruTeens.containsKey(word)) return _ruTeens[word];
    if (_ruTens.containsKey(word)) return _ruTens[word];
    if (_ruHundreds.containsKey(word)) return _ruHundreds[word];
    if (_ruSpecialQuantities.containsKey(word)) {
      return _ruSpecialQuantities[word];
    }
    if (_enUnits.containsKey(word)) return _enUnits[word];
    if (_enTeens.containsKey(word)) return _enTeens[word];
    if (_enTens.containsKey(word)) return _enTens[word];
    if (_enSpecialQuantities.containsKey(word)) {
      return _enSpecialQuantities[word];
    }
    return null;
  }

  static bool _isUnitWord(String word) {
    final w = word.toLowerCase();
    return w.startsWith('шт') ||
        w.startsWith('пач') ||
        w.startsWith('упак') ||
        w.startsWith('бутыл') ||
        w.startsWith('бан') ||
        w.startsWith('короб') ||
        w.startsWith('булк') ||
        w.startsWith('бухан') ||
        w.startsWith('пакет') ||
        w.startsWith('кг') ||
        w.startsWith('кило') ||
        w.startsWith('гр') ||
        w.startsWith('грамм') ||
        w.startsWith('литр') ||
        w == 'л' ||
        w.startsWith('pack') ||
        w.startsWith('item') ||
        w.startsWith('bottle') ||
        w.startsWith('can') ||
        w.startsWith('box') ||
        w.startsWith('kg') ||
        w.startsWith('lb') ||
        w.startsWith('oz') ||
        w.startsWith('pcs');
  }

  static String _normalizeUnit(String rawUnit) {
    final u = rawUnit.toLowerCase();
    if (u.startsWith('шт') ||
        u.startsWith('item') ||
        u.startsWith('pcs') ||
        u.startsWith('булк') ||
        u.startsWith('бухан')) {
      return 'шт';
    }
    if (u.startsWith('пач') || u.startsWith('упак') || u.startsWith('pack')) {
      return 'пач';
    }
    if (u.startsWith('кг') || u.startsWith('кило') || u.startsWith('kg')) {
      return 'кг';
    }
    if (u.startsWith('гр') || u.startsWith('грамм') || u.startsWith('g')) {
      return 'г';
    }
    if (u.startsWith('л') || u.startsWith('литр') || u.startsWith('liter')) {
      return 'л';
    }
    if (u.startsWith('бут') || u.startsWith('bottle')) {
      return 'бут';
    }
    if (u.startsWith('бан') || u.startsWith('can')) {
      return 'бан';
    }
    if (u.startsWith('короб') || u.startsWith('box')) {
      return 'кор';
    }
    return rawUnit;
  }

  static String _applyLemmatization(String text) {
    final words = text.split(RegExp(r'\s+'));
    if (words.isEmpty) return text;

    final normalizedWords = <String>[];
    for (int i = 0; i < words.length; i++) {
      final w = words[i];
      final cleanW = _cleanWord(w);
      if (_lemmatizationDictionary.containsKey(cleanW)) {
        final lemmatized = _lemmatizationDictionary[cleanW]!;
        normalizedWords.add(i == 0 ? lemmatized : lemmatized.toLowerCase());
      } else {
        normalizedWords.add(w);
      }
    }

    final result = normalizedWords.join(' ').trim();
    if (result.isEmpty) return text;
    return result[0].toUpperCase() + result.substring(1);
  }
}
