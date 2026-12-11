import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../core/logging/app_logger.dart';
import '../models/store_type.dart';
import 'voice_parser_dictionaries.dart';

/// Вызов облачной функции разбора голосовой/текстовой диктовки товаров.
typedef VoiceCloudCaller = Future<Map<String, dynamic>> Function(
  String name,
  Map<String, dynamic> data,
);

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
  static const String _unitRegexPattern =
      r'(?:шт(?:ук[аи]?|уки|ек)?|пач(?:ка|ки|ек|ок|ку)?|упаков(?:ка|ки|ок|ку)?|бутыл(?:ка|ки|ок|ку)?|бан(?:ка|ки|ок|очек|ку)?|короб(?:ка|ки|ок|ку)?|булк(?:а|и|у|ек)?|бухан(?:ка|ки|ку|ок)?|пакет(?:а|ов|ик|ика)?|кг|килограмм(?:а|ов)?|гр|грамм(?:а|ов)?|литр(?:а|ов)?|л|packs?|items?|bottles?|cans?|boxes?|kg|lbs?|oz|pcs)';

  static final RegExp _prefixNoteRegex = RegExp(
    r'(?:^|[\s,;.-])(?:заметка|запиши|примечание|note)\s*[:,-]?\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _attrNoteRegex = RegExp(
    r'(?:^|[\s,;.-])(fresh|organic|без\s+сахара|со\s+скидкой|по\s+акции|жирность\s*\d+(?:\.\d+)?%?)(?:$|\s|[.,;])',
    caseSensitive: false,
  );
  static final RegExp _noteLeadingPunctRegex = RegExp(r'^[,\s;.-]+');
  static final RegExp _priceOrStoreHintRegex = RegExp(
    r'(руб|usd|\$|kroger|walmart|цена|стоит)',
    caseSensitive: false,
  );
  static final RegExp _krogerRegex = RegExp(
    r'(?:^|\s)(?:в\s+|из\s+)?(?:крогере|крогер|кроджер|kroger)(?:$|\s|[.,;])',
    caseSensitive: false,
  );
  static final RegExp _walmartRegex = RegExp(
    r'(?:^|\s)(?:в\s+|из\s+)?(?:волмарте|волмарт|воллмарт|walmart)(?:$|\s|[.,;])',
    caseSensitive: false,
  );
  static final RegExp _otherStoreRegex = RegExp(
    r'(?:^|\s)(?:в\s+|на\s+)?(?:другой|другом|рынке|рынок|other)(?:$|\s|[.,;])',
    caseSensitive: false,
  );
  static final RegExp _priceRuComplexRegex = RegExp(
    r'(?:^|\s)(?:по|за|цена|стоимость|стоят|стоит|price|for)?\s*(\d+)\s*(?:руб(?:лей|ля|ь)?|р\.?|₽)\s*(\d{1,2})\s*(?:коп(?:еек|ейки)?|к\.?)(?:$|\s|[.,;])',
    caseSensitive: false,
  );
  static final RegExp _priceRegex1 = RegExp(
    r'(?:^|\s)(?:по|за|цена|стоимость|стоят|стоит|for|price|at)\s*[\$₽]?\s*(\d+(?:[.,]\d+)?)\s*(?:руб(?:лей|ля|ь)?|р\.?|₽|usd|\$|доллар(?:ов|а)?|bucks?|dollars?)?(?:$|\s|[.,;])',
    caseSensitive: false,
  );
  static final RegExp _priceRegex2 = RegExp(
    r'(?:^|\s)(\d+(?:[.,]\d+)?)\s*(?:руб(?:лей|ля|ь)?|р(?=$|\s|[.,;])|₽|usd|\$|доллар(?:ов|а)?|bucks?|dollars?)(?:$|\s|[.,;])',
    caseSensitive: false,
  );
  static final RegExp _priceDollarPrefixRegex = RegExp(
    r'(?:^|\s)\$\s*(\d+(?:[.,]\d+)?)(?:$|\s|[.,;])',
    caseSensitive: false,
  );
  static final RegExp _qtyDigitRegex = RegExp(
    r'(?:^|\s)(\d+)\s*(' + _unitRegexPattern + r')?(?:$|\s|[.,;])',
    caseSensitive: false,
  );
  static final RegExp _whitespaceRegex = RegExp(r'\s+');
  static final RegExp _commandWordsRegex = RegExp(
    r'(?:^|\s)(?:купить|добавить|надо|нужно|возьми|взять|выбрать|запиши|в\s+список|пожалуйста|хочу|принеси|buy|add|need|please|to\s+list|get|take|pick|choose)(?:$|\s|[.,;])',
    caseSensitive: false,
  );
  static final RegExp _prepositionsRegex = RegExp(
    r'(?:^|\s)(?:в|на|из|по|за|для|of|from|at|in|for)(?:$|\s)',
    caseSensitive: false,
  );
  static final RegExp _punctuationRegex = RegExp(r'[,;.!?]+');
  static final RegExp _primarySplitRegex = RegExp(
    r'(?:\r?\n|;|\s+(?:и|а\s+также|еще\s+и|еще|плюс|and|also|plus)\s+|,\s*)',
    caseSensitive: false,
  );
  static final RegExp _leadingConjunctionRegex = RegExp(
    r'^(?:и|а\s+также|еще|плюс|and|also)\s+',
    caseSensitive: false,
  );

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
    // Б. Атрибутные заметки (например: "fresh", "organic", "жирность 3.2%", "со скидкой", "по акции", "без сахара")
    final prefixMatch = _prefixNoteRegex.firstMatch(workingText);
    if (prefixMatch != null) {
      final matchedNote = prefixMatch
          .group(1)
          ?.replaceAll(_noteLeadingPunctRegex, '')
          .trim();
      if (matchedNote != null && matchedNote.isNotEmpty) {
        note = matchedNote;
        workingText = workingText.substring(0, prefixMatch.start).trim();
      }
    } else {
      final attrMatch = _attrNoteRegex.firstMatch(workingText);
      if (attrMatch != null) {
        note = attrMatch.group(1)?.trim();
        workingText = workingText.replaceRange(
            attrMatch.start, attrMatch.end, ' ');
      } else if (workingText.contains(',') &&
          workingText.split(',').length == 2) {
        final parts = workingText.split(',');
        final secondPart = parts[1].trim();
        if (secondPart.isNotEmpty &&
            !secondPart.contains(_priceOrStoreHintRegex)) {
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
      workingText = workingText.replaceAll(_krogerRegex, ' ');
    } else if (lower.contains('волмарт') ||
        lower.contains('воллмарт') ||
        lower.contains('в волмарте') ||
        lower.contains('из волмарта') ||
        lower.contains('walmart')) {
      store = StoreType.walmart;
      workingText = workingText.replaceAll(_walmartRegex, ' ');
    } else if (lower.contains('другой') ||
        lower.contains('другом') ||
        lower.contains('в другом') ||
        lower.contains('рынок') ||
        lower.contains('на рынке') ||
        lower.contains('other')) {
      store = StoreType.other;
      workingText = workingText.replaceAll(_otherStoreRegex, ' ');
    }

    // 3. Определение цены (Price)
    Match? complexPriceMatch = _priceRuComplexRegex.firstMatch(workingText);
    if (complexPriceMatch != null) {
      final rub = double.tryParse(complexPriceMatch.group(1) ?? '0') ?? 0;
      final kop = double.tryParse(complexPriceMatch.group(2) ?? '0') ?? 0;
      price = rub + (kop / 100.0);
      workingText = workingText.replaceRange(
          complexPriceMatch.start, complexPriceMatch.end, ' ');
    } else {
      Match? priceMatch = _priceRegex1.firstMatch(workingText);
      if (priceMatch != null) {
        final rawVal = priceMatch.group(1)?.replaceAll(',', '.');
        if (rawVal != null) {
          price = double.tryParse(rawVal);
          workingText =
              workingText.replaceRange(priceMatch.start, priceMatch.end, ' ');
        }
      } else {
        priceMatch = _priceRegex2.firstMatch(workingText);
        if (priceMatch != null) {
          final rawVal = priceMatch.group(1)?.replaceAll(',', '.');
          if (rawVal != null) {
            price = double.tryParse(rawVal);
            workingText =
                workingText.replaceRange(priceMatch.start, priceMatch.end, ' ');
          }
        } else {
          priceMatch = _priceDollarPrefixRegex.firstMatch(workingText);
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
    // А. Цифровые числительные: "2 шт", "3 пачки", "5 кг", "10"
    final digitMatch = _qtyDigitRegex.firstMatch(workingText);
    if (digitMatch != null) {
      final numStr = digitMatch.group(1);
      final rawUnit = digitMatch.group(2);
      if (numStr != null) {
        final parsedQty = int.tryParse(numStr);
        if (parsedQty != null && parsedQty > 0) {
          quantity = parsedQty;
          if (rawUnit != null && rawUnit.isNotEmpty) {
            unit = VoiceParserDictionaries.normalizeUnit(rawUnit);
          }
          workingText =
              workingText.replaceRange(digitMatch.start, digitMatch.end, ' ');
        }
      }
    } else {
      // Б. Составные текстовые числительные (например: "двадцать пять", "пару банок кофе")
      final words = workingText.split(_whitespaceRegex);
      int compoundSum = 0;
      int consumedWordsCount = 0;
      int startIndex = -1;
      String? foundUnit;

      for (int i = 0; i < words.length; i++) {
        final rawW = words[i];
        final w = VoiceParserDictionaries.cleanWord(rawW);
        final val = VoiceParserDictionaries.resolveWordNumber(w);
        if (val != null) {
          if (startIndex == -1) startIndex = i;
          compoundSum += val;
          consumedWordsCount++;
        } else if (startIndex != -1) {
          // Проверяем следующее слово на единицу измерения
          if (VoiceParserDictionaries.isUnitWord(w)) {
            foundUnit = VoiceParserDictionaries.normalizeUnit(w);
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
    workingText = workingText.replaceAll(_commandWordsRegex, ' ');

    // Удаляем лишние служебные предлоги ("в", "по", "за", "из", "of", "from", "at")
    workingText = workingText.replaceAll(_prepositionsRegex, ' ');

    // 6. Очистка названия и интеллектуальная лемматизация
    String name = workingText
        .replaceAll(_punctuationRegex, ' ')
        .replaceAll(_whitespaceRegex, ' ')
        .trim();

    if (name.isNotEmpty) {
      name = VoiceParserDictionaries.applyLemmatization(name);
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
    final primarySegments = transcript.split(_primarySplitRegex);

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
        final cleanSeg = trimmed.replaceAll(_leadingConjunctionRegex, '').trim();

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
    final words = text.split(_whitespaceRegex).where((w) => w.isNotEmpty).toList();
    if (words.length <= 1) return [text];

    final List<String> segments = [];
    List<String> currentChunk = [];
    bool currentHasProduct = false;
    bool currentHasQtyOrPrice = false;

    for (int i = 0; i < words.length; i++) {
      final rawW = words[i];
      final w = VoiceParserDictionaries.cleanWord(rawW);

      final isUnit = VoiceParserDictionaries.isUnitWord(w);
      final isProduct = VoiceParserDictionaries.isGroceryProductHeadword(w) && !isUnit;
      final isQty = VoiceParserDictionaries.isQuantityOrNumberWord(w);
      final isPrice = VoiceParserDictionaries.isCurrencyOrPriceWord(w) || VoiceParserDictionaries.isPriceIntroducer(w);
      final isAdj = VoiceParserDictionaries.isAdjectiveOrModifier(w);

      // Проверяем следующее слово (lookahead)
      final nextWord = i + 1 < words.length ? VoiceParserDictionaries.cleanWord(words[i + 1]) : '';
      final nextIsUnit = nextWord.isNotEmpty && VoiceParserDictionaries.isUnitWord(nextWord);
      final nextIsProduct = nextWord.isNotEmpty && VoiceParserDictionaries.isGroceryProductHeadword(nextWord) && !nextIsUnit;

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

  static bool _defaultIsCloudAvailable() {
    if (Firebase.apps.isEmpty) return false;
    try {
      return FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>> _defaultCloudCaller(
    String name,
    Map<String, dynamic> data,
  ) async {
    final callable =
        FirebaseFunctions.instanceFor(region: 'us-central1').httpsCallable(
      name,
      options: HttpsCallableOptions(timeout: const Duration(seconds: 6)),
    );
    final result = await callable.call<Object?>(data);
    final raw = result.data;
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  /// Парсинг одного или нескольких товаров из голосовой фразы через Cloud Function `parseVoiceItems`.
  /// При отсутствии авторизации, сети или ошибке гарантированно переключается на встроенный офлайн-парсер.
  static Future<List<ParsedItemData>> parseMultipleWithAi(
    String transcript, {
    String languageCode = 'ru',
    VoiceCloudCaller? cloudCaller,
    bool Function()? isCloudAvailable,
  }) async {
    final clean = transcript.trim();
    if (clean.isEmpty) return [];

    final shouldTryCloud =
        cloudCaller != null || (isCloudAvailable ?? _defaultIsCloudAvailable)();
    if (!shouldTryCloud) {
      return parseMultiple(clean);
    }

    final caller = cloudCaller ?? _defaultCloudCaller;
    try {
      final raw = await caller('parseVoiceItems', {
        'transcript': clean,
        'locale': languageCode.startsWith('ru') ? 'ru' : 'en',
      });
      final rawItems = raw['items'];
      if (rawItems is List && rawItems.isNotEmpty) {
        final result = <ParsedItemData>[];
        for (final entry in rawItems) {
          if (entry is! Map) continue;
          final map = Map<String, dynamic>.from(entry);
          map['rawTranscript'] = clean;
          map['isAiParsed'] = true;
          map['confidence'] ??= 0.99;
          final item = ParsedItemData.fromMap(map);
          if (item.name.isNotEmpty) {
            result.add(item);
          }
        }
        if (result.isNotEmpty) {
          return result;
        }
      }
    } catch (e) {
      AppLogger.warning(
        'Cloud parseVoiceItems fallback',
        tag: 'VoiceItemParser',
        error: e,
      );
    }

    return parseMultiple(clean);
  }
}
