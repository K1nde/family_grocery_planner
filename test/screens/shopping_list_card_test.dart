import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_list_card.dart';

void main() {
  testWidgets('ShoppingListCard displays list name, items count, and handles tap',
      (tester) async {
    bool tapped = false;
    final testList = ShoppingList(
      id: 'list_123',
      familyId: 'family_123',
      name: 'Weekend BBQ',
      createdBy: 'user_1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: ShoppingListCard(
            list: testList,
            totalItems: 5,
            authorAvatarIndices: const [0, 1],
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Weekend BBQ'), findsOneWidget);
    expect(find.text('5 items'), findsOneWidget);

    await tester.tap(find.text('Weekend BBQ'));
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
  });

  testWidgets('ShoppingListCard displays progress and total cost chip',
      (tester) async {
    final testList = ShoppingList(
      id: 'list_123',
      familyId: 'family_123',
      name: 'Supermarket Trip',
      createdBy: 'user_1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: ShoppingListCard(
            list: testList,
            totalItems: 5,
            purchasedItems: 2,
            totalCost: 42.50,
            authorAvatarIndices: const [1],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Supermarket Trip'), findsOneWidget);
    expect(find.text('2/5 bought'), findsOneWidget);
    expect(find.text('\$42.50'), findsOneWidget);
  });

  testWidgets('ShoppingListCard handles long press and edit button',
      (tester) async {
    int editCalls = 0;

    final testList = ShoppingList(
      id: 'list_123',
      familyId: 'family_123',
      name: 'Party Supplies',
      createdBy: 'user_1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: ShoppingListCard(
            list: testList,
            totalItems: 3,
            authorAvatarIndices: const [],
            onEdit: () => editCalls++,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Single Notion edit button is present
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);

    // Tap edit button triggers onEdit
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(editCalls, equals(1));

    // Long press also triggers onEdit
    await tester.longPress(find.text('Party Supplies'));
    await tester.pumpAndSettle();
    expect(editCalls, equals(2));
  });

  testWidgets('ShoppingListCard renders progress bar when in progress',
      (tester) async {
    final testList = ShoppingList(
      id: 'list_123',
      familyId: 'family_123',
      name: 'Pantry Restock',
      createdBy: 'user_1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: ShoppingListCard(
            list: testList,
            totalItems: 4,
            purchasedItems: 2,
            authorAvatarIndices: const [],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Pantry Restock'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });
}
