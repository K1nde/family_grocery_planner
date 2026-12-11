import 'dart:collection';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class _ProductImageCacheManager extends CacheManager with ImageCacheManager {
  _ProductImageCacheManager()
      : super(
          Config(
            ProductImageCache.cacheKey,
            stalePeriod: ProductImageCache.stalePeriod,
            maxNrOfCacheObjects: ProductImageCache.maxCacheObjects,
          ),
        );
}

/// Centralized persistent disk and bounded memory cache configuration for
/// product and store images.
abstract final class ProductImageCache {
  static const String cacheKey = 'sambag_product_images';
  static const int defaultDiskCacheSize = 256;
  static const int listTileMemCacheSize = 112;
  static const int scannerMemCacheSize = 144;
  static const int formPreviewMemCacheSize = 160;
  static const Duration stalePeriod = Duration(days: 30);
  static const int maxCacheObjects = 300;

  static final CacheManager _defaultManager = _ProductImageCacheManager();

  @visibleForTesting
  static BaseCacheManager? cacheManagerOverride;

  static BaseCacheManager get manager =>
      cacheManagerOverride ?? _defaultManager;

  static final LinkedHashSet<String> _precachedUrls = LinkedHashSet<String>();

  @visibleForTesting
  static int get precachedUrlCount => _precachedUrls.length;

  @visibleForTesting
  static void resetForTesting() {
    cacheManagerOverride = null;
    _precachedUrls.clear();
  }

  /// Normalizes a network URL by upgrading `http://` to `https://`.
  /// Returns `null` for empty strings or non-network local paths.
  static String? sanitizeNetworkUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    final upgraded = trimmed.startsWith('http://')
        ? 'https://${trimmed.substring(7)}'
        : trimmed;
    if (!upgraded.startsWith('https://')) {
      return null;
    }
    final uri = Uri.tryParse(upgraded);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return null;
    }
    return upgraded;
  }

  static bool isNetworkUrl(String? rawUrl) =>
      sanitizeNetworkUrl(rawUrl) != null;

  /// Builds a cached and memory-bounded [ImageProvider] for a sanitized HTTPS URL.
  static ImageProvider<Object> buildNetworkProvider(
    String secureUrl, {
    int? memCacheWidth,
    int? memCacheHeight,
    int diskCacheWidth = defaultDiskCacheSize,
    int diskCacheHeight = defaultDiskCacheSize,
    BaseCacheManager? cacheManager,
  }) {
    final baseProvider = CachedNetworkImageProvider(
      secureUrl,
      cacheManager: cacheManager ?? manager,
      maxWidth: diskCacheWidth,
      maxHeight: diskCacheHeight,
    );
    return ResizeImage.resizeIfNeeded(
      memCacheWidth,
      memCacheHeight,
      baseProvider,
    );
  }

  /// Pre-populates the disk and memory image cache for up to [maxCount] unseen
  /// network thumbnail URLs in the active shopping list.
  static Future<void> precacheListThumbnails(
    BuildContext context,
    Iterable<String?> urls, {
    int memCacheSize = listTileMemCacheSize,
    int maxCount = 24,
    BaseCacheManager? cacheManager,
  }) async {
    if (!context.mounted || maxCount <= 0) {
      return;
    }

    final pending = <String>[];
    for (final rawUrl in urls) {
      if (pending.length >= maxCount) {
        break;
      }
      final url = sanitizeNetworkUrl(rawUrl);
      if (url == null || _precachedUrls.contains(url)) {
        continue;
      }
      _rememberPrecachedUrl(url);
      pending.add(url);
    }

    for (final url in pending) {
      if (!context.mounted) {
        return;
      }
      try {
        await precacheImage(
          buildNetworkProvider(
            url,
            memCacheWidth: memCacheSize,
            memCacheHeight: memCacheSize,
            cacheManager: cacheManager,
          ),
          context,
          onError: (_, _) {},
        );
      } catch (_) {
        // Ignore transient offline/corrupt image errors during background precache.
      }
    }
  }

  static void _rememberPrecachedUrl(String url) {
    while (_precachedUrls.length >= maxCacheObjects) {
      _precachedUrls.remove(_precachedUrls.first);
    }
    _precachedUrls.add(url);
  }
}
