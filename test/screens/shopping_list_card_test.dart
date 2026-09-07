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
}
