import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:family_grocery_planner/features/recipes/services/local_recipe_parser.dart';
import 'package:family_grocery_planner/features/recipes/services/recipe_import_service.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/components/chips/app_segmented_control.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/notion_edit_list_dialog.dart';

Widget _buildDialogApp({
  required Widget home,
  TextScaler textScaler = TextScaler.noScaling,
  Locale locale = const Locale('ru'),
}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: locale,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: textScaler),
      child: child!,
    ),
    home: home,
  );
}

void main() {
  testWidgets(
      'NotionEditListDialog shows recipe tab only when creating, parses recipe, edits items, and returns CreateListResult',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // Режим редактирования не показывает вкладки
    await tester.pumpWidget(
      _buildDialogApp(
        home: const NotionEditListDialog(
          initialName: 'Продукты',
          initialIcon: 'cart',
          isCreate: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppSegmentedControl<dynamic>), findsNothing);
    expect(find.text('Из рецепта'), findsNothing);

    // Режим создания с рецептом
    CreateListResult? poppedResult;
    final offlineService = RecipeImportService(
      isCloudAvailable: () => false,
      localParser: LocalRecipeParser(useIsolate: false),
    );

    await tester.pumpWidget(
      _buildDialogApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                poppedResult = await NotionEditListDialog.show(
                  context,
                  initialName: '',
                  initialIcon: 'cart',
                  isCreate: true,
                  recipeImportService: offlineService,
                );
              },
              child: const Text('New List'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('New List'));
    await tester.pumpAndSettle();

    expect(find.text('Обычный'), findsOneWidget);
    expect(find.text('Из рецепта'), findsOneWidget);

    // Переключаемся на вкладку «Из рецепта»
    await tester.tap(find.text('Из рецепта'));
    await tester.pumpAndSettle();

    // Пустой ввод показывает понятную ошибку
    await tester.tap(find.text('Найти продукты').first);
    await tester.pumpAndSettle();
    expect(find.text('Вставьте ссылку или текст рецепта'), findsOneWidget);

    // Текст без распознанных ингредиентов (одни заголовки секций) показывает ошибку
    final inputFinder = find.byType(TextField).first;
    await tester.enterText(inputFinder, 'Для соуса:\nДля теста:');
    await tester.pump();
    await tester.tap(find.text('Найти продукты').first);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Не удалось найти продукты. Попробуйте вставить список ингредиентов построчно.',
      ),
      findsOneWidget,
    );

    // Вставляем текст рецепта
    await tester.enterText(
      inputFinder,
      'Сырники\nТворог — 400 г\nЯйца — 2 шт.\nМука — 3 ст. л.',
    );
    await tester.pump();

    await tester.tap(find.text('Найти продукты').first);
    await tester.pumpAndSettle();

    // Отображаются название, бейдж локального разбора и чеклист продуктов
    expect(find.text('Разобрано локально'), findsOneWidget);
    expect(find.text('Творог'), findsOneWidget);
    expect(find.text('Яйца'), findsOneWidget);
    expect(find.text('Мука'), findsOneWidget);
    expect(find.text('ПРОДУКТЫ (3 из 3)'), findsOneWidget);

    // Снимаем «Мука» (например, уже есть дома)
    await tester.tap(find.text('Мука'));
    await tester.pumpAndSettle();
    expect(find.text('ПРОДУКТЫ (2 из 3)'), findsOneWidget);

    // Увеличиваем количество «Яйца» (2 -> 3)
    final addIcons = find.byIcon(Icons.add_rounded);
    await tester.tap(addIcons.at(1)); // stepper + на второй строке (Яйца)
    await tester.pumpAndSettle();

    // Добавляем ручной продукт «Сметана»
    final customFieldFinder = find.byType(TextField).last;
    await tester.ensureVisible(customFieldFinder);
    await tester.enterText(customFieldFinder, 'Сметана 200 г');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add_rounded).at(3)); // кнопка "+" в строке быстрого добавления
    await tester.pumpAndSettle();

    expect(find.text('Сметана'), findsOneWidget);
    expect(find.text('ПРОДУКТЫ (3 из 4)'), findsOneWidget);

    // Нажимаем нижнюю кнопку создания списка с выбранными 3 товарами
    final createBtn = find.text('Создать список (3)');
    expect(createBtn, findsOneWidget);
    await tester.tap(createBtn);
    await tester.pumpAndSettle();

    expect(poppedResult, isNotNull);
    expect(poppedResult!.name, 'Сырники');
    expect(poppedResult!.icon, 'bread');
    expect(poppedResult!.initialItems, hasLength(3));
    expect(poppedResult!.initialItems.map((e) => e.name).toList(), [
      'Творог',
      'Яйца',
      'Сметана',
    ]);
    expect(poppedResult!.initialItems[1].quantity, 3);
    expect(poppedResult!.initialItems[2].note, '200 г');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Recipe mode handles textScaleFactor 1.3 on 360px width without overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final aiService = RecipeImportService(
      isCloudAvailable: () => true,
      cloudCaller: (_, _) async => {
        'title': 'Паста с креветками',
        'icon': 'meat',
        'ingredients': [
          {'name': 'Креветки королевские', 'quantity': 1, 'note': '300 г'},
          {'name': 'Спагетти', 'quantity': 1, 'note': '250 г'},
          {'name': 'Чеснок', 'quantity': 3, 'note': '3 зубчика'},
        ],
      },
    );

    await tester.pumpWidget(
      _buildDialogApp(
        textScaler: const TextScaler.linear(1.3),
        home: NotionEditListDialog(
          initialName: '',
          initialIcon: 'cart',
          isCreate: true,
          recipeImportService: aiService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Из рецепта'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'https://example.com/shrimp-pasta',
    );
    await tester.pump();

    await tester.tap(find.text('Найти продукты').first);
    await tester.pumpAndSettle();

    expect(find.text('Разобрано с AI'), findsOneWidget);
    expect(find.text('Креветки королевские'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Shows dedicated hint when site responds 402, 403, or 429 vs 404',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final statusCode in [402, 403, 429]) {
      final blockedService = RecipeImportService(
        isCloudAvailable: () => false,
        httpClient: MockClient((_) async => http.Response('Blocked', statusCode)),
      );

      await tester.pumpWidget(
        _buildDialogApp(
          home: NotionEditListDialog(
            key: ValueKey('blocked_$statusCode'),
            initialName: '',
            initialIcon: 'cart',
            isCreate: true,
            recipeImportService: blockedService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Из рецепта'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'https://www.allrecipes.com/recipe/24002',
      );
      await tester.pump();

      await tester.tap(find.text('Найти продукты').first);
      await tester.pumpAndSettle();

      expect(
        find.text('Сайт запрещает автозагрузку — вставьте текст рецепта'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }

    // English locale check for 403
    final enBlockedService = RecipeImportService(
      isCloudAvailable: () => false,
      httpClient: MockClient((_) async => http.Response('Forbidden', 403)),
    );
    await tester.pumpWidget(
      _buildDialogApp(
        locale: const Locale('en'),
        home: NotionEditListDialog(
          key: const ValueKey('blocked_403_en'),
          initialName: '',
          initialIcon: 'cart',
          isCreate: true,
          recipeImportService: enBlockedService,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('From recipe'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).first,
      'https://www.allrecipes.com/recipe/24002',
    );
    await tester.pump();
    await tester.tap(find.text('Extract ingredients').first);
    await tester.pumpAndSettle();
    expect(
      find.text('This site blocks automatic loading — paste the recipe text'),
      findsOneWidget,
    );

    // 404 still keeps generic network error text
    final notFoundService = RecipeImportService(
      isCloudAvailable: () => false,
      httpClient: MockClient((_) async => http.Response('Not Found', 404)),
    );
    await tester.pumpWidget(
      _buildDialogApp(
        home: NotionEditListDialog(
          key: const ValueKey('not_found_404'),
          initialName: '',
          initialIcon: 'cart',
          isCreate: true,
          recipeImportService: notFoundService,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Из рецепта'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).first,
      'https://example.com/missing-recipe',
    );
    await tester.pump();
    await tester.tap(find.text('Найти продукты').first);
    await tester.pumpAndSettle();
    expect(
      find.text('Не удалось открыть ссылку. Скопируйте текст рецепта и вставьте его сюда.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
