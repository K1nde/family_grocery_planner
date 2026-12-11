import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

bool _interFontLoaded = false;

/// Загружает встроенное семейство шрифтов `Inter` для корректной отрисовки
/// латиницы и кириллицы в golden-тестах вместо тестового квадратного шрифта Ahem.
Future<void> loadInterFont() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (_interFontLoaded) return;

  const fontFiles = <String>[
    'assets/fonts/Inter-Regular.ttf',
    'assets/fonts/Inter-Medium.ttf',
    'assets/fonts/Inter-SemiBold.ttf',
    'assets/fonts/Inter-Bold.ttf',
  ];

  final loader = FontLoader('Inter');
  for (final path in fontFiles) {
    loader.addFont(rootBundle.load(path));
  }
  await loader.load();
  _interFontLoaded = true;
}
