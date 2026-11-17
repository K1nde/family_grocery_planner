import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/stores_settings_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/tags_settings_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_family_card.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_profile_card.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_section_cards.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockCustomStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => ['Walmart', 'Costco'];

  @override
  Future<void> deleteStore(String name) async {
    state = state.where((s) => !s.contains(name)).toList();
  }
}

class MockCustomTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const [
        ItemTag(id: '1', name: 'Молочка', colorValue: 0xFF2196F3),
      ];

  @override
  Future<void> deleteTag(String tagId) async {
    state = state.where((t) => t.id != tagId).toList();
  }
}

class _TestSettingsController extends SettingsController {
  String? updatedFamilyId;
  String? updatedFamilyName;

  @override
  Future<void> updateFamilyName({
    required WidgetRef ref,
    required String familyId,
    required String newName,
  }) async {
    updatedFamilyId = familyId;
    updatedFamilyName = newName;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SettingsProfileCard Tests', () {
    testWidgets('renders display name, email, role tag, and pro badge', (tester) async {
      final controller = SettingsController();

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: Scaffold(
            body: SettingsProfileCard(
              controller: controller,
              displayName: 'Александр',
              email: 'alex@example.com',
              isCreator: true,
              userId: 'user_1',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('МОЙ АККАУНТ'), findsOneWidget);
      expect(find.text('Александр'), findsOneWidget);
      expect(find.text('alex@example.com'), findsOneWidget);
      expect(find.text('Создатель семьи'), findsOneWidget);
      expect(find.text('PRO'), findsOneWidget);
    });
  });

  group('SettingsFamilyCard Tests', () {
    testWidgets('renders family card and supports inline rename in header row', (tester) async {
      final controller = _TestSettingsController();
      final family = Family(
        id: 'fam_1',
        name: 'Семья Смирновых',
        ownerId: 'user_owner',
        memberIds: ['user_owner', 'user_2'],
        inviteCode: 'SMIRN1',
        createdAt: DateTime.now(),
      );

      final members = [
        {
          'uid': 'user_owner',
          'displayName': 'Иван',
          'email': 'ivan@example.com',
          'avatarIndex': 0,
        },
        {
          'uid': 'user_2',
          'displayName': 'Ольга',
          'email': 'olga@example.com',
          'avatarIndex': 1,
        },
      ];

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: SettingsFamilyCard(
                family: family,
                membersList: members,
                currentUserId: 'user_owner',
                isCreator: true,
                controller: controller,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('СЕМЕЙНОЕ ПРОСТРАНСТВО'), findsOneWidget);
      expect(find.text('Семья Смирновых'), findsOneWidget);
      expect(find.text('Код: SMIRN1'), findsNothing);
      expect(find.text('Иван (Вы)'), findsOneWidget);
      expect(find.text('Ольга'), findsOneWidget);
      expect(find.text('Пригласить по ссылке или QR'), findsOneWidget);
      expect(find.text('Покинуть семью'), findsOneWidget);

      final initialCardSize = tester.getSize(find.byType(SettingsFamilyCard));

      // Нажатие на иконку редактирования включает инлайн-редактирование без диалога
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(SettingsFamilyCard)), equals(initialCardSize));
      expect(find.text('Переименовать семью'), findsNothing);
      final inlineFieldFinder = find.descendant(
        of: find.byType(SettingsFamilyCard),
        matching: find.byType(TextField),
      );
      final checkButtonFinder = find.descendant(
        of: find.byType(SettingsFamilyCard),
        matching: find.byIcon(Icons.check_rounded),
      );
      expect(inlineFieldFinder, findsOneWidget);
      expect(checkButtonFinder, findsOneWidget);

      // Проверяем ограничение в 30 символов
      const longName = 'Очень длинное название нашей большой семьи 12345';
      await tester.enterText(inlineFieldFinder, longName);
      await tester.pump();

      final textField = tester.widget<TextField>(inlineFieldFinder);
      final enteredText = textField.controller?.text ?? '';
      expect(enteredText.length, 30);

      // Подтверждение по кнопке с галочкой (реалистичный down -> frame -> up)
      // сохраняет название и не открывает редактирование заново
      final gesture = await tester.startGesture(
        tester.getCenter(checkButtonFinder),
      );
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(SettingsFamilyCard)), equals(initialCardSize));
      expect(inlineFieldFinder, findsNothing);
      expect(controller.updatedFamilyId, 'fam_1');
      expect(controller.updatedFamilyName, enteredText.trim());

