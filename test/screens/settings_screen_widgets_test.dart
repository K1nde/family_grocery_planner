import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_family_card.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_profile_card.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_section_cards.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockCustomStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => ['Walmart', 'Costco'];
}

class MockCustomTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const [
        ItemTag(id: '1', name: 'Молочка', colorValue: 0xFF2196F3),
      ];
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
    testWidgets('renders family name, invite code chip, and members list', (tester) async {
      final controller = SettingsController();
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
      expect(find.text('Код: SMIRN1'), findsOneWidget);
      expect(find.text('Иван (Вы)'), findsOneWidget);
      expect(find.text('Ольга'), findsOneWidget);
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
