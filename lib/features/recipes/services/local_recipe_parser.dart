import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../../../models/shopping_list.dart';
import '../models/parsed_recipe.dart';

/// Встроенный офлайн/HTML парсер рецептов из ссылок (JSON-LD, Microdata, HTML)
/// и произвольного текста на русском и английском языках.
class LocalRecipeParser {
  LocalRecipeParser({
    http.Client? httpClient,
    int maxRedirects = _defaultMaxRedirects,
    int maxHtmlBytes = _defaultMaxHtmlBytes,
    Set<String> allowedInsecureHttpHosts = const <String>{},
    bool useIsolate = true,
  })  : _httpClient = httpClient,
        _maxRedirects = maxRedirects,
        _maxHtmlBytes = maxHtmlBytes,
        _allowedInsecureHttpHosts = allowedInsecureHttpHosts
            .map((h) => h.trim().toLowerCase())
            .where((h) => h.isNotEmpty)
            .toSet(),
        _useIsolate = useIsolate;

  final http.Client? _httpClient;
  final int _maxRedirects;
  final int _maxHtmlBytes;
  final Set<String> _allowedInsecureHttpHosts;
  final bool _useIsolate;

  static ParsedRecipe _decodeAndParseHtmlSync(
    ({
      List<int> bytes,
      String? contentType,
      String? sourceUrl,
      String fallbackTitle,
    }) args,
  ) {
    final parser = LocalRecipeParser(useIsolate: false);
    final html = parser.decodeHtmlBytes(
      args.bytes,
      contentType: args.contentType,
    );
    return parser.parseHtml(
      html,
      sourceUrl: args.sourceUrl,
      fallbackTitle: args.fallbackTitle,
    );
  }

  static ParsedRecipe _parseHtmlSync(
    ({String html, String? sourceUrl, String fallbackTitle}) args,
  ) {
    return LocalRecipeParser(useIsolate: false).parseHtml(
      args.html,
      sourceUrl: args.sourceUrl,
      fallbackTitle: args.fallbackTitle,
    );
  }

  static ParsedRecipe _parseTextSync(
    ({String rawText, String fallbackTitle, String? explicitTitle}) args,
  ) {
    return LocalRecipeParser(useIsolate: false).parseText(
      args.rawText,
      fallbackTitle: args.fallbackTitle,
      explicitTitle: args.explicitTitle,
    );
  }

  /// Асинхронно разбирает HTML-страницу рецепта в отдельном изоляте (`Isolate.run`),
  /// чтобы не блокировать главный UI-поток при больших документах.
  Future<ParsedRecipe> parseHtmlAsync(
    String html, {
    String? sourceUrl,
    required String fallbackTitle,
  }) async {
    if (!_useIsolate || kIsWeb) {
      return parseHtml(
        html,
        sourceUrl: sourceUrl,
        fallbackTitle: fallbackTitle,
      );
    }
    return Isolate.run(
      () => _parseHtmlSync((
        html: html,
        sourceUrl: sourceUrl,
        fallbackTitle: fallbackTitle,
      )),
    );
  }

  /// Асинхронно разбирает произвольный текст рецепта в отдельном изоляте (`Isolate.run`).
  Future<ParsedRecipe> parseTextAsync(
    String rawText, {
    required String fallbackTitle,
    String? explicitTitle,
  }) async {
    if (!_useIsolate || kIsWeb) {
      return parseText(
        rawText,
        fallbackTitle: fallbackTitle,
        explicitTitle: explicitTitle,
      );
    }
    return Isolate.run(
      () => _parseTextSync((
        rawText: rawText,
        fallbackTitle: fallbackTitle,
        explicitTitle: explicitTitle,
      )),
    );
  }

  static const int _defaultMaxHtmlBytes = 2 * 1024 * 1024;
  static const int _defaultMaxRedirects = 3;
  static const int _maxUrlLength = 2048;
  static const Duration _networkTimeout = Duration(seconds: 10);
  static const Set<int> _blockedHttpStatusCodes = <int>{402, 403, 429};