      // Повторное нажатие на сам текст названия также открывает инлайн-редактирование
      await tester.tap(find.text('Семья Смирновых'));
      await tester.pumpAndSettle();
      expect(inlineFieldFinder, findsOneWidget);
    });
  });

  group('SettingsCatalogsCard Tests', () {
    testWidgets('renders catalogs section header and tiles for stores and tags', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customStoresProvider.overrideWith(MockCustomStoresNotifier.new),
            customTagsProvider.overrideWith(MockCustomTagsNotifier.new),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ru'),
            home: Scaffold(
              body: SettingsCatalogsCard(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('СПРАВОЧНИКИ И ДАННЫЕ'), findsOneWidget);
      expect(find.text('Магазины'), findsOneWidget);
      expect(find.text('2 магазина'), findsOneWidget);
      expect(find.text('Управление тегами'), findsOneWidget);
      expect(find.text('1 тег'), findsOneWidget);
    });

    testWidgets('tapping stores opens StoresSettingsScreen and expands add store form', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customStoresProvider.overrideWith(MockCustomStoresNotifier.new),
            customTagsProvider.overrideWith(MockCustomTagsNotifier.new),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ru'),
            home: Scaffold(
              body: SettingsCatalogsCard(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap stores tile
      await tester.tap(find.text('Магазины'));
      await tester.pumpAndSettle();

      // StoresSettingsScreen is open
      expect(find.byType(StoresSettingsScreen), findsOneWidget);
      expect(find.text('Стандартные сети'), findsOneWidget);
      expect(find.text('Мои магазины'), findsOneWidget);

      // Tap add store button at bottom of card
      await tester.tap(find.text('Добавить магазин'));
      await tester.pumpAndSettle();

      // Store form expands on the screen
      expect(find.text('Название магазина'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);

      // Dismiss store form
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();
    });

    testWidgets('tapping tags opens TagsSettingsScreen and expands add tag form', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customStoresProvider.overrideWith(MockCustomStoresNotifier.new),
            customTagsProvider.overrideWith(MockCustomTagsNotifier.new),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ru'),
            home: Scaffold(
              body: SettingsCatalogsCard(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap tags tile
      await tester.tap(find.text('Управление тегами'));
      await tester.pumpAndSettle();

      // TagsSettingsScreen is open
      expect(find.byType(TagsSettingsScreen), findsOneWidget);
      expect(find.text('Молочка'), findsOneWidget);

      // Tap add tag button at bottom of card
      await tester.tap(find.text('Добавить тег'));
      await tester.pumpAndSettle();

      // Tag form expands on the screen
      expect(find.text('Название тега'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);

      // Dismiss tag form
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();
    });

    testWidgets('tapping custom store opens edit form, and swiping triggers delete dialog', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customStoresProvider.overrideWith(MockCustomStoresNotifier.new),
            customTagsProvider.overrideWith(MockCustomTagsNotifier.new),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ru'),
            home: Scaffold(
              body: SettingsCatalogsCard(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Open StoresSettingsScreen
      await tester.tap(find.text('Магазины'));
      await tester.pumpAndSettle();

      // Tap on custom store 'Costco' to open edit form
      await tester.tap(find.text('Costco'));
      await tester.pumpAndSettle();

      expect(find.text('Редактировать магазин'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      // Swipe 'Costco' to the left to trigger delete dialog
      await tester.drag(find.text('Costco'), const Offset(-100, 0));
      await tester.pumpAndSettle();

      // Confirmation dialog appears
      expect(find.text('Удалить магазин'), findsOneWidget);
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
    });

    testWidgets('tapping custom tag opens edit form, and swiping triggers delete dialog', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customStoresProvider.overrideWith(MockCustomStoresNotifier.new),
            customTagsProvider.overrideWith(MockCustomTagsNotifier.new),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ru'),
            home: Scaffold(
              body: SettingsCatalogsCard(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Open TagsSettingsScreen
      await tester.tap(find.text('Управление тегами'));
      await tester.pumpAndSettle();

      // Tap on custom tag 'Молочка' to open edit form
      await tester.tap(find.text('Молочка'));
      await tester.pumpAndSettle();

      expect(find.text('Редактировать тег'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      // Swipe 'Молочка' to the left to trigger delete dialog
      await tester.drag(find.text('Молочка'), const Offset(-100, 0));
      await tester.pumpAndSettle();

      // Confirmation dialog appears
      expect(find.text('Удалить тег'), findsOneWidget);
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
    });
  });

  group('SettingsPreferencesCard Tests', () {
    testWidgets('renders preferences section header and app options', (tester) async {
      final controller = SettingsController();

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: SettingsPreferencesCard(
                controller: controller,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('НАСТРОЙКИ ПРИЛОЖЕНИЯ'), findsOneWidget);
      expect(find.text('Язык приложения'), findsOneWidget);
      expect(find.text('Уведомления'), findsOneWidget);
      expect(find.text('Управление подпиской'), findsOneWidget);
    });
  });

  group('SettingsSupportCard Tests', () {
    testWidgets('renders support section header, policy, sign out, and app version', (tester) async {
      final controller = SettingsController();

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: SettingsSupportCard(
                controller: controller,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('ПОМОЩЬ И АККАУНТ'), findsOneWidget);
      expect(find.text('Справка и FAQ'), findsOneWidget);
      expect(find.text('Политика конфиденциальности'), findsOneWidget);
      expect(find.text('Выйти из аккаунта'), findsOneWidget);
      expect(find.text('Версия 1.0.0'), findsOneWidget);
    });
  });
}
