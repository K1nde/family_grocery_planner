import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import '../../../core/logging/app_logger.dart';
import '../../items/utils/list_icon_resolver.dart';
import '../models/parsed_recipe.dart';
import 'local_recipe_parser.dart';

/// Вызов облачной функции разбора рецепта (выделен для тестируемости).
typedef RecipeCloudCaller = Future<Map<String, dynamic>> Function(
  String name,
  Map<String, dynamic> data,
);

/// Гибридный сервис импорта рецептов:
/// 1) При наличии авторизованной сессии пытается разобрать ссылку/текст через
///    серверную Cloud Function `parseRecipe` на базе Gemini AI.
/// 2) При отсутствии ключа, сети на сервере, лимите или ошибке мгновенно
///    переключается на встроенный офлайн/HTML парсер [LocalRecipeParser].
class RecipeImportService {
  RecipeImportService({
    RecipeCloudCaller? cloudCaller,
    http.Client? httpClient,
    LocalRecipeParser? localParser,
    bool Function()? isCloudAvailable,
  })  : _cloudCaller = cloudCaller ?? _defaultCloudCaller,
        _hasCustomCloudCaller = cloudCaller != null,
        _httpClient = httpClient,
        _localParser = localParser ?? LocalRecipeParser(httpClient: httpClient),
        _isCloudAvailable = isCloudAvailable ?? _defaultIsCloudAvailable;

  final RecipeCloudCaller _cloudCaller;
  final bool _hasCustomCloudCaller;
  final http.Client? _httpClient;
  final LocalRecipeParser _localParser;
  final bool Function() _isCloudAvailable;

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
    final callable = FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable(
      name,
      options: HttpsCallableOptions(
        timeout: const Duration(seconds: 15),
      ),
    );
    final result = await callable.call<Object?>(data);
    final raw = result.data;
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  /// Разбирает введённую пользователем ссылку или текст рецепта.
  Future<ParsedRecipe> parse({
    required String input,
    required String languageCode,
    required String fallbackTitle,
  }) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw const RecipeImportException(RecipeImportErrorKind.emptyInput);
    }

    final isUrl = _localParser.isLikelyUrl(trimmed);
    String? normalizedUrlString;
    if (isUrl) {
      normalizedUrlString = _localParser.normalizeUrl(trimmed).toString();
    }

    // 1. Попытка разбора через Gemini AI (Cloud Function parseRecipe)
    RecipeImportException? cloudBlockedError;
    final shouldTryCloud = _hasCustomCloudCaller || _isCloudAvailable();
    if (shouldTryCloud) {
      try {
        final payload = <String, dynamic>{
          if (normalizedUrlString != null)
            'url': normalizedUrlString
          else
            'text': trimmed,
          'locale': languageCode.startsWith('ru') ? 'ru' : 'en',
        };
        final rawResult = await _cloudCaller('parseRecipe', payload);
        final parsedAi = _sanitizeCloudResponse(
          rawResult,
          fallbackTitle: fallbackTitle,
          sourceUrl: normalizedUrlString,
        );
        if (parsedAi != null) {
          return parsedAi;
        }
      } on FirebaseFunctionsException catch (e) {
        final details = e.details;
        final reason =
            details is Map ? details['reason'] as String? : null;
        if (reason == 'site-blocked') {
          cloudBlockedError = RecipeImportException(
            RecipeImportErrorKind.siteBlocked,
            e.message ?? 'site-blocked',
          );
        }
        AppLogger.warning(
          'Cloud parseRecipe fallback to local parser',
          tag: 'RecipeImport',
          error: e,
        );
      } on RecipeImportException catch (e) {
        if (e.kind == RecipeImportErrorKind.siteBlocked) {
          cloudBlockedError = e;
        }
        AppLogger.warning(
          'Cloud parseRecipe fallback to local parser',
          tag: 'RecipeImport',
          error: e,
        );
      } catch (e) {
        AppLogger.warning(
          'Cloud parseRecipe fallback to local parser',
          tag: 'RecipeImport',
          error: e,
        );
      }
    }

    // 2. Гарантированный локальный фолбэк (HTML/JSON-LD или текстовый NLU)
    final ParsedRecipe localResult;
    try {
      localResult = isUrl
          ? await _localParser.parseUrl(
              normalizedUrlString!,
              client: _httpClient,
              fallbackTitle: fallbackTitle,
            )
          : await _localParser.parseTextAsync(
              trimmed,
              fallbackTitle: fallbackTitle,
            );
    } on RecipeImportException catch (e) {
      if (cloudBlockedError != null &&
          e.kind == RecipeImportErrorKind.networkError &&
          !(e.details?.startsWith('HTTP ') ?? false)) {
        throw cloudBlockedError;
      }
      rethrow;
    }

    if (localResult.ingredients.isEmpty) {
      throw const RecipeImportException(
        RecipeImportErrorKind.noIngredientsFound,
      );
    }

    return localResult;
  }

  ParsedRecipe? _sanitizeCloudResponse(
    Map<String, dynamic> raw, {
    required String fallbackTitle,
    String? sourceUrl,
  }) {
    final rawIngredients = raw['ingredients'];
    if (rawIngredients is! List || rawIngredients.isEmpty) return null;

    final ingredients = <RecipeIngredient>[];
    for (var i = 0; i < rawIngredients.length; i++) {
      final entry = rawIngredients[i];
      if (entry is! Map) continue;
      final ing = RecipeIngredient.fromMap(
        Map<String, dynamic>.from(entry),
        id: 'ai_${ingredients.length}',
      );
      if (ing.name.isNotEmpty) {
        ingredients.add(ing);
      }
    }
    if (ingredients.isEmpty) return null;

    final title = _localParser.suggestTitle(
      raw['title'] as String?,
      fallbackTitle: fallbackTitle,
    );

    final rawIcon = (raw['icon'] as String?)?.trim() ?? '';
    final isKnownIcon =
        ListIconResolver.availableIcons.any((e) => e.id == rawIcon);
    final suggestedIcon = isKnownIcon
        ? rawIcon
        : _localParser.suggestIcon(title, ingredients);

    return ParsedRecipe(
      title: title,
      suggestedIcon: suggestedIcon,
      ingredients: ingredients,
      source: RecipeParseSource.ai,
      sourceUrl: sourceUrl,
    );
  }
}