  static final RegExp _leadingBulletStripRegex = RegExp(
    r'^(?:[•·◦▪▫■□▢▣▤▥▦▧▨▩◻◼◽◾⬜⬛☐☑☒✓✔✕✖❏❐❑❒●○▸▹►▻➤➢➣➔➜➝➞→*—–-]+|\[\s*[xX✓✔]?\s*\]|\d{1,2}[.)])\s*',
  );
  static final RegExp _leadingBulletDetectRegex = RegExp(
    r'^(?:[•·◦▪▫■□▢▣▤▥▦▧▨▩◻◼◽◾⬜⬛☐☑☒✓✔✕✖❏❐❑❒●○▸▹►▻➤➢➣➔➜➝➞→*—–-]|\[\s*[xX✓✔]?\s*\]|\d{1,2}[.)])\s+',
  );
  static final RegExp _nonNumberedBulletRegex = RegExp(
    r'^(?:[•·◦▪▫■□▢▣▤▥▦▧▨▩◻◼◽◾⬜⬛☐☑☒✓✔✕✖❏❐❑❒●○▸▹►▻➤➢➣➔➜➝➞→*—–-]|\[\s*[xX✓✔]?\s*\])\s*',
  );
  static final RegExp _singleWhitespaceCharRegex = RegExp(r'\s');
  static final RegExp _whitespaceRegex = RegExp(r'\s+');
  static final RegExp _ipv4Regex = RegExp(
    r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$',
  );
  static final RegExp _cp1251CharsetRegex = RegExp(
    r'charset\s*=\s*["\x27]?(?:windows-1251|cp1251)\b',
  );
  static final RegExp _hexEntityRegex = RegExp(r'&#x([0-9a-fA-F]{1,6});');
  static final RegExp _decEntityRegex = RegExp(r'&#(\d{1,7});');
  static final RegExp _jsonLdScriptRegex = RegExp(
    r'''<script[^>]*type\s*=\s*["']application/ld\+json["'][^>]*>([\s\S]*?)</script>''',
    caseSensitive: false,
  );
  static final RegExp _microdataMetaRegex = RegExp(
    r'''<[^>]*itemprop\s*=\s*["'](?:recipeIngredient|ingredients)["'][^>]*\bcontent\s*=\s*["']([^"']+)["'][^>]*>''',
    caseSensitive: false,
  );
  static final RegExp _microdataTagRegex = RegExp(
    r'''<(?:li|span|p|div|dd|td)\b[^>]*\bitemprop\s*=\s*["'](?:recipeIngredient|ingredients)["'][^>]*>([\s\S]*?)</(?:li|span|p|div|dd|td)>''',
    caseSensitive: false,
  );
  static final RegExp _microdataNameRegex = RegExp(
    r'''<(?:h1|h2|span|div|meta)\b[^>]*\bitemprop\s*=\s*["']name["'][^>]*(?:\bcontent\s*=\s*["']([^"']+)["']|>([\s\S]*?)</(?:h1|h2|span|div)>)''',
    caseSensitive: false,
  );
  static final RegExp _ogTitleRegex = RegExp(
    r'''<meta[^>]*property\s*=\s*["']og:title["'][^>]*content\s*=\s*["']([^"']+)["'][^>]*>|<meta[^>]*content\s*=\s*["']([^"']+)["'][^>]*property\s*=\s*["']og:title["'][^>]*>''',
    caseSensitive: false,
  );
  static final RegExp _h1TagRegex = RegExp(
    r'<h1\b[^>]*>([\s\S]*?)</h1>',
    caseSensitive: false,
  );
  static final RegExp _titleTagRegex = RegExp(
    r'<title\b[^>]*>([\s\S]*?)</title>',
    caseSensitive: false,
  );
  static final RegExp _ignoredHtmlBlocksRegex = RegExp(
    r'<(script|style|noscript|nav|header|footer|aside)\b[^>]*>[\s\S]*?</\1>',
    caseSensitive: false,
  );
  static final RegExp _brTagRegex = RegExp(r'<br\s*/?>', caseSensitive: false);
  static final RegExp _closingBlockTagRegex = RegExp(
    r'</(?:li|p|tr|div|h[1-6]|dt|dd|section|article)>',
    caseSensitive: false,
  );
  static final RegExp _htmlTagRegex = RegExp(r'<[^>]+>');
  static final RegExp _commaOrSemicolonRegex = RegExp(r'[,;]');
  static final RegExp _headerLeadingPunctRegex = RegExp(r'^[\s#*•—–-]+');
  static final RegExp _ingredientsHeaderRegex = RegExp(
    r'^(?:ингредиенты|продукты|состав|нам\s+понадобится|понадобится|ingredients|what\s+you(?:\x27|’)ll\s+need|what\s+you\s+need)(?=$|\s|:|\(|—|–|-|,|;)[^.!]{0,30}:?$',
    caseSensitive: false,
  );
  static final RegExp _ingredientsColonHeaderRegex = RegExp(
    r'^(?:ингредиенты|продукты|ingredients)\s*:',
    caseSensitive: false,
  );
  static final RegExp _instructionsHeaderRegex = RegExp(
    r'^(?:приготовление|способ\s+приготовления|рецепт\s+приготовления|пошагов(?:ый|ое)\s+(?:рецепт|приготовление)|инструкци[яи]|шаг\s*1(?=$|\s|:|\(|—|–|-|\.|!|,|;)|directions|instructions|preparation|method|steps|how\s+to\s+make)(?=$|\s|:|\(|—|–|-|\.|!|,|;)[^a-zа-яё0-9]{0,2}:?',
    caseSensitive: false,
  );
  static final RegExp _metaLineRegex = RegExp(
    r'^(?:порци[йяи]|время|prep\s+time|cook\s+time|total\s+time|servings|yield|калорийность|ккал)(?=$|\s|:|\(|—|–|-|\.|!|,|;)',
    caseSensitive: false,
  );
  static final RegExp _numberedStepPrefixRegex = RegExp(r'^\d{1,2}[.)]\s+');
  static final RegExp _leadingMeasureStartRegex = RegExp(
    r'^\d+(?:\s+\d+/\d+|/\d+|[.,]\d+)?(?:\s*[-–—]\s*\d+(?:[.,]\d+)?)?(?:\s*(?:кг|гр?|мл|л|kg|ml|g|l|oz|lbs?|шт|cups?|tbsp|tsp|tablespoons?|teaspoons?|ст\.?\s*л|ч\.?\s*л)|\s+[a-zA-Zа-яА-ЯёЁ(])',
    caseSensitive: false,
  );
  static final RegExp _digitRegex = RegExp(r'\d');
  static final RegExp _inlineTastePhraseRegex = RegExp(
    r'(?:^|\s|[,(])(?:по\s+вкусу|to\s+taste|optional|as\s+needed)(?=$|\s|:|\(|—|–|-|\.|!|,|;|\))',
    caseSensitive: false,
  );
  static final RegExp _dashSeparatorRegex = RegExp(r'\s+[—–-]\s+');
  static final RegExp _cookingVerbRegex = RegExp(
    r'(?:нарежьте|обжарьте|порежьте|перемешайте|варите|тушите|выпекайте|разогрейте|подавайте|добавьте|залейте|доведите\s+до\s+кипения|chop|dice|saut[eé]|simmer|preheat|bake|stir|whisk|boil|serve\s+warm|drain)',
    caseSensitive: false,
  );
  static final RegExp _nonAlnumKeyRegex = RegExp(r'[^a-zа-я0-9]+');
  static final RegExp _hasLetterRegex = RegExp(r'[a-zA-Zа-яА-ЯёЁ]');
  static final RegExp _leadingParenSepRegex = RegExp(r'^\s*[,;:—–-]');
  static final RegExp _leadingPunctRegex = RegExp(r'^[\s,:;—–-]+');
  static final RegExp _trailingPunctRegex = RegExp(r'[\s,;—–-]+$');
  static final RegExp _dashColonSplitRegex = RegExp(
    r'^(.+?)\s*(?:\s+[—–-]\s+|:\s+)(.+)$',
  );
  static final RegExp _closingParenDotsRegex = RegExp(r'\)\.+$');
  static final RegExp _trailingDotsRegex = RegExp(r'\.+$');
  static final RegExp _trailingSpaceCommaSemiRegex = RegExp(r'[\s,;]+$');
  static final RegExp _editorialPrepNoteRegex = RegExp(
    r'(?:^|\s|,)(?:note\s*\d*|substitute|pictured|feel\s+free|store[-\s]?bought|about\s+\d|approx|divided|torn|minced|chopped|diced|sliced|grated|crushed|melted|softened|beaten|peeled|seeded|trimmed|rinsed|drained|thawed|cooked|toasted|roasted|packed|heaped|level|room\s+temperature|комнатной\s+температуры|at\s+room\s+temp|long\s+or\s+short|for\s+slight|optional|plus\s+more|or\s+more|for\s+(?:pasta|cooking|frying|tossing|garnish|dusting|greasing|baking)|для\s+(?:жарки|варки|посыпки|смазывания|украшения|пасты|соуса|подачи|запекания)|мелко|крупно|нарез|натер|измельч|очищ|промыт|растоп|взбит|размягч|просе[яй])',
    caseSensitive: false,
  );
  static final RegExp _trailingDashCommentRegex = RegExp(
    r'^(?:long\s+or\s+short|or\s+|note\s*\d*)',
    caseSensitive: false,
  );
  static final RegExp _approxPrefixRegex = RegExp(
    r'^(?:about|approx\.?|approximately|around|roughly|ок\.?|около|~|≈)\s+',
    caseSensitive: false,
  );
  static final RegExp _approxSuffixRegex = RegExp(
    r'\s+(?:each|total|net|drained|approx\.?|примерно|кажд[а-яё]*)$',
    caseSensitive: false,
  );
  static final RegExp _parenMeasureSlashRegex = RegExp(
    r'\s+/\s+|(?<=[a-zA-Zа-яА-ЯёЁ.])\s*/\s*',
  );
  static final RegExp _parenMeasureRegex = RegExp(
    r'^(\d+\s+\d+/\d+|\d+/\d+|\d+(?:[.,]\d+)?(?:\s*[-–—]\s*\d+(?:[.,]\d+)?)?)\s*-?\s*([a-zA-Zа-яА-ЯёЁ.]{1,20}(?:\s+[a-zA-Zа-яА-ЯёЁ.]{1,12})?)$',
  );
  static final RegExp _trailingCommaSemiRegex = RegExp(r'[,;]+$');
  static final RegExp _amountSpecRegex = RegExp(
    r'^(\d+\s+\d+/\d+|\d+/\d+|\d+(?:[.,]\d+)?(?:\s*[-–—]\s*\d+(?:[.,]\d+)?)?)\s*(.*)$',
  );
  static final RegExp _leadingNumPrefixRegex = RegExp(
    r'^(\d+\s+\d+/\d+|\d+/\d+|\d+(?:[.,]\d+)?(?:\s*[-–—]\s*\d+(?:[.,]\d+)?)?)\s+(.+)$',
  );
  static final RegExp _gluedLeadingMeasureRegex = RegExp(
    r'^(\d+(?:[.,]\d+)?(?:\s*[-–—]\s*\d+(?:[.,]\d+)?)?)\s*(кг|гр?|мл|л|kg|ml|g|l|oz|lbs?|шт)\.?(?=\s|/|\(|$)(.*)$',
    caseSensitive: false,
  );
  static final RegExp _packingModifierRegex = RegExp(
    r'^(?:tightly\s+packed|loosely\s+packed|lightly\s+packed|firmly\s+packed|packed|heaped|heaping|scant|level|generous|rounded|с\s+горкой|без\s+горки)(?=\s|$|,|\()\s*,?\s*(?:of\s+)?',
    caseSensitive: false,
  );
  static final RegExp _slashAltMeasureRegex = RegExp(
    r'^/\s*(\d+\s+\d+/\d+|\d+/\d+|\d+(?:[.,]\d+)?(?:\s*[-–—]\s*\d+(?:[.,]\d+)?)?)\s*(.+)$',
  );
  static final RegExp _leadingSizeAdjectiveRegex = RegExp(
    r'^(?:large|medium|small|extra[\s-]+large|fresh|крупн[а-яё]*|средн[а-яё]*|небольш[а-яё]*|маленьк[а-яё]*|больш[а-яё]*|свеж[а-яё]*)\s+',
    caseSensitive: false,
  );
  static final RegExp _leadingOfWordRegex = RegExp(
    r'^of(?=\s|$)\s*',
    caseSensitive: false,
  );
  static final RegExp _trailingTasteAmountRegex = RegExp(
    r'^(.+?)(?:[\s,;—–-]+)(по\s+вкусу|по\s+желанию|для\s+подачи|to\s+taste|optional|as\s+needed|for\s+serving)\.?$',
    caseSensitive: false,
  );
  static final RegExp _trailingAmountUnitRegex = RegExp(
    r'^(.+?)\s+(\d+(?:[.,]\d+)?(?:\s*[-–—]\s*\d+(?:[.,]\d+)?)?|\d+\s+\d+/\d+|\d+/\d+)\s*([a-zA-Zа-яА-ЯёЁ.]{1,14}(?:\s+[a-zA-Zа-яА-ЯёЁ.]{1,10})?)\.?$',
  );
  static final RegExp _plainPieceUnitRegex = RegExp(
    r'^(?:шт\.?|штук[а-яё]*|pcs?\.?|pieces?)$',
    caseSensitive: false,
  );
  static final RegExp _leadingUnitRegex = RegExp(
    r'^(ст\.?\s*л\.?|ч\.?\s*л\.?|столов[а-яё]*\s+лож[а-яё]*|чайн[а-яё]*\s+лож[а-яё]*|десертн[а-яё]*\s+лож[а-яё]*|стакан[а-яё]*|щепот[а-яё]*|горст[а-яё]*|кг|гр?|грамм[а-яё]*|мл|л|литр[а-яё]*|шт\.?|штук[а-яё]*|зубч[а-яё]*|голов[а-яё]*|пуч[а-яё]*|пачк[а-яё]*|упаков[а-яё]*|уп\.?|банк[а-яё]*|бутыл[а-яё]*|ломт[а-яё]*|кусоч[а-яё]*|туш[а-яё]*|tablespoons?|tbsp\.?|teaspoons?|tsp\.?|cups?|ounces?|oz\.?|pounds?|lbs?\.?|grams?|g|kg|ml|l|pinch(?:es)?|cloves?|bunches?|bunch|cans?|bottles?|packs?|packages?|slices?|pieces?|pcs?\.?|sprigs?|stalks?)(?=\s|$|\.|,|/|\()\s*(?:of\s+)?',
    caseSensitive: false,
  );
  static final RegExp _trailingDotsOrCommasRegex = RegExp(r'[.,]+$');
  static final RegExp _knownUnitRegex = RegExp(
    r'^(?:г|гр|грамм[а-яё]*|кг|мл|л|литр[а-яё]*|ст\.?\s*л\.?|ч\.?\s*л\.?|стакан[а-яё]*|щепот[а-яё]*|шт|штук[а-яё]*|зубч[а-яё]*|голов[а-яё]*|пуч[а-яё]*|пачк[а-яё]*|уп|упаков[а-яё]*|банк[а-яё]*|бутыл[а-яё]*|ломт[а-яё]*|g|kg|ml|l|oz|lbs?|cups?|tbsp|tsp|tablespoons?|teaspoons?|pinch|pcs?|pieces?|cloves?|bunches?|bunch|cans?|packs?|slices?)$',
    caseSensitive: false,
  );
  static final RegExp _countableUnitRegex = RegExp(
    r'^(?:шт|штук[а-яё]*|pcs?|pieces?|зубч[а-яё]*|cloves?|голов[а-яё]*|пуч[а-яё]*|bunches?|bunch|пачк[а-яё]*|уп|упаков[а-яё]*|packs?|packages?|банк[а-яё]*|cans?|бутыл[а-яё]*|bottles?|ломт[а-яё]*|кусоч[а-яё]*|slices?|sprigs?|stalks?|кочан[а-яё]*)$',
    caseSensitive: false,
  );
  static final RegExp _tastePhraseRegex = RegExp(
    r'^(?:по\s+вкусу|по\s+желанию|для\s+подачи|to\s+taste|optional|as\s+needed|for\s+serving)$',
    caseSensitive: false,
  );
  static final RegExp _rangeDashSplitRegex = RegExp(r'[-–—]');
  static final RegExp _mixedFractionRegex = RegExp(r'^(\d+)\s+(\d+)/(\d+)$');
  static final RegExp _simpleFractionRegex = RegExp(r'^(\d+)/(\d+)$');
  static final RegExp _titleSiteSuffixSplitRegex = RegExp(r'\s+[|—–]\s+');
  static final RegExp _titleRecipePrefixRegex = RegExp(
    r'^(?:рецепт|recipe)\s*[:—–-]?\s+',
    caseSensitive: false,
  );
  static final RegExp _titleStepByStepSuffixRegex = RegExp(
    r',?\s*пошаговый\s+рецепт.*$',
    caseSensitive: false,
  );
  static final RegExp _titleTrailingPunctRegex = RegExp(r'[:;—–-]+$');
  static final RegExp _iconCakeRegex = RegExp(
    r'(торт|пирож|кекс|десерт|торт|чизкейк|cake|cookie|pie|brownie|dessert)',
  );
  static final RegExp _iconBreadRegex = RegExp(
    r'(хлеб|бул|выпечк|круассан|пирог|блин|оладь|сырник|bread|bakery|pancake|waffle|dough|muffin)',
  );
  static final RegExp _iconBbqRegex = RegExp(
    r'(шашлык|гриль|барбекю|мангал|стейк|bbq|grill|steak)',
  );
  static final RegExp _iconDrinksRegex = RegExp(
    r'(коктейл|лимонад|напит|смузи|глинтвейн|drink|smoothie|cocktail|punch)',
  );
  static final RegExp _iconCoffeeRegex = RegExp(
    r'(кофе|латте|капучино|чай|matcha|coffee|latte|tea)',
  );
  static final RegExp _iconEcoRegex = RegExp(
    r'(салат|овощ|веган|смузи|боул|salad|vegan|veggie|vegetable|bowl|soup)',
  );

