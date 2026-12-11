import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../../core/media/product_image_cache.dart';

/// Displays either a disk/memory-cached network image (`https://` or upgraded
/// `http://`) or a memory-bounded local `File` image without synchronous disk I/O
/// in `build()`.
class AppCachedImage extends StatelessWidget {
  const AppCachedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    required this.memCacheWidth,
    required this.memCacheHeight,
    this.diskCacheWidth = ProductImageCache.defaultDiskCacheSize,
    this.diskCacheHeight = ProductImageCache.defaultDiskCacheSize,
    this.fit = BoxFit.cover,
    this.filterQuality = FilterQuality.low,
    this.fadeInDuration = Duration.zero,
    this.placeholderBuilder,
    required this.errorBuilder,
    this.cacheManager,
  });

  final String? imageUrl;
  final double? width;
  final double? height;
  final int memCacheWidth;
  final int memCacheHeight;
  final int diskCacheWidth;
  final int diskCacheHeight;
  final BoxFit fit;
  final FilterQuality filterQuality;
  final Duration fadeInDuration;
  final WidgetBuilder? placeholderBuilder;
  final WidgetBuilder errorBuilder;
  final BaseCacheManager? cacheManager;

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return errorBuilder(context);
    }

    final secureUrl = ProductImageCache.sanitizeNetworkUrl(trimmed);
    if (secureUrl != null) {
      return CachedNetworkImage(
        imageUrl: secureUrl,
        cacheManager: cacheManager ?? ProductImageCache.manager,
        width: width,
        height: height,
        fit: fit,
        filterQuality: filterQuality,
        memCacheWidth: memCacheWidth,
        memCacheHeight: memCacheHeight,
        maxWidthDiskCache: diskCacheWidth,
        maxHeightDiskCache: diskCacheHeight,
        fadeInDuration: fadeInDuration,
        fadeOutDuration: Duration.zero,
        useOldImageOnUrlChange: true,
        placeholder: (ctx, _) => (placeholderBuilder ?? errorBuilder)(ctx),
        errorWidget: (ctx, _, _) => errorBuilder(ctx),
      );
    }

    return Image.file(
      File(trimmed),
      width: width,
      height: height,
      cacheWidth: memCacheWidth,
      cacheHeight: memCacheHeight,
      fit: fit,
      filterQuality: filterQuality,
      gaplessPlayback: true,
      errorBuilder: (ctx, _, _) => errorBuilder(ctx),
    );
  }
}
