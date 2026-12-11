import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/ui/theme/app_fonts.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Bundled Inter Fonts', () {
    test('loads all 4 Inter TTF assets from bundle without network', () async {
      const expectedFiles = <String>[
        'assets/fonts/Inter-Regular.ttf',
        'assets/fonts/Inter-Medium.ttf',
        'assets/fonts/Inter-SemiBold.ttf',
        'assets/fonts/Inter-Bold.ttf',
      ];

      for (final assetPath in expectedFiles) {
        final data = await rootBundle.load(assetPath);
        final bytes = data.buffer.asUint8List();
        expect(
          bytes.lengthInBytes,
          greaterThan(100000),
          reason: '$assetPath must contain complete font binary',
        );
        expect(
          bytes.sublist(0, 4),
          const <int>[0x00, 0x01, 0x00, 0x00],
          reason: '$assetPath must have valid TrueType header bytes',
        );
      }
    });

    test('AppFonts and AppTheme use bundled Inter synchronously', () {
      expect(AppFonts.headerFamily, 'Inter');
      expect(AppFonts.bodyFamily, 'Inter');
      expect(AppFonts.header().fontFamily, 'Inter');
      expect(AppFonts.body().fontFamily, 'Inter');
      expect(AppFonts.number().fontFamily, 'Inter');
      expect(AppTheme.light.textTheme.bodyMedium?.fontFamily, 'Inter');
      expect(AppTheme.dark.textTheme.bodyMedium?.fontFamily, 'Inter');
    });
  });
}