  /// Проверяет, похожа ли введённая строка на одиночный URL.
  bool isLikelyUrl(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty || trimmed.contains('\n') || trimmed.contains('\r')) {
      return false;
    }
    if (_singleWhitespaceCharRegex.hasMatch(trimmed)) return false;

    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return true;
    }
    if (lower.startsWith('www.') && trimmed.length > 6) {
      return true;
    }
    return false;
  }

  /// Нормализует и проверяет URL перед сетевым запросом.
  /// По умолчанию разрешён только `https://`; `http://` допускается лишь для
  /// явно перечисленных хостов в [allowedInsecureHttpHosts].
  Uri normalizeUrl(
    String input, {
    Set<String>? allowedInsecureHttpHosts,
  }) {
    var trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw const RecipeImportException(RecipeImportErrorKind.emptyInput);
    }
    if (trimmed.length > _maxUrlLength) {
      throw const RecipeImportException(RecipeImportErrorKind.invalidUrl);
    }
    if (!trimmed.contains('://') && trimmed.toLowerCase().startsWith('www.')) {
      trimmed = 'https://$trimmed';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        _isPrivateOrReservedHost(uri.host)) {
      throw const RecipeImportException(RecipeImportErrorKind.invalidUrl);
    }

    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'https') {
      return uri;
    }
    if (scheme == 'http') {
      final allowed = (allowedInsecureHttpHosts ?? _allowedInsecureHttpHosts)
          .map((h) => h.trim().toLowerCase())
          .toSet();
      final cleanHost = _stripHostBrackets(uri.host.trim().toLowerCase());
      if (allowed.contains(cleanHost)) {
        return uri;
      }
      throw const RecipeImportException(
        RecipeImportErrorKind.invalidUrl,
        'HTTPS required',
      );
    }
    throw const RecipeImportException(RecipeImportErrorKind.invalidUrl);
  }

  static String _stripHostBrackets(String host) {
    if (host.startsWith('[') && host.endsWith(']') && host.length > 2) {
      return host.substring(1, host.length - 1);
    }
    return host;
  }

  static bool _isPrivateIpv4Octets(int a, int b) {
    return a == 0 ||
        a == 10 ||
        a == 127 ||
        (a == 100 && b >= 64 && b <= 127) ||
        (a == 169 && b == 254) ||
        (a == 172 && b >= 16 && b <= 31) ||
        (a == 192 && b == 168) ||
        a >= 224;
  }

  static bool _isPrivateOrReservedHost(String rawHost) {
    var host = _stripHostBrackets(rawHost.trim().toLowerCase());
    final zoneIdx = host.indexOf('%');
    if (zoneIdx != -1) {
      host = host.substring(0, zoneIdx);
    }
    if (host.isEmpty ||
        host == 'localhost' ||
        host.endsWith('.local') ||
        host.endsWith('.internal')) {
      return true;
    }

    final ipv4Match = _ipv4Regex.firstMatch(host);
    if (ipv4Match != null) {
      final a = int.parse(ipv4Match.group(1)!);
      final b = int.parse(ipv4Match.group(2)!);
      final c = int.parse(ipv4Match.group(3)!);
      final d = int.parse(ipv4Match.group(4)!);
      if (a > 255 || b > 255 || c > 255 || d > 255) {
        return true;
      }
      return _isPrivateIpv4Octets(a, b);
    }

    if (host.contains(':')) {
      try {
        final bytes = Uri.parseIPv6Address(host);
        if (bytes.every((b) => b == 0)) return true; // ::
        final isLoopback =
            bytes.sublist(0, 15).every((b) => b == 0) && bytes[15] == 1;
        if (isLoopback) return true; // ::1
        final isV4Mapped = bytes.sublist(0, 10).every((b) => b == 0) &&
            bytes[10] == 0xFF &&
            bytes[11] == 0xFF;
        if (isV4Mapped) {
          return _isPrivateIpv4Octets(bytes[12], bytes[13]);
        }
        if ((bytes[0] & 0xFE) == 0xFC) return true; // fc00::/7 ULA
        if (bytes[0] == 0xFE && (bytes[1] & 0xC0) == 0x80) {
          return true; // fe80::/10 link-local
        }
        if (bytes[0] == 0xFF) return true; // ff00::/8 multicast
      } on FormatException {
        return true;
      }
    }

    return false;
  }

  /// Загружает HTML по ссылке с ограничением числа редиректов, проверкой каждого
  /// перехода на HTTPS/отсутствие приватных адресов и потоковым лимитом размера.
  Future<ParsedRecipe> parseUrl(
    String rawUrl, {
    http.Client? client,
    required String fallbackTitle,
    int? maxRedirects,
    int? maxHtmlBytes,
    Set<String>? allowedInsecureHttpHosts,
  }) async {
    var currentUri = normalizeUrl(
      rawUrl,
      allowedInsecureHttpHosts: allowedInsecureHttpHosts,
    );
    final effectiveMaxRedirects = maxRedirects ?? _maxRedirects;
    final effectiveMaxHtmlBytes = maxHtmlBytes ?? _maxHtmlBytes;
    final activeClient = client ?? _httpClient ?? http.Client();
    final shouldClose = client == null && _httpClient == null;

    try {
      for (var hop = 0; hop <= effectiveMaxRedirects; hop++) {
        final request = http.Request('GET', currentUri)
          ..followRedirects = false
          ..maxRedirects = 0
          ..headers.addAll(const {
            'User-Agent':
                'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1',
            'Accept':
                'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
            'Accept-Language': 'ru-RU,ru;q=0.9,en-US;q=0.8,en;q=0.7',
          });

        final streamed = await activeClient.send(request).timeout(_networkTimeout);

        if (streamed.statusCode >= 300 && streamed.statusCode < 400) {
          streamed.stream.listen((_) {}).cancel().ignore();
          final location = streamed.headers['location']?.trim();
          if (location == null ||
              location.isEmpty ||
              hop == effectiveMaxRedirects) {
            throw const RecipeImportException(
              RecipeImportErrorKind.networkError,
              'Too many redirects',
            );
          }
          final nextUri = currentUri.resolve(location);
          currentUri = normalizeUrl(
            nextUri.toString(),
            allowedInsecureHttpHosts: allowedInsecureHttpHosts,
          );
          continue;
        }

        if (_blockedHttpStatusCodes.contains(streamed.statusCode)) {
          streamed.stream.listen((_) {}).cancel().ignore();
          throw RecipeImportException(
            RecipeImportErrorKind.siteBlocked,
            'HTTP ${streamed.statusCode}',
          );
        }
        if (streamed.statusCode < 200 || streamed.statusCode >= 400) {
          streamed.stream.listen((_) {}).cancel().ignore();
          throw RecipeImportException(
            RecipeImportErrorKind.networkError,
            'HTTP ${streamed.statusCode}',
          );
        }

        final bytes = await _readStreamBounded(
          streamed.stream,
          maxBytes: effectiveMaxHtmlBytes,
          timeout: _networkTimeout,
        );
        final contentType = streamed.headers['content-type'];
        final sourceUrl = currentUri.toString();
        if (_useIsolate && !kIsWeb) {
          return await Isolate.run(
            () => _decodeAndParseHtmlSync((
              bytes: bytes,
              contentType: contentType,
              sourceUrl: sourceUrl,
              fallbackTitle: fallbackTitle,
            )),
          );
        }
        final html = decodeHtmlBytes(bytes, contentType: contentType);
        return parseHtml(
          html,
          sourceUrl: sourceUrl,
          fallbackTitle: fallbackTitle,
        );
      }

      throw const RecipeImportException(
        RecipeImportErrorKind.networkError,
        'Too many redirects',
      );
    } on RecipeImportException {
      rethrow;
    } catch (e) {
      throw RecipeImportException(
        RecipeImportErrorKind.networkError,
        e.toString(),
      );
    } finally {
      if (shouldClose) {
        activeClient.close();
      }
    }
  }

  Future<List<int>> _readStreamBounded(
    Stream<List<int>> stream, {
    required int maxBytes,
    required Duration timeout,
  }) async {
    if (maxBytes <= 0) {
      stream.listen((_) {}).cancel().ignore();
      return const <int>[];
    }

    final builder = BytesBuilder(copy: false);
    final completer = Completer<List<int>>();
    late final StreamSubscription<List<int>> sub;

    void finish() {
      if (!completer.isCompleted) {
        completer.complete(builder.takeBytes());
      }
    }

    sub = stream.listen(
      (chunk) {
        if (completer.isCompleted) return;
        final remaining = maxBytes - builder.length;
        if (remaining <= 0) {
          sub.cancel().ignore();
          finish();
          return;
        }
        if (chunk.length >= remaining) {
          builder.add(chunk.sublist(0, remaining));
          sub.cancel().ignore();
          finish();
        } else {
          builder.add(chunk);
        }
      },
      onError: (Object error, StackTrace st) {
        if (!completer.isCompleted) {
          completer.completeError(error, st);
        }
      },
      onDone: finish,
      cancelOnError: true,
    );

    try {
      return await completer.future.timeout(timeout);
    } catch (_) {
      await sub.cancel().catchError((_) {});
      rethrow;
    }
  }

  /// Декодирует HTML с автоопределением UTF-8 / Windows-1251.
  String decodeHtmlBytes(List<int> bytes, {String? contentType}) {
    if (bytes.isEmpty) return '';

    final headerLower = (contentType ?? '').toLowerCase();
    final probeLen = math.min(bytes.length, 2048);
    final headLatin =
        String.fromCharCodes(bytes.sublist(0, probeLen).map((b) => b & 0x7F))
            .toLowerCase();

    final isCp1251 = headerLower.contains('windows-1251') ||
        headerLower.contains('cp1251') ||
        _cp1251CharsetRegex.hasMatch(headLatin);

    if (isCp1251) {
      final buffer = StringBuffer();
      for (final byte in bytes) {
        final b = byte & 0xFF;
        if (b < 0x80) {
          buffer.writeCharCode(b);
        } else {
          buffer.writeCharCode(_cp1251HighTable[b - 0x80]);
        }
      }
      return buffer.toString();
    }

    return utf8.decode(bytes, allowMalformed: true);
  }

  /// Раскодирует именованные и числовые HTML-сущности.
  String decodeHtmlEntities(String text) {
    if (!text.contains('&')) return text;

    var out = text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&#160;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&#039;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&mdash;', '—')
        .replaceAll('&ndash;', '–')
        .replaceAll('&laquo;', '«')
        .replaceAll('&raquo;', '»')
        .replaceAll('&hellip;', '…')
        .replaceAll('&times;', '×')
        .replaceAll('&deg;', '°')
        .replaceAll('&frac12;', '1/2')
        .replaceAll('&frac14;', '1/4')
        .replaceAll('&frac34;', '3/4')
        .replaceAll('&frac13;', '1/3')
        .replaceAll('&frac23;', '2/3');

    out = out.replaceAllMapped(
      _hexEntityRegex,
      (m) {
        final code = int.tryParse(m.group(1)!, radix: 16);
        if (code == null || code <= 0 || code > 0x10FFFF) {
          return m.group(0)!;
        }
        return String.fromCharCode(code);
      },
    );

    out = out.replaceAllMapped(
      _decEntityRegex,
      (m) {
        final code = int.tryParse(m.group(1)!);
        if (code == null || code <= 0 || code > 0x10FFFF) {
          return m.group(0)!;
        }
        return String.fromCharCode(code);
      },
    );

    return out;
  }

  /// Разбирает HTML-страницу рецепта (JSON-LD -> Microdata -> видимый текст).
  ParsedRecipe parseHtml(
    String html, {
    String? sourceUrl,
    required String fallbackTitle,
  }) {
    if (html.trim().isEmpty) {
      throw const RecipeImportException(
        RecipeImportErrorKind.noIngredientsFound,
      );
    }

    // 1. JSON-LD Schema.org/Recipe
    final jsonLdResult = _tryParseJsonLd(
      html,
      sourceUrl: sourceUrl,
      fallbackTitle: fallbackTitle,
    );
    if (jsonLdResult != null) return jsonLdResult;

    // 2. Microdata (itemprop="recipeIngredient")
    final microdataResult = _tryParseMicrodata(
      html,
      sourceUrl: sourceUrl,
      fallbackTitle: fallbackTitle,
    );
    if (microdataResult != null) return microdataResult;

    // 3. Fallback: видимый текст страницы
    final pageTitle = _extractHtmlTitle(html);
    final visibleText = _htmlToVisibleText(html);
    final parsed = parseText(
      visibleText,
      fallbackTitle: fallbackTitle,
      explicitTitle: pageTitle,
    );
    return ParsedRecipe(
      title: parsed.title,
      suggestedIcon: parsed.suggestedIcon,
      ingredients: parsed.ingredients,
      source: RecipeParseSource.local,
      sourceUrl: sourceUrl,
    );
  }

  ParsedRecipe? _tryParseJsonLd(
    String html, {
    String? sourceUrl,
    required String fallbackTitle,
  }) {
    for (final match in _jsonLdScriptRegex.allMatches(html)) {
      final rawJson = match.group(1)?.trim();
      if (rawJson == null || rawJson.isEmpty) continue;

      dynamic decoded;
      try {
        decoded = jsonDecode(rawJson);
      } catch (_) {
        continue;
      }

      final recipeObj = _findRecipeObject(decoded);
      if (recipeObj == null) continue;

      final rawList =
          recipeObj['recipeIngredient'] ?? recipeObj['ingredients'];
      if (rawList is! List || rawList.isEmpty) continue;

      final lines = <String>[];
      for (final entry in rawList) {
        if (entry is String && entry.trim().isNotEmpty) {
          lines.add(decodeHtmlEntities(_stripTags(entry)).trim());
        } else if (entry is Map && entry['name'] is String) {
          final name = (entry['name'] as String).trim();
          if (name.isNotEmpty) {
            lines.add(decodeHtmlEntities(_stripTags(name)).trim());
          }
        }
      }

      final ingredients = _buildIngredientsFromLines(lines);
      if (ingredients.isEmpty) continue;

      final rawTitle = recipeObj['name'] as String? ?? _extractHtmlTitle(html);
      final title = suggestTitle(
        rawTitle != null ? decodeHtmlEntities(_stripTags(rawTitle)) : null,
        fallbackTitle: fallbackTitle,
      );
      return ParsedRecipe(
        title: title,
        suggestedIcon: suggestIcon(title, ingredients),
        ingredients: ingredients,
        source: RecipeParseSource.local,
        sourceUrl: sourceUrl,
      );
    }
    return null;
  }

  Map<String, dynamic>? _findRecipeObject(dynamic node) {
    if (node is Map) {
      final map = Map<String, dynamic>.from(node);
      if (_isRecipeType(map['@type']) &&
          (map['recipeIngredient'] != null || map['ingredients'] != null)) {
        return map;
      }
      if (map['@graph'] != null) {
        final found = _findRecipeObject(map['@graph']);
        if (found != null) return found;
      }
      for (final value in map.values) {
        if (value is Map || value is List) {
          final found = _findRecipeObject(value);
          if (found != null) return found;
        }
      }
    } else if (node is List) {
      for (final item in node) {
        final found = _findRecipeObject(item);
        if (found != null) return found;
      }
    }
    return null;
  }

  bool _isRecipeType(dynamic typeField) {
    bool checkStr(String s) {
      final lower = s.trim().toLowerCase();
      return lower == 'recipe' ||
          lower.endsWith('/recipe') ||
          lower.endsWith(':recipe');
    }

    if (typeField is String) return checkStr(typeField);
    if (typeField is List) {
      return typeField.any((e) => e is String && checkStr(e));
    }
    return false;
  }

  ParsedRecipe? _tryParseMicrodata(
    String html, {
    String? sourceUrl,
    required String fallbackTitle,
  }) {
    final lines = <String>[];

    // <meta itemprop="recipeIngredient" content="..."> или любой тег с content=
    for (final m in _microdataMetaRegex.allMatches(html)) {
      final text = decodeHtmlEntities(m.group(1) ?? '').trim();
      if (text.isNotEmpty) lines.add(text);
    }

    // Контейнерные теги <li/span/p/div itemprop="recipeIngredient">...</...>
    for (final m in _microdataTagRegex.allMatches(html)) {
      final inner = decodeHtmlEntities(_stripTags(m.group(1) ?? ''))
          .replaceAll(_whitespaceRegex, ' ')
          .trim();
      if (inner.isNotEmpty) lines.add(inner);
    }

    if (lines.isEmpty) return null;
    final ingredients = _buildIngredientsFromLines(lines);
    if (ingredients.isEmpty) return null;

    final microNameMatch = _microdataNameRegex.firstMatch(html);
    final rawMicroTitle =
        microNameMatch?.group(1) ?? microNameMatch?.group(2);
    final rawTitle = rawMicroTitle != null
        ? decodeHtmlEntities(_stripTags(rawMicroTitle))
        : _extractHtmlTitle(html);

    final title = suggestTitle(rawTitle, fallbackTitle: fallbackTitle);
    return ParsedRecipe(
      title: title,
      suggestedIcon: suggestIcon(title, ingredients),
      ingredients: ingredients,
      source: RecipeParseSource.local,
      sourceUrl: sourceUrl,
    );
  }

  String? _extractHtmlTitle(String html) {
    final ogMatch = _ogTitleRegex.firstMatch(html);
    final og = ogMatch?.group(1) ?? ogMatch?.group(2);
    if (og != null && og.trim().isNotEmpty) {
      return decodeHtmlEntities(og.trim());
    }

    final h1Match = _h1TagRegex.firstMatch(html);
    if (h1Match != null) {
      final h1 = decodeHtmlEntities(_stripTags(h1Match.group(1)!))
          .replaceAll(_whitespaceRegex, ' ')
          .trim();
      if (h1.isNotEmpty) return h1;
    }

    final titleMatch = _titleTagRegex.firstMatch(html);
    if (titleMatch != null) {
      final t = decodeHtmlEntities(_stripTags(titleMatch.group(1)!))
          .replaceAll(_whitespaceRegex, ' ')
          .trim();
      if (t.isNotEmpty) return t;
    }

    return null;
  }

  String _htmlToVisibleText(String html) {
    var cleaned = html
        .replaceAll(_ignoredHtmlBlocksRegex, '\n')
        .replaceAll(_brTagRegex, '\n')
        .replaceAll(_closingBlockTagRegex, '\n');
    cleaned = _stripTags(cleaned);
    cleaned = decodeHtmlEntities(cleaned);
    return cleaned;
  }

  String _stripTags(String html) {
    return html.replaceAll(_htmlTagRegex, ' ');
  }

  /// Разбирает произвольный текст рецепта на русском или английском языке.
  ParsedRecipe parseText(
    String rawText, {
    required String fallbackTitle,
    String? explicitTitle,
  }) {
    final normalized = _normalizeFractions(rawText)
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .trim();

    if (normalized.isEmpty) {
      throw const RecipeImportException(RecipeImportErrorKind.emptyInput);
    }

    var rawLines = normalized
        .split('\n')
        .map((l) => l.replaceAll(_whitespaceRegex, ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    // Однострочный перечень через запятую с числами/единицами
    if (rawLines.length == 1 && rawLines.first.contains(',')) {
      final parts = rawLines.first
          .split(',')
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList();
      final partsWithQty = parts.where(_looksLikeMeasuredLine).length;
      if (parts.length >= 2 && partsWithQty >= 2) {
        rawLines = parts;
      }
    }

    final headerIdx = rawLines.indexWhere(_isIngredientsHeader);
    String? detectedTitle = explicitTitle;
    late final List<String> sectionLines;

    if (headerIdx != -1) {
      if (detectedTitle == null) {
        for (int i = headerIdx - 1; i >= 0; i--) {
          final cand = rawLines[i];
          if (!_isMetaLine(cand) && cand.length <= 60) {
            detectedTitle = cand;
            break;
          }
        }
      }

      // Проверяем, не идут ли ингредиенты в той же строке после "Ингредиенты:"
      final headerLine = rawLines[headerIdx];
      final inlineAfterColon = _extractInlineAfterHeader(headerLine);
      sectionLines = <String>[
        ...?inlineAfterColon,
      ];

      for (int i = headerIdx + 1; i < rawLines.length; i++) {
        final line = rawLines[i];
        if (_isInstructionsHeader(line)) break;
        if (line.length > 130 &&
            _hasCookingVerb(line) &&
            !_looksLikeIngredientBulletOrMeasureStart(line) &&
            sectionLines.isNotEmpty) {
          break;
        }
        sectionLines.add(line);
      }
    } else {
      // Без явного заголовка «Ингредиенты»
      int start = 0;
      if (rawLines.length >= 3 && detectedTitle == null) {
        final first = rawLines.first;
        final remainingWithMeasurements =
            rawLines.skip(1).where(_looksLikeMeasuredLine).length;
        if (!_looksLikeMeasuredLine(first) &&
            !_hasBulletPrefix(first) &&
            !first.contains(',') &&
            first.length <= 50 &&
            remainingWithMeasurements >= 2) {
          detectedTitle = first;
          start = 1;
        }
      }

      sectionLines = <String>[];
      for (int i = start; i < rawLines.length; i++) {
        final line = rawLines[i];
        if (_isInstructionsHeader(line)) break;
        if (line.length > 120 &&
            _hasCookingVerb(line) &&
            !_looksLikeIngredientBulletOrMeasureStart(line) &&
            sectionLines.isNotEmpty) {
          break;
        }
        sectionLines.add(line);
      }
    }

    final filtered = sectionLines
        .where((line) => !_shouldSkipSectionLine(line))
        .toList();

    final ingredients = _buildIngredientsFromLines(filtered);
    if (ingredients.isEmpty) {
      throw const RecipeImportException(
        RecipeImportErrorKind.noIngredientsFound,
      );
    }

    final title = suggestTitle(detectedTitle, fallbackTitle: fallbackTitle);
    return ParsedRecipe(
      title: title,
      suggestedIcon: suggestIcon(title, ingredients),
      ingredients: ingredients,
      source: RecipeParseSource.local,
    );
  }

  List<String>? _extractInlineAfterHeader(String line) {
    final idx = line.indexOf(':');
    if (idx == -1 || idx >= line.length - 1) return null;
    final tail = line.substring(idx + 1).trim();
    if (tail.isEmpty) return null;
    if (tail.contains(',') || tail.contains(';')) {
      return tail
          .split(_commaOrSemicolonRegex)
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [tail];
  }

  bool _isIngredientsHeader(String line) {
    final clean = line.replaceAll(_headerLeadingPunctRegex, '').trim();
    return _ingredientsHeaderRegex.hasMatch(clean) ||
        _ingredientsColonHeaderRegex.hasMatch(clean);
  }

  bool _isInstructionsHeader(String line) {
    final clean = line.replaceAll(_headerLeadingPunctRegex, '').trim();
    return _instructionsHeaderRegex.hasMatch(clean);
  }

  bool _isMetaLine(String line) {
    final clean = line.toLowerCase();
    return _metaLineRegex.hasMatch(clean);
  }

  bool _hasBulletPrefix(String line) {
    return _leadingBulletDetectRegex.hasMatch(line);
  }

  bool _looksLikeIngredientBulletOrMeasureStart(String line) {
    final trimmed = line.trim();
    if (_nonNumberedBulletRegex.hasMatch(trimmed)) return true;
    // Нумерованный шаг ("1. Порежьте...", "2) Mix...") не считаем строкой ингредиента.
    if (_numberedStepPrefixRegex.hasMatch(trimmed)) return false;
    return _leadingMeasureStartRegex.hasMatch(trimmed);
  }

  bool _looksLikeMeasuredLine(String line) {
    final hasDigitOrFraction = _digitRegex.hasMatch(line);
    final hasTastePhrase = _inlineTastePhraseRegex.hasMatch(line);
    final hasDashSep = _dashSeparatorRegex.hasMatch(line);
    return hasDigitOrFraction || hasTastePhrase || hasDashSep;
  }

  bool _hasCookingVerb(String line) {
    return _cookingVerbRegex.hasMatch(line);
  }

  bool _shouldSkipSectionLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return true;
    // Подзаголовки секций вроде "Для соуса:", "Для теста:", "For the sauce:"
    if (trimmed.endsWith(':')) return true;
    if (_isMetaLine(trimmed)) return true;

    // Нумерованные шаги готовки (например "1. Порежьте лук и обжарьте...")
    if (_numberedStepPrefixRegex.hasMatch(trimmed) &&
        trimmed.length > 55 &&
        _hasCookingVerb(trimmed)) {
      return true;
    }

    // Длинные предложения без маркеров/разделителей — это шаги приготовления
    if (trimmed.length > 100 &&
        _hasCookingVerb(trimmed) &&
        !_looksLikeIngredientBulletOrMeasureStart(trimmed)) {
      return true;
    }
    return false;
  }

  List<RecipeIngredient> _buildIngredientsFromLines(List<String> rawLines) {
    final merged = <RecipeIngredient>[];
    final indexByKey = <String, int>{};

    for (final rawLine in rawLines) {
      final parsed = parseIngredientLine(rawLine);
      if (parsed == null) continue;

      final normKey = _normalizeIngredientKey(parsed.name);
      final existingIdx = indexByKey[normKey];
      if (existingIdx != null) {
        final prev = merged[existingIdx];
        final combinedNote = _combineNotes(prev.note, parsed.note);
        final shouldSumQty = prev.note == null && parsed.note == null;
        merged[existingIdx] = prev.copyWith(
          quantity: shouldSumQty
              ? (prev.quantity + parsed.quantity).clamp(1, 999)
              : math.max(prev.quantity, parsed.quantity).clamp(1, 999),
          note: combinedNote,
        );
      } else {
        final idx = merged.length;
        indexByKey[normKey] = idx;
        merged.add(
          RecipeIngredient(
            id: 'ing_$idx',
            name: parsed.name,
            quantity: parsed.quantity,
            note: parsed.note,
          ),
        );
      }
    }

    return merged;
  }

  String _normalizeIngredientKey(String name) {
    return name
        .toLowerCase()
        .replaceAll('ё', 'е')
        .replaceAll(_nonAlnumKeyRegex, ' ')
        .trim();
  }

  String? _combineNotes(String? a, String? b) {
    if (a == null || a.isEmpty) return b;
    if (b == null || b.isEmpty) return a;
    if (a.toLowerCase() == b.toLowerCase()) return a;
    final joined = '$a + $b';
    return joined.length > 500 ? a : joined;
  }

  /// Разбирает одну строку ингредиента на `name`, целочисленное `quantity` и `note`.
  RecipeIngredient? parseIngredientLine(String rawLine) {
    var line = _normalizeFractions(rawLine).replaceAll('\u00A0', ' ').trim();
    if (line.isEmpty) return null;

    // Убираем маркеры списка: буллеты, чекбоксы (▢, ☐ и др.), нумерацию "1. ", "2) "
    line = line.replaceFirst(_leadingBulletStripRegex, '');
    line = line.replaceAll(_whitespaceRegex, ' ').trim();
    if (line.isEmpty || line.length < 2) return null;
    if (!_hasLetterRegex.hasMatch(line)) return null;

    final extracted = _extractBalancedTrailingParentheticals(line);
    final baseLine = extracted.base;
    final trailingMeasures = <String>[];
    final keptQualifiers = <String>[];
    String? trailingTasteNote;

    for (final rawParen in extracted.parens) {
      final hadLeadingSeparator = _leadingParenSepRegex.hasMatch(rawParen);
      final cleanInner = rawParen
          .replaceFirst(_leadingPunctRegex, '')
          .replaceFirst(_trailingPunctRegex, '')
          .replaceAll(_whitespaceRegex, ' ')
          .trim();
      if (cleanInner.isEmpty) continue;

      if (_isTastePhrase(cleanInner)) {
        trailingTasteNote =
            trailingTasteNote ?? _combineNotes(null, cleanInner);
      } else if (_looksLikeParentheticalMeasure(cleanInner)) {
        trailingMeasures.add(cleanInner);
      } else if (!hadLeadingSeparator &&
          !cleanInner.contains('(') &&
          !cleanInner.contains(')') &&
          cleanInner.length <= 20 &&
          !_looksLikeEditorialOrPrepNote(cleanInner)) {
        keptQualifiers.add(cleanInner);
      }
      // Иначе отбрасываем редакционные комментарии и примечания подготовки
      // (например WPRM `(, torn by hand ... - Note 1)`).
    }

    String? parsedName;
    var parsedQuantity = 1;
    String? parsedNote;
    var hasParsedAmount = false;

    // Паттерн 1: Явный разделитель тире или двоеточие ("Говядина — 500 г", "Яйца - 3 шт")
    final dashMatch = _dashColonSplitRegex.firstMatch(baseLine);
    if (dashMatch != null) {
      final left = dashMatch.group(1)!.trim();
      final right = dashMatch.group(2)!.trim();
      if (_hasBalancedParens(left)) {
        final amount = _parseAmountSpec(right);
        if (amount != null && left.isNotEmpty) {
          parsedName = left;
          parsedQuantity = amount.quantity;
          parsedNote = amount.note;
          hasParsedAmount = true;
        }
      }
    }

    // Паттерн 2: Количество + единица в начале строки ("2 cups flour", "500 г курицы", "3 large eggs")
    if (parsedName == null) {
      final leading = _tryParseLeadingAmount(baseLine);
      if (leading != null) {
        parsedName = leading.name;
        parsedQuantity = leading.quantity;
        parsedNote = leading.note;
        hasParsedAmount = true;
      }
    }

    // Паттерн 3: Количество + единица в конце строки ("Молоко 250 мл", "Соль по вкусу")
    if (parsedName == null) {
      final trailing = _tryParseTrailingAmount(baseLine);
      if (trailing != null) {
        parsedName = trailing.name;
        parsedQuantity = trailing.quantity;
        parsedNote = trailing.note;
        hasParsedAmount = true;
      }
    }

    parsedName ??= baseLine;

    final inlineStripped = _stripTrailingInlineCommentary(parsedName);
    parsedName = inlineStripped.name;
    if (inlineStripped.extraNote != null) {
      parsedNote = _combineNotes(parsedNote, inlineStripped.extraNote);
    }

    if (!hasParsedAmount && trailingMeasures.isNotEmpty) {
      final firstMeasure = trailingMeasures.first;
      final stripped = _stripMeasureApprox(firstMeasure);
      final parsedMeasure = _parseAmountSpec(stripped);
      if (parsedMeasure != null) {
        parsedQuantity = parsedMeasure.quantity;
        parsedNote = stripped != firstMeasure && parsedMeasure.note != null
            ? firstMeasure
            : parsedMeasure.note;
        hasParsedAmount = true;
      } else {
        parsedNote = _combineNotes(parsedNote, '($firstMeasure)');
      }
      for (var i = 1; i < trailingMeasures.length; i++) {
        parsedNote = parsedNote == null
            ? '(${trailingMeasures[i]})'
            : '$parsedNote (${trailingMeasures[i]})';
      }
    } else if (trailingMeasures.isNotEmpty) {
      for (final m in trailingMeasures) {
        parsedNote = parsedNote == null ? '($m)' : '$parsedNote ($m)';
      }
    }

    if (trailingTasteNote != null) {
      parsedNote = _combineNotes(parsedNote, trailingTasteNote);
    }

    if (keptQualifiers.isNotEmpty) {
      final qualifierSuffix = keptQualifiers.map((q) => '($q)').join(' ');
      parsedName = '$parsedName $qualifierSuffix';
    }

    return _finalizeIngredient(
      name: parsedName,
      quantity: parsedQuantity,
      note: parsedNote,
    );
  }

  ({String base, List<String> parens}) _extractBalancedTrailingParentheticals(
    String input,
  ) {
    var current = input.trim();
    final parens = <String>[];

    while (current.endsWith(')') || _closingParenDotsRegex.hasMatch(current)) {
      if (!current.endsWith(')')) {
        current = current.replaceFirst(_trailingDotsRegex, '').trim();
      }
      var depth = 0;
      var openIdx = -1;
      for (var i = current.length - 1; i >= 0; i--) {
        final code = current.codeUnitAt(i);
        if (code == 0x29 /* ) */) {
          depth++;
        } else if (code == 0x28 /* ( */) {
          depth--;
          if (depth == 0) {
            openIdx = i;
            break;
          }
        }
      }
      if (openIdx <= 0) break;
      final before = current.substring(0, openIdx).trim();
      if (before.isEmpty) break;
      final innerRaw = current.substring(openIdx + 1, current.length - 1);
      parens.insert(0, innerRaw);
      current = before.replaceFirst(_trailingSpaceCommaSemiRegex, '').trim();
    }

    return (base: current, parens: parens);
  }

  bool _hasBalancedParens(String text) {
    var depth = 0;
    for (var i = 0; i < text.length; i++) {
      final code = text.codeUnitAt(i);
      if (code == 0x28 /* ( */) {
        depth++;
      } else if (code == 0x29 /* ) */) {
        depth--;
        if (depth < 0) return false;
      }
    }
    return depth == 0;
  }

  String _stripUnbalancedParentheses(String text) {
    final unmatched = <int>{};
    final openStack = <int>[];

    for (var i = 0; i < text.length; i++) {
      final code = text.codeUnitAt(i);
      if (code == 0x28 /* ( */) {
        openStack.add(i);
      } else if (code == 0x29 /* ) */) {
        if (openStack.isEmpty) {
          unmatched.add(i);
        } else {
          openStack.removeLast();
        }
      }
    }
    unmatched.addAll(openStack);
    if (unmatched.isEmpty) return text;

    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (!unmatched.contains(i)) {
        buffer.writeCharCode(text.codeUnitAt(i));
      }
    }
    return buffer.toString().replaceAll(_whitespaceRegex, ' ').trim();
  }

  bool _looksLikeEditorialOrPrepNote(String text) {
    return _editorialPrepNoteRegex.hasMatch(text);
  }

  ({String name, String? extraNote}) _stripTrailingInlineCommentary(
    String input,
  ) {
    var current = input.trim();
    String? extraNote;

    // Шаг A: Отрезаем хвостовой комментарий после тире вне скобок
    // (например "walnuts – substitute cashews..." или "pasta of choice – long or short ...").
    int? dashStart;
    int? dashEnd;
    var depth = 0;
    for (var i = 0; i < current.length; i++) {
      final code = current.codeUnitAt(i);
      if (code == 0x28 /* ( */) {
        depth++;
      } else if (code == 0x29 /* ) */) {
        if (depth > 0) depth--;
      } else if (depth == 0 &&
          (code == 0x2014 || code == 0x2013 || code == 0x2D)) {
        if (i > 0 && current.codeUnitAt(i - 1) == 0x20) {
          var start = i - 1;
          while (start > 0 && current.codeUnitAt(start - 1) == 0x20) {
            start--;
          }
          var end = i + 1;
          while (end < current.length && current.codeUnitAt(end) == 0x20) {
            end++;
          }
          if (end > i + 1) {
            dashStart = start;
            dashEnd = end;
            break;
          }
        }
      }
    }

    if (dashStart != null && dashEnd != null) {
      final left = current.substring(0, dashStart).trim();
      final right = current.substring(dashEnd).trim();
      if (left.length >= 2 &&
          _hasLetterRegex.hasMatch(left) &&
          right.isNotEmpty) {
        final shouldStrip = _isTastePhrase(right) ||
            _looksLikeEditorialOrPrepNote(right) ||
            right.length > 15 ||
            right.contains(',') ||
            right.contains('(') ||
            right.split(_whitespaceRegex).length >= 3 ||
            _trailingDashCommentRegex.hasMatch(right);
        if (shouldStrip) {
          if (_isTastePhrase(right)) {
            extraNote = right;
          }
          current = left;
        }
      }
    }

    // Шаг B: Отрезаем пояснение после запятой вне скобок
    // (например "kale leaves , torn by hand..." или "Parmesan , for serving").
    int? commaIdx;
    depth = 0;
    for (var i = 0; i < current.length; i++) {
      final code = current.codeUnitAt(i);
      if (code == 0x28 /* ( */) {
        depth++;
      } else if (code == 0x29 /* ) */) {
        if (depth > 0) depth--;
      } else if (depth == 0 && code == 0x2C /* , */) {
        commaIdx = i;
        break;
      }
    }

    if (commaIdx != null && commaIdx > 0) {
      final hadSpaceBeforeComma = current.codeUnitAt(commaIdx - 1) == 0x20;
      final left = current.substring(0, commaIdx).trim();
      final right = current.substring(commaIdx + 1).trim();
      if (left.length >= 2 &&
          _hasLetterRegex.hasMatch(left) &&
          right.isNotEmpty) {
        if (_isTastePhrase(right)) {
          extraNote = _combineNotes(extraNote, right);
          current = left;
        } else if (hadSpaceBeforeComma ||
            _looksLikeEditorialOrPrepNote(right) ||
            right.length > 24 ||
            right.contains('(') ||
            right.split(_whitespaceRegex).length >= 4) {
          current = left;
        }
      }
    }

    return (name: current, extraNote: extraNote);
  }

  String _stripMeasureApprox(String text) {
    return text
        .trim()
        .replaceFirst(_approxPrefixRegex, '')
        .replaceFirst(_approxSuffixRegex, '')
        .trim();
  }

  bool _looksLikeParentheticalMeasure(String inner) {
    final cleaned = _stripMeasureApprox(inner);
    if (cleaned.isEmpty) return false;

    final segments = cleaned.split(_parenMeasureSlashRegex);
    for (final rawSeg in segments) {
      final seg = _stripMeasureApprox(rawSeg);
      if (seg.isEmpty) return false;
      final match = _parenMeasureRegex.firstMatch(seg);
      if (match == null) return false;
      final unit = match.group(2)!.trim();
      if (!_isKnownUnit(unit)) return false;
    }
    return true;
  }

  ({int quantity, String? note})? _parseAmountSpec(String text) {
    final clean = text.trim().replaceFirst(_trailingCommaSemiRegex, '').trim();
    if (clean.isEmpty) return null;

    if (_isTastePhrase(clean)) {
      return (quantity: 1, note: clean);
    }

    // Диапазон "2-3 шт." или "2-3 зубчика" или "200-250 г"
    final match = _amountSpecRegex.firstMatch(clean);
    if (match == null) return null;

    final numToken = match.group(1)!.trim();
    final rest = match.group(2)!.trim();

    // Предотвращаем ложное срабатывание, если "правая" часть содержит длинное описание (не единицу)
    if (rest.split(_whitespaceRegex).length > 4) return null;

    final classified = _classifyQuantityAndUnit(numToken, rest);
    return classified;
  }

  ({String name, int quantity, String? note})? _tryParseLeadingAmount(
    String line,
  ) {
    late final String numToken;
    late String remaining;
    String? primaryUnit;
    var usedGluedForm = false;

    final numPrefixMatch = _leadingNumPrefixRegex.firstMatch(line);

    if (numPrefixMatch != null) {
      numToken = numPrefixMatch.group(1)!.trim();
      remaining = numPrefixMatch.group(2)!.trim();

      final unitMatch = _leadingUnitRegex.firstMatch(remaining);
      if (unitMatch != null) {
        final rawUnit = unitMatch.group(1)!.trim();
        final afterUnit = remaining.substring(unitMatch.end).trim();
        if (afterUnit.isNotEmpty) {
          primaryUnit = rawUnit;
          remaining = afterUnit;
        }
      }
    } else {
      // Случай склеенных цифр и единицы ("500г муки", "500g / 1 lb pasta of choice", "2л молока")
      final gluedMatch = _gluedLeadingMeasureRegex.firstMatch(line);
      if (gluedMatch == null) return null;

      numToken = gluedMatch.group(1)!.trim();
      primaryUnit = gluedMatch.group(2)!.trim();
      remaining = gluedMatch.group(3)!.trim();
      usedGluedForm = true;
      if (remaining.isEmpty) return null;
    }

    final extraMeasures = <String>[];
    for (var step = 0; step < 4 && remaining.isNotEmpty; step++) {
      var progressed = false;

      if (primaryUnit == null && !usedGluedForm) {
        final unitMatch = _leadingUnitRegex.firstMatch(remaining);
        if (unitMatch != null) {
          final afterUnit = remaining.substring(unitMatch.end).trim();
          if (afterUnit.isNotEmpty) {
            primaryUnit = unitMatch.group(1)!.trim();
            remaining = afterUnit;
            progressed = true;
          }
        }
      }

      if (!progressed && primaryUnit != null) {
        final packingMatch = _packingModifierRegex.firstMatch(remaining);
        if (packingMatch != null) {
          final afterPacking = remaining.substring(packingMatch.end).trim();
          if (afterPacking.isNotEmpty) {
            remaining = afterPacking;
            progressed = true;
          }
        }
      }

      if (!progressed && remaining.startsWith('/')) {
        final slashMatch = _slashAltMeasureRegex.firstMatch(remaining);
        if (slashMatch != null) {
          final altNum = slashMatch.group(1)!.trim();
          final altTail = slashMatch.group(2)!.trim();
          final altUnitMatch = _leadingUnitRegex.firstMatch(altTail);
          if (altUnitMatch != null) {
            final altUnit = altUnitMatch.group(1)!.trim();
            final afterAlt = altTail.substring(altUnitMatch.end).trim();
            if (afterAlt.isNotEmpty) {
              extraMeasures.add('/ $altNum $altUnit');
              remaining = afterAlt;
              progressed = true;
            }
          }
        }
      }

      if (!progressed && remaining.startsWith('(')) {
        final parenConsumed = _consumeLeadingParentheticalMeasure(remaining);
        if (parenConsumed != null) {
          extraMeasures.add('(${parenConsumed.inner})');
          remaining = parenConsumed.remainder;
          progressed = true;
        }
      }

      if (!progressed) break;
    }

    if (remaining.isEmpty) return null;

    if (primaryUnit != null) {
      final classified = _classifyQuantityAndUnit(numToken, primaryUnit);
      final combinedNote = _appendExtraMeasures(classified.note, extraMeasures);
      return (
        name: remaining,
        quantity: classified.quantity,
        note: combinedNote,
      );
    }

    // Без единицы ("3 яйца", "3 large eggs", "1/2 avocado")
    final sizeStripped = remaining.replaceFirst(_leadingSizeAdjectiveRegex, '');
    final finalName = sizeStripped.isNotEmpty ? sizeStripped : remaining;
    final parsedNum = _parseUpperBoundNumber(numToken);
    final isIntegerQty = _isWholeNumber(parsedNum) && !numToken.contains('/');

    if (isIntegerQty && parsedNum >= 1 && parsedNum <= 999) {
      final baseNote = (numToken.contains('-') || numToken.contains('–'))
          ? numToken
          : null;
      return (
        name: finalName,
        quantity: parsedNum.round(),
        note: _appendExtraMeasures(baseNote, extraMeasures),
      );
    }

    return (
      name: finalName,
      quantity: 1,
      note: _appendExtraMeasures(numToken, extraMeasures),
    );
  }

  ({String inner, String remainder})? _consumeLeadingParentheticalMeasure(
    String text,
  ) {
    if (!text.startsWith('(')) return null;
    var depth = 0;
    var closeIdx = -1;
    for (var i = 0; i < text.length; i++) {
      final code = text.codeUnitAt(i);
      if (code == 0x28 /* ( */) {
        depth++;
      } else if (code == 0x29 /* ) */) {
        depth--;
        if (depth == 0) {
          closeIdx = i;
          break;
        }
      }
    }
    if (closeIdx <= 1) return null;

    final inner = text.substring(1, closeIdx).trim();
    if (!_looksLikeParentheticalMeasure(inner)) return null;

    final remainder = text
        .substring(closeIdx + 1)
        .trim()
        .replaceFirst(_leadingOfWordRegex, '')
        .trim();
    if (remainder.isEmpty) return null;

    return (inner: inner, remainder: remainder);
  }

  String? _appendExtraMeasures(String? baseNote, List<String> extraMeasures) {
    if (extraMeasures.isEmpty) return baseNote;
    final extra = extraMeasures.join(' ').trim();
    if (baseNote == null || baseNote.isEmpty) return extra;
    return '$baseNote $extra';
  }

  ({String name, int quantity, String? note})? _tryParseTrailingAmount(
    String line,
  ) {
    // Вкус без чисел в конце ("Соль по вкусу", "Black pepper to taste")
    final tasteMatch = _trailingTasteAmountRegex.firstMatch(line);
    if (tasteMatch != null) {
      final name = tasteMatch.group(1)!.trim();
      final taste = tasteMatch.group(2)!.trim();
      if (name.isNotEmpty) {
        return (name: name, quantity: 1, note: taste);
      }
    }

    // Число + единица в конце ("Молоко 250 мл", "Картофель 4 шт.")
    final trailingMatch = _trailingAmountUnitRegex.firstMatch(line);
    if (trailingMatch != null) {
      final name = trailingMatch.group(1)!.trim();
      final numToken = trailingMatch.group(2)!.trim();
      final unit = trailingMatch.group(3)!.trim();
      if (name.isNotEmpty && _isKnownUnit(unit)) {
        final classified = _classifyQuantityAndUnit(numToken, unit);
        return (
          name: name,
          quantity: classified.quantity,
          note: classified.note,
        );
      }
    }

    return null;
  }

  ({int quantity, String? note}) _classifyQuantityAndUnit(
    String numToken,
    String rawUnit,
  ) {
    final unitClean = rawUnit.trim().replaceAll(_whitespaceRegex, ' ');
    final parsedNum = _parseUpperBoundNumber(numToken);
    final compactSpec = unitClean.isEmpty ? numToken : '$numToken $unitClean';

    if (unitClean.isEmpty || _isCountableUnit(unitClean)) {
      final qty = (parsedNum >= 1 && parsedNum <= 999 && _isWholeNumber(parsedNum))
          ? parsedNum.round()
          : 1;
      final isPlainPieceUnit = unitClean.isEmpty ||
          _plainPieceUnitRegex.hasMatch(unitClean);
      final hasRange =
          numToken.contains('-') || numToken.contains('–') || numToken.contains('—');
      final note = (!isPlainPieceUnit || hasRange || !_isWholeNumber(parsedNum))
          ? compactSpec
          : null;
      return (quantity: qty, note: note);
    }

    // Вес / объём / ложки / стаканы -> quantity = 1, измерение идёт в note
    return (quantity: 1, note: compactSpec);
  }

  bool _isKnownUnit(String unit) {
    final clean = unit.trim().toLowerCase().replaceAll(_trailingDotsOrCommasRegex, '');
    return _knownUnitRegex.hasMatch(clean);
  }

  bool _isCountableUnit(String unit) {
    final clean = unit.trim().toLowerCase().replaceAll(_trailingDotsOrCommasRegex, '');
    return _countableUnitRegex.hasMatch(clean);
  }

  bool _isTastePhrase(String text) {
    return _tastePhraseRegex.hasMatch(text.trim());
  }

  double _parseUpperBoundNumber(String token) {
    final parts = token.split(_rangeDashSplitRegex);
    final last = parts.last.trim();
    // Смешанная дробь "1 1/2"
    final mixed = _mixedFractionRegex.firstMatch(last);
    if (mixed != null) {
      final whole = double.parse(mixed.group(1)!);
      final num = double.parse(mixed.group(2)!);
      final den = double.parse(mixed.group(3)!);
      return den == 0 ? whole : whole + (num / den);
    }
    // Простая дробь "1/2"
    final frac = _simpleFractionRegex.firstMatch(last);
    if (frac != null) {
      final num = double.parse(frac.group(1)!);
      final den = double.parse(frac.group(2)!);
      return den == 0 ? 1.0 : num / den;
    }
    return double.tryParse(last.replaceAll(',', '.')) ?? 1.0;
  }

  bool _isWholeNumber(double value) => (value - value.roundToDouble()).abs() < 0.001;

  RecipeIngredient? _finalizeIngredient({
    required String name,
    required int quantity,
    required String? note,
  }) {
    var cleanName = _stripUnbalancedParentheses(name)
        .replaceAll(_leadingPunctRegex, '')
        .replaceAll(_trailingPunctRegex, '')
        .replaceAll(_whitespaceRegex, ' ')
        .trim();

    if (cleanName.isEmpty || cleanName.length < 2) return null;
    if (cleanName.length > 200) {
      cleanName = cleanName.substring(0, 200).trim();
    }
    cleanName = _capitalizeFirst(cleanName);

    String? cleanNote = note?.replaceAll(_whitespaceRegex, ' ').trim();
    if (cleanNote != null && cleanNote.isEmpty) {
      cleanNote = null;
    } else if (cleanNote != null && cleanNote.length > 500) {
      cleanNote = cleanNote.substring(0, 500).trim();
    }

    return RecipeIngredient(
      id: '',
      name: cleanName,
      quantity: quantity.clamp(1, 999),
      note: cleanNote,
    );
  }

  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  String _normalizeFractions(String text) {
    return text
        .replaceAll('½', '1/2')
        .replaceAll('⅓', '1/3')
        .replaceAll('⅔', '2/3')
        .replaceAll('¼', '1/4')
        .replaceAll('¾', '3/4')
        .replaceAll('⅕', '1/5')
        .replaceAll('⅖', '2/5')
        .replaceAll('⅗', '3/5')
        .replaceAll('⅘', '4/5')
        .replaceAll('⅙', '1/6')
        .replaceAll('⅚', '5/6')
        .replaceAll('⅛', '1/8')
        .replaceAll('⅜', '3/8')
        .replaceAll('⅝', '5/8')
        .replaceAll('⅞', '7/8');
  }

  /// Формирует аккуратное короткое название списка длиной до [ShoppingList.maxNameLength].
  String suggestTitle(String? rawTitle, {required String fallbackTitle}) {
    var title = (rawTitle ?? '').replaceAll(_whitespaceRegex, ' ').trim();
    if (title.isEmpty) return _clampTitle(fallbackTitle);

    // Отрезаем хвост названия сайта ("Борщ — рецепт с фото | Еда.ру")
    title = title.split(_titleSiteSuffixSplitRegex).first.trim();
    title = title.replaceFirst(_titleRecipePrefixRegex, '');
    title = title.replaceFirst(_titleStepByStepSuffixRegex, '');
    title = title.replaceFirst(_titleTrailingPunctRegex, '').trim();
    if (title.isEmpty) return _clampTitle(fallbackTitle);

    if (title.length >= 3 &&
        title == title.toUpperCase() &&
        title != title.toLowerCase()) {
      title = title[0].toUpperCase() + title.substring(1).toLowerCase();
    } else {
      title = _capitalizeFirst(title);
    }
    return _clampTitle(title);
  }

  String _clampTitle(String title) {
    const maxLen = ShoppingList.maxNameLength;
    if (title.length <= maxLen) return title;
    final slice = title.substring(0, maxLen).trim();
    final lastSpace = slice.lastIndexOf(' ');
    if (lastSpace >= 10) {
      return slice.substring(0, lastSpace).trim();
    }
    return slice;
  }

  /// Подбирает тематическую иконку из `ListIconResolver.availableIcons`.
  String suggestIcon(String title, List<RecipeIngredient> ingredients) {
    final lower = title.toLowerCase();
    if (_iconCakeRegex.hasMatch(lower)) {
      return 'cake';
    }
    if (_iconBreadRegex.hasMatch(lower)) {
      return 'bread';
    }
    if (_iconBbqRegex.hasMatch(lower)) {
      return 'bbq';
    }
    if (_iconDrinksRegex.hasMatch(lower)) {
      return 'drinks';
    }
    if (_iconCoffeeRegex.hasMatch(lower)) {
      return 'coffee';
    }
    if (_iconEcoRegex.hasMatch(lower)) {
      return 'eco';
    }
    return 'meat';
  }

  /// Таблица соответствия байтов `0x80..0xFF` кодировки Windows-1251 символам Unicode.
  static const List<int> _cp1251HighTable = [
    0x0402, 0x0403, 0x201A, 0x0453, 0x201E, 0x2026, 0x2020, 0x2021,
    0x20AC, 0x2030, 0x0409, 0x2039, 0x040A, 0x040C, 0x040B, 0x040F,
    0x0452, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014,
    0x0020, 0x2122, 0x0459, 0x203A, 0x045A, 0x045C, 0x045B, 0x045F,
    0x00A0, 0x040E, 0x045E, 0x0408, 0x00A4, 0x0490, 0x00A6, 0x00A7,
    0x0401, 0x00A9, 0x0404, 0x00AB, 0x00AC, 0x00AD, 0x00AE, 0x0407,
    0x00B0, 0x00B1, 0x0406, 0x0456, 0x0491, 0x00B5, 0x00B6, 0x00B7,
    0x0451, 0x2116, 0x0454, 0x00BB, 0x0458, 0x0405, 0x0455, 0x0457,
    0x0410, 0x0411, 0x0412, 0x0413, 0x0414, 0x0415, 0x0416, 0x0417,
    0x0418, 0x0419, 0x041A, 0x041B, 0x041C, 0x041D, 0x041E, 0x041F,
    0x0420, 0x0421, 0x0422, 0x0423, 0x0424, 0x0425, 0x0426, 0x0427,
    0x0428, 0x0429, 0x042A, 0x042B, 0x042C, 0x042D, 0x042E, 0x042F,
    0x0430, 0x0431, 0x0432, 0x0433, 0x0434, 0x0435, 0x0436, 0x0437,
    0x0438, 0x0439, 0x043A, 0x043B, 0x043C, 0x043D, 0x043E, 0x043F,
    0x0440, 0x0441, 0x0442, 0x0443, 0x0444, 0x0445, 0x0446, 0x0447,
    0x0448, 0x0449, 0x044A, 0x044B, 0x044C, 0x044D, 0x044E, 0x044F,
  ];
}
