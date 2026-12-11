import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/currency/currency_provider.dart';
import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/single_shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/smart_action_dock.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _E2eSyncStatusNotifier extends SyncStatusNotifier {
  @override
  SyncStatus build() => SyncStatus.synced;
}

class _E2eCurrencyNotifier extends CurrencyNotifier {
  @override
  AppCurrency build() => AppCurrency.usd;
}

class _E2eCustomStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const <String>['Walmart'];
}

class _E2eStoreRenamesNotifier extends StoreRenamesNotifier {
  @override
  Map<String, String> build() => const <String, String>{};
}

class _E2eCustomTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const <ItemTag>[];
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
  });

  testWidgets(
      'E2E shopping flow: quick-add -> search -> export checklist -> duplicate list',
      (WidgetTester tester) async {
    String? copiedToClipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map?;
          copiedToClipboard = args?['text'] as String?;
          return null;
        }
        if (call.method == 'Clipboard.getData') {
          return <String, dynamic>{'text': copiedToClipboard};
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    final fakeDb = FakeFirebaseFirestore();
    final now = Timestamp.fromDate(DateTime(2026, 12, 7, 12));

    await fakeDb.collection('families').doc('fam-1').set({
      'id': 'fam-1',
      'name': 'Test Family',
      'ownerId': 'u-1',
      'memberIds': ['u-1'],
      'inviteCode': 'ABC123',
      'createdAt': now,
      'updatedAt': now,
    });

    await fakeDb
        .collection('families')
        .doc('fam-1')
        .collection('lists')
        .doc('list-1')
        .set({
      'id': 'list-1',
      'familyId': 'fam-1',
      'name': 'Weekly Groceries',
      'emoji': 'cart',
      'createdBy': 'u-1',
      'isDone': false,
      'isArchived': false,
      'totalItems': 1,
      'purchasedItems': 0,
      'totalCost': 4.50,
      'authorAvatarIndices': <int>[0],
      'createdAt': now,
      'updatedAt': now,
    });

    await fakeDb
        .collection('families')
        .doc('fam-1')
        .collection('items')
        .doc('item-1')
        .set({
      'id': 'item-1',
      'listId': 'list-1',
      'familyId': 'fam-1',
      'name': 'Whole Milk',
      'quantity': 1,
      'storeKey': 'walmart',
      'estimatedPrice': 4.50,
      'currency': 'USD',
      'isDone': false,
      'addedBy': 'Alex',
      'authorAvatarIndex': 0,
      'createdAt': now,
      'updatedAt': now,
    });

    final list = ShoppingList(
      id: 'list-1',
      familyId: 'fam-1',
      name: 'Weekly Groceries',
      emoji: 'cart',
      createdBy: 'u-1',
      isDone: false,
      createdAt: DateTime(2026, 12, 7, 12),
      updatedAt: DateTime(2026, 12, 7, 12),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(fakeDb),
          syncStatusProvider.overrideWith(_E2eSyncStatusNotifier.new),
          currencyProvider.overrideWith(_E2eCurrencyNotifier.new),
          authStateProvider.overrideWith(
            (ref) => Stream.value(
              const UserProfile(
                uid: 'u-1',
                email: 'u1@example.com',
                displayName: 'Alex',
                familyId: 'fam-1',
                avatarIndex: 0,
              ),
            ),
          ),
          familyMembersStreamProvider.overrideWith(
            (ref) => Stream.value(const <Map<String, dynamic>>[]),
          ),
          customStoresProvider.overrideWith(_E2eCustomStoresNotifier.new),
          storeRenamesProvider.overrideWith(_E2eStoreRenamesNotifier.new),
          customTagsProvider.overrideWith(_E2eCustomTagsNotifier.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: SingleShoppingListScreen(shoppingList: list),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Initial item renders
    expect(find.text('Whole Milk'), findsOneWidget);

    // 2. Quick-add a new item via SmartActionDock
    final dockInput = find.descendant(
      of: find.byType(SmartActionDock),
      matching: find.byType(TextField),
    );
    await tester.tap(dockInput);
    await tester.pumpAndSettle();
    await tester.enterText(dockInput, 'Sourdough Bread');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Sourdough Bread'), findsOneWidget);

    // Dismiss dock focus so FocusSliverIgnorePointer re-enables AppBar actions.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    // 3. Search filter & clear
    await tester.tap(find.byKey(const ValueKey('list_search_toggle_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('list_search_field')),
      'Sourdough',
    );
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpAndSettle();

    expect(find.text('Sourdough Bread'), findsOneWidget);
    expect(find.text('Whole Milk'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('list_search_toggle_button')));
    await tester.pumpAndSettle();
    expect(find.text('Whole Milk'), findsOneWidget);

    // 4. Export checklist via overflow menu
    await tester.tap(find.byKey(const ValueKey('list_more_actions_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export checklist'));
    await tester.pumpAndSettle();

    expect(copiedToClipboard, contains('Weekly Groceries'));
    expect(copiedToClipboard, contains('☐ Whole Milk'));
    expect(copiedToClipboard, contains('☐ Sourdough Bread'));

    // 5. Duplicate list via overflow menu & verify cloned docs in FakeFirebaseFirestore
    await tester.tap(find.byKey(const ValueKey('list_more_actions_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate list'));
    await tester.pumpAndSettle();

    final listsSnap = await fakeDb
        .collection('families')
        .doc('fam-1')
        .collection('lists')
        .get();
    expect(listsSnap.docs, hasLength(2));

    final clonedDoc =
        listsSnap.docs.firstWhere((d) => d.id != 'list-1');
    expect(clonedDoc.data()['name'], 'Weekly Groceries (copy)');

    final clonedItemsSnap = await fakeDb
        .collection('families')
        .doc('fam-1')
        .collection('items')
        .where('listId', isEqualTo: clonedDoc.id)
        .get();
    expect(clonedItemsSnap.docs, hasLength(2));
  });
}
