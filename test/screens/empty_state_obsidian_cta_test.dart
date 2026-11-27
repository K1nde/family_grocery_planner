import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/components/buttons/springy_button.dart';
import 'package:family_grocery_planner/ui/components/states/empty_state.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/shopping_lists_overview_screen.dart';
import 'package:family_grocery_planner/ui/theme/app_colors.dart';
import 'package:family_grocery_planner/ui/theme/app_radius.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Obsidian CTA & EmptyState Tests', () {
    testWidgets('AppButtonVariant.obsidian uses #111111, 8px radius, 46px height, no splash',
        (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: AppButton(
                label: 'Создать список',
                icon: Icons.add_rounded,
                variant: AppButtonVariant.obsidian,
                onPressed: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      final filledButton = tester.widget<FilledButton>(find.byType(FilledButton));
      final style = filledButton.style!;

      expect(style.backgroundColor?.resolve(<WidgetState>{}), AppColors.textPrimary);
      expect(style.foregroundColor?.resolve(<WidgetState>{}), AppColors.surface);
      expect(
        style.shape?.resolve(<WidgetState>{}),
        const RoundedRectangleBorder(borderRadius: AppRadius.smallBorder),
      );
      expect(style.elevation?.resolve(<WidgetState>{}), 0);
      expect(style.splashFactory, NoSplash.splashFactory);
      expect(style.minimumSize?.resolve(<WidgetState>{}), const Size(64, 46));
      expect(tester.getSize(find.byType(FilledButton)).height, greaterThanOrEqualTo(46));

      expect(find.byIcon(Icons.add_rounded), findsOneWidget);
      expect(find.text('Создать список'), findsOneWidget);

      await tester.tap(find.byType(SpringyButton));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets('EmptyState defaults action button to obsidian variant with actionIcon',
        (tester) async {
      var actionCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmptyState(
              icon: Icons.list_alt_outlined,
              title: 'Списков пока нет',
              message: 'Создайте свой первый список',
              actionLabel: 'Создать список',
              actionIcon: Icons.add_rounded,
              onAction: () => actionCalled = true,
            ),
          ),
        ),
      );

      final appButton = tester.widget<AppButton>(find.byType(AppButton));
      expect(appButton.variant, AppButtonVariant.obsidian);
      expect(appButton.icon, Icons.add_rounded);

      final filledButton = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(
        filledButton.style!.backgroundColor?.resolve(<WidgetState>{}),
        AppColors.textPrimary,
      );

      await tester.tap(find.byType(SpringyButton));
      await tester.pumpAndSettle();
      expect(actionCalled, isTrue);
    });

    testWidgets('ShoppingListsOverviewScreen renders obsidian CTA with + icon when no lists',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentFamilyIdProvider.overrideWithValue('fam_1'),
            shoppingListsStreamProvider('fam_1')
                .overrideWith((ref) => Stream.value(const <ShoppingList>[])),
            familyAllItemsStreamProvider('fam_1')
                .overrideWith((ref) => Stream.value(const <ShoppingItem>[])),
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            familyMembersStreamProvider
                .overrideWith((ref) => Stream.value(const <Map<String, dynamic>>[])),
            firestoreSyncMetaStreamProvider
                .overrideWith((ref) => Stream.value(const FirestoreSyncMeta())),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ru'),
            home: ShoppingListsOverviewScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('Списков пока нет'), findsOneWidget);
      expect(find.text('Создать список'), findsOneWidget);
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);

      final appButton = tester.widget<AppButton>(find.byType(AppButton));
      expect(appButton.variant, AppButtonVariant.obsidian);

      final filledButton = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(
        filledButton.style!.backgroundColor?.resolve(<WidgetState>{}),
        AppColors.textPrimary,
      );
      expect(
        filledButton.style!.shape?.resolve(<WidgetState>{}),
        const RoundedRectangleBorder(borderRadius: AppRadius.smallBorder),
      );
    });
  });
}
