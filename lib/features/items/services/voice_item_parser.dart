import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../ui/components/fields/store_selector.dart';
import 'voice_parser_dictionaries.dart';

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
    const unitRegexPattern =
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
            unit = VoiceParserDictionaries.normalizeUnit(rawUnit);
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
}
