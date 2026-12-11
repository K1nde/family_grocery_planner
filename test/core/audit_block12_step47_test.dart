import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/utils/invite_link_parser.dart';
import 'package:family_grocery_planner/features/items/data/items_repository.dart';
import 'package:family_grocery_planner/features/items/data/shopping_lists_repository.dart';
import 'package:family_grocery_planner/features/items/services/receipt_ocr_service.dart';
import 'package:family_grocery_planner/features/items/utils/shopping_list_exporter.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/receipt_ocr_dialog.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Audit №47 — Product features', () {
    test('ShoppingListsRepository.duplicateList clones list and all items cleanly', () async {
      final fakeDb = FakeFirebaseFirestore();
      final itemsRepo = ItemsRepository(firestore: fakeDb);
      final listsRepo = ShoppingListsRepository(
        firestore: fakeDb,
        itemsRepository: itemsRepo,
      );
      addTearDown(() {
        itemsRepo.dispose();
        listsRepo.dispose();
      });

      final now = Timestamp.fromDate(DateTime(2026, 12, 7, 10));
      await fakeDb
          .collection('families')
          .doc('fam-1')
          .collection('lists')
          .doc('src-list')
          .set({
        'id': 'src-list',
        'familyId': 'fam-1',
        'name': 'Weekly',
        'emoji': 'cart',
        'createdBy': 'u1',
        'isArchived': false,
        'createdAt': now,
        'updatedAt': now,
      });

      await fakeDb
          .collection('families')
          .doc('fam-1')
          .collection('items')
          .doc('i1')
          .set({
        'id': 'i1',
        'listId': 'src-list',
        'familyId': 'fam-1',
        'name': 'Milk',
        'quantity': 2,
        'storeKey': 'walmart',
        'estimatedPrice': 3.5,
        'currency': 'USD',
        'note': 'Organic',
        'isDone': true,
        'addedBy': 'Alex',
        'authorAvatarIndex': 1,
        'createdAt': now,
        'updatedAt': now,
      });

      final sourceList = ShoppingList(
        id: 'src-list',
        familyId: 'fam-1',
        name: 'Weekly',
        emoji: 'cart',
        createdBy: 'u1',
        isDone: false,
        createdAt: DateTime(2026, 12, 7, 10),
        updatedAt: DateTime(2026, 12, 7, 10),
      );

      final cloned = await listsRepo.duplicateList(
        sourceList: sourceList,
        newName: 'Weekly (copy)',
        userId: 'u2',
        addedBy: 'Sam',
        authorAvatarIndex: 3,
      );

      expect(cloned.id, isNot('src-list'));
      expect(cloned.name, 'Weekly (copy)');
      expect(cloned.totalItems, 1);
      expect(cloned.purchasedItems, 0);
      expect(cloned.totalCost, 7.0);

      final clonedItems = await itemsRepo.getItemsByListOnce(
        familyId: 'fam-1',
        listId: cloned.id,
      );
      expect(clonedItems, hasLength(1));
      expect(clonedItems.first.name, 'Milk');
      expect(clonedItems.first.quantity, 2);
      expect(clonedItems.first.isDone, isFalse);
      expect(clonedItems.first.note, 'Organic');
      expect(clonedItems.first.estimatedPrice, 3.5);
    });

    test('formatShoppingListAsChecklist formats pending, purchased, and empty lists', () {
      final list = ShoppingList(
        id: 'l1',
        familyId: 'f1',
        name: 'Weekend',
        emoji: 'cart',
        createdBy: 'u1',
        isDone: false,
        createdAt: DateTime(2026, 12, 7),
        updatedAt: DateTime(2026, 12, 7),
      );

      final emptyText = formatShoppingListAsChecklist(
        list: list,
        pendingItems: const [],
        purchasedItems: const [],
        toBuyLabel: 'To buy',
        purchasedLabel: 'Purchased',
        emptyLabel: 'Empty list',
        currency: AppCurrency.usd,
      );
      expect(emptyText, 'Weekend\n\nEmpty list');

      final pending = [
        ShoppingItem(
          id: 'p1',
          listId: 'l1',
          familyId: 'f1',
          name: 'Apples',
          quantity: 3,
          storeKey: 'walmart',
          estimatedPrice: 2.0,
          currency: 'USD',
          note: 'Honeycrisp',
          isDone: false,
          addedBy: 'Alex',
          updatedAt: DateTime(2026, 12, 7),
        ),
      ];
      final purchased = [
        ShoppingItem(
          id: 'p2',
          listId: 'l1',
          familyId: 'f1',
          name: 'Coffee',
          quantity: 1,
          storeKey: 'walmart',
          isDone: true,
          addedBy: 'Alex',
          updatedAt: DateTime(2026, 12, 7),
        ),
      ];

      final formatted = formatShoppingListAsChecklist(
        list: list,
        pendingItems: pending,
        purchasedItems: purchased,
        toBuyLabel: 'To buy',
        purchasedLabel: 'Purchased',
        emptyLabel: 'Empty list',
        currency: AppCurrency.usd,
      );

      expect(formatted, contains('Weekend'));
      expect(formatted, contains('To buy (1):'));
      expect(formatted, contains('☐ Apples ×3 — \$6 (Honeycrisp)'));
      expect(formatted, contains('Purchased (1):'));
      expect(formatted, contains('☑ Coffee'));
    });

    test('InviteLinkParser builds and parses Universal Links alongside sambag:// links', () {
      final universal = InviteLinkParser.buildUniversalLink(' ab12cd ');
      expect(universal, 'https://${InviteLinkParser.webHost}/invite/AB12CD');
      expect(InviteLinkParser.extractInviteCode(Uri.parse(universal)), 'AB12CD');
      expect(
        InviteLinkParser.extractFromRaw('Join us at $universal now!'),
        'AB12CD',
      );
      expect(
        InviteLinkParser.extractInviteCode(
          Uri.parse('https://sambag.app/join?code=xy98zw'),
        ),
        'XY98ZW',
      );
      expect(
        InviteLinkParser.extractInviteCode(Uri.parse('sambag://join?code=q1w2e3')),
        'Q1W2E3',
      );
    });

    test('matchReceiptToShoppingList matches unpurchased items first and calls OCR callable', () async {
      final now = DateTime(2026, 12, 7);
      final listItems = [
        ShoppingItem(
          id: 'done-milk',
          listId: 'l1',
          familyId: 'f1',
          name: 'Milk',
          quantity: 1,
          storeKey: 'walmart',
          isDone: true,
          addedBy: 'A',
          updatedAt: now,
        ),
        ShoppingItem(
          id: 'pending-milk',
          listId: 'l1',
          familyId: 'f1',
          name: 'Whole Milk',
          quantity: 1,
          storeKey: 'walmart',
          isDone: false,
          addedBy: 'A',
          updatedAt: now,
        ),
        ShoppingItem(
          id: 'pending-eggs',
          listId: 'l1',
          familyId: 'f1',
          name: 'Brown Eggs',
          quantity: 1,
          storeKey: 'walmart',
          isDone: false,
          addedBy: 'A',
          updatedAt: now,
        ),
      ];

      String? calledName;
      Map<String, dynamic>? calledArgs;
      final service = ReceiptOcrService(
        cloudCaller: (name, data) async {
          calledName = name;
          calledArgs = data;
          return <String, dynamic>{
            'storeName': 'Walmart',
            'currency': 'USD',
            'total': 12.25,
            'items': [
              {'name': 'Whole Milk', 'quantity': 1, 'totalPrice': 4.25},
              {'name': 'Eggs Large', 'quantity': 2, 'totalPrice': 8.0},
              {'name': 'Bananas', 'quantity': 1, 'unitPrice': 1.99},
            ],
          };
        },
      );

      final parsed = await service.recognizeReceipt(
        imageBytes: Uint8List.fromList([1, 2, 3, 4]),
        mimeType: 'image/png',
        locale: 'en',
      );

      expect(calledName, 'parseReceiptImage');
      expect(calledArgs?['imageBase64'], base64Encode([1, 2, 3, 4]));
      expect(calledArgs?['mimeType'], 'image/png');
      expect(parsed.items, hasLength(3));
      expect(parsed.items[1].effectiveUnitPrice, 4.0);

      final matches = matchReceiptToShoppingList(
        receiptItems: parsed.items,
        listItems: listItems,
      );
      expect(matches, hasLength(3));
      expect(matches[0].matchedListItem?.id, 'pending-milk');
      expect(matches[1].matchedListItem?.id, 'pending-eggs');
      expect(matches[2].matchedListItem, isNull);
    });

    testWidgets('showReceiptReviewDialog allows toggling items and returns selected list',
        (WidgetTester tester) async {
      List<ReceiptItemMatch>? result;
      const receipt = ParsedReceiptResult(
        storeName: 'Trader Joe\'s',
        total: 9.5,
        items: [
          ReceiptLineItem(name: 'Whole Milk', quantity: 1, unitPrice: 4.5),
          ReceiptLineItem(name: 'Bananas', quantity: 1, unitPrice: 5.0),
        ],
      );
      final matches = [
        ReceiptItemMatch(
          receiptItem: receipt.items[0],
          matchedListItem: ShoppingItem(
            id: 'i1',
            listId: 'l1',
            familyId: 'f1',
            name: 'Whole Milk',
            quantity: 1,
            storeKey: 'walmart',
            isDone: false,
            addedBy: 'Alex',
            updatedAt: DateTime(2026, 12, 7),
          ),
        ),
        ReceiptItemMatch(receiptItem: receipt.items[1]),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await showReceiptReviewDialog(
                    ctx,
                    receipt: receipt,
                    matches: matches,
                    currency: AppCurrency.usd,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('In list'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      expect(find.text('Apply (2)'), findsOneWidget);

      await tester.tap(find.text('Bananas'));
      await tester.pumpAndSettle();
      expect(find.text('Apply (1)'), findsOneWidget);

      await tester.tap(find.widgetWithText(AppButton, 'Apply (1)'));
      await tester.pumpAndSettle();

      expect(result, hasLength(1));
      expect(result!.first.receiptItem.name, 'Whole Milk');
    });
  });
}
