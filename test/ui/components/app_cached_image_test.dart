import 'dart:convert';
import 'dart:io' as io;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/core/media/product_image_cache.dart';
import 'package:family_grocery_planner/features/items/services/barcode_catalog_service.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';
import 'package:family_grocery_planner/ui/components/media/app_cached_image.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_image_sheet.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_scanner_section.dart';

final Uint8List _kTransparent1x1Png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

abstract class _FakeBaseCacheManager extends Fake
    implements BaseCacheManager {}

class _FakeImageCacheManager extends _FakeBaseCacheManager
    with ImageCacheManager {
  _FakeImageCacheManager({
    required this.cachedFile,
    this.shouldFail = false,
  });

  final dynamic cachedFile;
  final bool shouldFail;
  final Map<String, FileInfo> _entries = <String, FileInfo>{};
  final Map<String, int> fetchCounts = <String, int>{};

  @override
  Future<FileInfo?> getFileFromCache(
    String key, {
    bool ignoreMemCache = false,
  }) async {
    return _entries[key];
  }

  @override
  Future<FileInfo?> getFileFromMemory(String key) async => _entries[key];

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) async* {
    final effectiveKey = key ?? url;
    final cached = _entries[effectiveKey];
    if (cached != null) {
      yield cached;
      return;
    }

    fetchCounts[url] = (fetchCounts[url] ?? 0) + 1;
    if (shouldFail) {
      throw Exception('Simulated offline error for $url');
    }

    final info = FileInfo(
      cachedFile,
      FileSource.Online,
      DateTime.now().add(const Duration(days: 30)),
      url,
    );
    _entries[effectiveKey] = info;
    yield info;
  }

  @override
  Future<void> emptyCache() async {
    _entries.clear();
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  late io.Directory tempDir;
  late _FakeImageCacheManager cacheManager;
  late dynamic cachedFile;

  setUp(() async {
    tempDir = await io.Directory.systemTemp.createTemp('app_cached_image_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (MethodCall call) async {
      return tempDir.path;
    });
    cachedFile = await IOFileSystem('fake_cache_dir').createFile('cached.png');
    await cachedFile.writeAsBytes(_kTransparent1x1Png);
    cacheManager = _FakeImageCacheManager(cachedFile: cachedFile);
    ProductImageCache.resetForTesting();
    ProductImageCache.cacheManagerOverride = cacheManager;
  });

  tearDown(() async {
    ProductImageCache.resetForTesting();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Widget wrapWithApp(Widget child) {
    return ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: Center(child: child)),
      ),
    );
  }

  group('ProductImageCache & AppCachedImage', () {
    test('sanitizeNetworkUrl upgrades http to https and rejects local/empty paths', () {
      expect(
        ProductImageCache.sanitizeNetworkUrl(' http://example.com/milk.jpg '),
        'https://example.com/milk.jpg',
      );
      expect(
        ProductImageCache.sanitizeNetworkUrl('https://cdn.example.com/a.png'),
        'https://cdn.example.com/a.png',
      );
      expect(ProductImageCache.sanitizeNetworkUrl(''), isNull);
      expect(ProductImageCache.sanitizeNetworkUrl(null), isNull);
      expect(
        ProductImageCache.sanitizeNetworkUrl('/var/mobile/photo.jpg'),
        isNull,
      );
      expect(ProductImageCache.sanitizeNetworkUrl('https://'), isNull);
    });

    testWidgets(
      'AppCachedImage uses CachedNetworkImage with bounded cache sizes and serves cached file across remounts',
      (WidgetTester tester) async {
        const url = 'http://cdn.example.com/milk.png';
        const upgradedUrl = 'https://cdn.example.com/milk.png';

        await tester.runAsync(() async {
          await tester.pumpWidget(
            wrapWithApp(
              AppCachedImage(
                imageUrl: url,
                width: 34,
                height: 34,
                memCacheWidth: ProductImageCache.listTileMemCacheSize,
                memCacheHeight: ProductImageCache.listTileMemCacheSize,
                cacheManager: cacheManager,
                placeholderBuilder: (_) => const Text('loading'),
                errorBuilder: (_) => const Text('error-fallback'),
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
        });

        final cachedWidget = tester.widget<CachedNetworkImage>(
          find.byType(CachedNetworkImage),
        );
        expect(cachedWidget.imageUrl, upgradedUrl);
        expect(cachedWidget.memCacheWidth, ProductImageCache.listTileMemCacheSize);
        expect(cachedWidget.memCacheHeight, ProductImageCache.listTileMemCacheSize);
        expect(cachedWidget.maxWidthDiskCache, ProductImageCache.defaultDiskCacheSize);
        expect(cachedWidget.maxHeightDiskCache, ProductImageCache.defaultDiskCacheSize);
        expect(find.byType(Image), findsOneWidget);
        expect(find.text('error-fallback'), findsNothing);
        expect(cacheManager.fetchCounts[upgradedUrl], 1);

        // Unmount and wipe Flutter RAM imageCache (simulates scrolling away or restart).
        await tester.pumpWidget(wrapWithApp(const SizedBox.shrink()));
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();

        // Remount with same URL: must read from disk cache without re-fetching.
        await tester.runAsync(() async {
          await tester.pumpWidget(
            wrapWithApp(
              AppCachedImage(
                imageUrl: url,
                width: 34,
                height: 34,
                memCacheWidth: ProductImageCache.listTileMemCacheSize,
                memCacheHeight: ProductImageCache.listTileMemCacheSize,
                cacheManager: cacheManager,
                placeholderBuilder: (_) => const Text('loading'),
                errorBuilder: (_) => const Text('error-fallback'),
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
        });

        expect(cacheManager.fetchCounts[upgradedUrl], 1);
        expect(find.text('error-fallback'), findsNothing);
      },
    );

    testWidgets(
      'AppCachedImage renders errorBuilder on network failure, empty url, or missing local file',
      (WidgetTester tester) async {
        final failingCacheManager = _FakeImageCacheManager(
          cachedFile: cachedFile,
          shouldFail: true,
        );

        await tester.runAsync(() async {
          await tester.pumpWidget(
            wrapWithApp(
              AppCachedImage(
                imageUrl: 'https://cdn.example.com/offline.png',
                width: 44,
                height: 44,
                memCacheWidth: 144,
                memCacheHeight: 144,
                cacheManager: failingCacheManager,
                placeholderBuilder: (_) => const Text('loading'),
                errorBuilder: (_) => const Text('network-error'),
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
        });

        expect(find.text('network-error'), findsOneWidget);

        await tester.pumpWidget(
          wrapWithApp(
            AppCachedImage(
              imageUrl: '   ',
              memCacheWidth: 112,
              memCacheHeight: 112,
              errorBuilder: (_) => const Text('empty-error'),
            ),
          ),
        );
        expect(find.text('empty-error'), findsOneWidget);

        final missingLocal = '${tempDir.path}/does_not_exist.jpg';
        await tester.runAsync(() async {
          await tester.pumpWidget(
            wrapWithApp(
              AppCachedImage(
                imageUrl: missingLocal,
                width: 52,
                height: 52,
                memCacheWidth: 160,
                memCacheHeight: 160,
                errorBuilder: (_) => const Text('missing-file-error'),
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
        });
        expect(find.text('missing-file-error'), findsOneWidget);
      },
    );

    testWidgets(
      'ShoppingItemTile, ItemImagePreviewWidget, and ItemFormScannerSection use CachedNetworkImage without Image.network',
      (WidgetTester tester) async {
        final formController = ItemFormController();
        addTearDown(formController.dispose);
        formController.lastScannedProduct = const BarcodeProductInfo(
          barcode: '012345678905',
          name: 'Organic Milk',
          suggestedStore: StoreType.walmart,
          imageUrl: 'http://cdn.example.com/scanned_milk.png',
        );

        await tester.runAsync(() async {
          await tester.pumpWidget(
            wrapWithApp(
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ShoppingItemTile(
                    name: 'Milk',
                    store: StoreType.walmart,
                    quantity: 1,
                    status: ShoppingItemStatus.planned,
                    imageUrl: 'https://cdn.example.com/tile_milk.png',
                  ),
                  const SizedBox(
                    width: 52,
                    height: 52,
                    child: ItemImagePreviewWidget(
                      imageUrl: 'https://cdn.example.com/form_milk.png',
                      itemName: 'Milk',
                    ),
                  ),
                  ItemFormScannerSection(controller: formController),
                ],
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
        });

        expect(find.byType(CachedNetworkImage), findsNWidgets(3));
        final widgets = tester
            .widgetList<CachedNetworkImage>(find.byType(CachedNetworkImage))
            .toList();
        expect(widgets[0].memCacheWidth, ProductImageCache.listTileMemCacheSize);
        expect(widgets[1].memCacheWidth, ProductImageCache.formPreviewMemCacheSize);
        expect(widgets[2].imageUrl, 'https://cdn.example.com/scanned_milk.png');
        expect(widgets[2].memCacheWidth, ProductImageCache.scannerMemCacheSize);
      },
    );

    testWidgets('precacheListThumbnails deduplicates repeated URLs across rebuilds', (
      WidgetTester tester,
    ) async {
      late BuildContext capturedContext;
      await tester.pumpWidget(
        wrapWithApp(
          Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      await tester.runAsync(() async {
        await ProductImageCache.precacheListThumbnails(
          capturedContext,
          <String?>[
            'http://cdn.example.com/a.png',
            'https://cdn.example.com/a.png',
            'https://cdn.example.com/b.png',
            '/local/path.jpg',
            null,
          ],
          cacheManager: cacheManager,
        );
        await ProductImageCache.precacheListThumbnails(
          capturedContext,
          <String?>[
            'https://cdn.example.com/a.png',
            'https://cdn.example.com/b.png',
          ],
          cacheManager: cacheManager,
        );
      });

      expect(ProductImageCache.precachedUrlCount, 2);
      expect(cacheManager.fetchCounts['https://cdn.example.com/a.png'], 1);
      expect(cacheManager.fetchCounts['https://cdn.example.com/b.png'], 1);
    });
  });
}
