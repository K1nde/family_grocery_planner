import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/features/items/models/store_type.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/components/buttons/social_auth_button.dart';
import 'package:family_grocery_planner/ui/components/chips/app_segmented_control.dart';
import 'package:family_grocery_planner/ui/components/chips/store_badge.dart';
import 'package:family_grocery_planner/ui/components/dialogs/confirm_dialog.dart';
import 'package:family_grocery_planner/ui/components/feedback/app_snackbar.dart';
import 'package:family_grocery_planner/ui/components/feedback/sync_status_banner.dart';
import 'package:family_grocery_planner/ui/components/popovers/notion_anchored_popover.dart';
import 'package:family_grocery_planner/ui/components/qr/notion_qr_code_view.dart';
import 'package:family_grocery_planner/ui/screens/auth/verify_email_code_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/store_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/tag_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/avatar_picker_sheet.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/currency_picker_sheet.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_family_card.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/notion_edit_list_dialog.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/smart_action_dock.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_edit_budget_dialog.dart';
import 'package:family_grocery_planner/ui/screens/welcome/welcome_screen.dart';
import 'package:family_grocery_planner/ui/theme/app_scroll_physics.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

Widget _wrapTestApp(
  Widget child, {
  ThemeMode themeMode = ThemeMode.light,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Fix #42: Contrast tokens, surfaces & AppButton unification', () {
    testWidgets('Muted StoreBadge uses textTertiary and surfaceVariant in light & dark themes', (tester) async {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final expectedPalette =
            mode == ThemeMode.dark ? AppThemeColors.dark : AppThemeColors.light;

        await tester.pumpWidget(
          _wrapTestApp(
            const Center(
              child: StoreBadge(
                store: StoreType.walmart,
                storeName: 'Walmart',
                muted: true,
              ),
            ),
            themeMode: mode,
          ),
        );
        await tester.pumpAndSettle();

        final textWidget = tester.widget<Text>(find.text('Walmart'));
        expect(textWidget.style?.color, expectedPalette.textTertiary);

        final badgeContainer = tester.widget<Container>(
          find.ancestor(
            of: find.text('Walmart'),
            matching: find.byType(Container),
          ).first,
        );
        final decoration = badgeContainer.decoration as BoxDecoration;
        expect(decoration.color, expectedPalette.surfaceVariant);
      }
    });

    testWidgets('Undo snackbar uses onPrimaryContainer foreground on primaryContainer', (tester) async {
      await tester.pumpWidget(
        _wrapTestApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () {
                showAppSnackBar(
                  ctx,
                  'Deleted milk',
                  actionLabel: 'Undo',
                  onPressed: () {},
                );
              },
              child: const Text('Trigger'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Trigger'));
      await tester.pump();

      final undoText = tester.widget<Text>(find.text('Undo'));
      expect(undoText.style?.color, AppThemeColors.light.onPrimaryContainer);
      final undoIcon = tester.widget<Icon>(find.byIcon(Icons.undo_rounded));
      expect(undoIcon.color, AppThemeColors.light.onPrimaryContainer);
    });

    testWidgets('AppScrollBehavior uses theme-aware dark thumbColor', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark,
            scrollBehavior: const AppScrollBehavior(),
            home: Scaffold(
              body: ListView(
                children: const [SizedBox(height: 1200, child: Text('Scrollable'))],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final rawScrollbar = tester.widget<RawScrollbar>(find.byType(RawScrollbar));
      expect(
        rawScrollbar.thumbColor,
        AppThemeColors.dark.textSecondary.withValues(alpha: 0.48),
      );
    });

    testWidgets('showNotionAnchoredPopover uses colors.surface and isolates route semantics', (tester) async {
      final anchorKey = GlobalKey();
      await tester.pumpWidget(
        _wrapTestApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              key: anchorKey,
              onPressed: () {
                showNotionAnchoredPopover<void>(
                  context: ctx,
                  anchorKey: anchorKey,
                  builder: (_) => const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Popover Content'),
                  ),
                );
              },
              child: const Text('Anchor'),
            ),
          ),
          themeMode: ThemeMode.dark,
        ),
      );

      await tester.tap(find.text('Anchor'));
      await tester.pumpAndSettle();

      expect(find.text('Popover Content'), findsOneWidget);

      final container = tester.widget<Container>(
        find.ancestor(
          of: find.text('Popover Content'),
          matching: find.byWidgetPredicate(
            (w) => w is Container && w.decoration is BoxDecoration,
          ),
        ).first,
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, AppThemeColors.dark.surface);

      final routeSemantics = tester.widgetList<Semantics>(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.scopesRoute == true,
        ),
      );
      expect(routeSemantics, isNotEmpty);
    });

    testWidgets('WelcomeScreen, ConfirmDialog, NotionEditBudgetDialog, StoreFormScreen & TagFormScreen render AppButton', (tester) async {
      await tester.pumpWidget(_wrapTestApp(const WelcomeScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(AppButton), findsOneWidget);

      await tester.pumpWidget(
        _wrapTestApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () {
                showAppConfirmDialog(
                  ctx,
                  title: 'Confirm',
                  message: 'Proceed?',
                );
              },
              child: const Text('ShowConfirm'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ShowConfirm'));
      await tester.pumpAndSettle();
      expect(find.byType(AppButton), findsNWidgets(2));
      await tester.tap(find.widgetWithText(AppButton, 'Cancel'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        _wrapTestApp(
          NotionEditBudgetDialog(initialBudget: 500, onSave: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppButton), findsOneWidget);

      await tester.pumpWidget(_wrapTestApp(const StoreFormScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(AppButton), findsOneWidget);

      await tester.pumpWidget(_wrapTestApp(const TagFormScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(AppButton), findsOneWidget);
    });
  });

  group('Fix #38: No duplicate Semantics, QR/OTP labels & >=44dp hit targets', () {
    testWidgets('AppButton, AppSegmentedControl, SocialAuthButton & SyncStatusBanner avoid duplicate semantic labels', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrapTestApp(
            Column(
              children: [
                AppButton(label: 'Continue Action', onPressed: () {}),
                AppSegmentedControl<int>(
                  selectedValue: 0,
                  onChanged: (_) {},
                  items: const [
                    AppSegmentItem(value: 0, label: 'First Tab'),
                    AppSegmentItem(value: 1, label: 'Second Tab'),
                  ],
                ),
                SocialAuthButton(
                  icon: Icons.g_mobiledata,
                  label: 'Google Sign',
                  onTap: () {},
                ),
                const SyncStatusBanner(statusOverride: SyncStatus.offline),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel('Continue Action'), findsOneWidget);
        expect(find.bySemanticsLabel('First Tab'), findsOneWidget);
        expect(find.bySemanticsLabel('Second Tab'), findsOneWidget);
        expect(find.bySemanticsLabel('Google Sign'), findsOneWidget);

        // Verify inner label Text does not expose a redundant labeled SemanticsNode
        final appButtonSemantics = tester.getSemantics(find.byType(AppButton));
        final labeledDescendants = <SemanticsNode>[];
        void collectLabeled(SemanticsNode node) {
          node.visitChildren((child) {
            if (child.label.isNotEmpty) {
              labeledDescendants.add(child);
            }
            collectLabeled(child);
            return true;
          });
        }
        collectLabeled(appButtonSemantics);
        expect(labeledDescendants, isEmpty);
      } finally {
        handle.dispose();
      }
    });

    testWidgets('NotionQrCodeView & VerifyEmailCodeScreen expose proper labels and exclude duplicate digit semantics', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrapTestApp(
            const Column(
              children: [
                NotionQrCodeView(data: 'familygrocery://invite/ABC123'),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        final qrSemantics = tester.getSemantics(find.byType(NotionQrCodeView));
        expect(qrSemantics.label, 'Family invite QR code');
        expect(qrSemantics.flagsCollection.isImage, isTrue);

        await tester.pumpWidget(
          _wrapTestApp(const VerifyEmailCodeScreen(initialEmail: 'a@b.com')),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel('6-digit verification code'),
          findsOneWidget,
        );
        final excludeFinder = find.descendant(
          of: find.byType(VerifyEmailCodeScreen),
          matching: find.byType(ExcludeSemantics),
        );
        expect(excludeFinder, findsWidgets);
      } finally {
        handle.dispose();
      }
    });

    testWidgets('Icon buttons, grids & SmartActionDock expose labels and >=44dp hit targets', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        // 1) SettingsFamilyCard kick button >= 44dp
        final settingsController = SettingsController();
        await tester.pumpWidget(
          _wrapTestApp(
            SingleChildScrollView(
              child: SettingsFamilyCard(
                family: const Family(
                  id: 'fam_1',
                  name: 'Home',
                  ownerId: 'u1',
                  inviteCode: 'CODE12',
                  memberIds: ['u1', 'u2'],
                ),
                membersList: const [
                  {'uid': 'u1', 'displayName': 'Owner', 'email': 'o@a.com', 'avatarIndex': 0},
                  {'uid': 'u2', 'displayName': 'Guest', 'email': 'g@a.com', 'avatarIndex': 1},
                ],
                currentUserId: 'u1',
                isCreator: true,
                controller: settingsController,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final kickSize = tester.getSize(find.byTooltip('Remove'));
        expect(kickSize.width, greaterThanOrEqualTo(44));
        expect(kickSize.height, greaterThanOrEqualTo(44));

        // 2) CurrencyPickerSheet close button >= 44dp
        await tester.pumpWidget(
          _wrapTestApp(
            Consumer(
              builder: (ctx, ref, _) => ElevatedButton(
                onPressed: () => showCurrencyPickerSheet(ctx, ref),
                child: const Text('CurrencyOpen'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('CurrencyOpen'));
        await tester.pumpAndSettle();
        final currencyCloseSize = tester.getSize(find.byTooltip('Close'));
        expect(currencyCloseSize.width, greaterThanOrEqualTo(44));
        expect(currencyCloseSize.height, greaterThanOrEqualTo(44));
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();

        // 3) AvatarPickerSheet back button >= 44dp & labeled preset avatars
        await tester.pumpWidget(
          _wrapTestApp(
            Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showAvatarPickerSheet(ctx, settingsController),
                child: const Text('AvatarOpen'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('AvatarOpen'));
        await tester.pumpAndSettle();
        final avatarBackSize = tester.getSize(find.byTooltip('Back'));
        expect(avatarBackSize.width, greaterThanOrEqualTo(44));
        expect(avatarBackSize.height, greaterThanOrEqualTo(44));
        expect(find.bySemanticsLabel('Avatar 1'), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        // 4) NotionIconPickerDialog 5-col grid & labeled icons
        await tester.pumpWidget(
          _wrapTestApp(
            NotionIconPickerDialog(
              selectedIcon: 'cart',
              onSelected: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        final gridView = tester.widget<GridView>(find.byType(GridView));
        final delegate =
            gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
        expect(delegate.crossAxisCount, 5);
        expect(find.bySemanticsLabel('Groceries'), findsOneWidget);

        // 5) TagFormScreen labeled preset colors
        await tester.pumpWidget(_wrapTestApp(const TagFormScreen()));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Color 1'), findsOneWidget);

        // 6) SmartActionDock -, +, Clear store controls >= 44dp
        final textController = TextEditingController();
        final focusNode = FocusNode();
        addTearDown(textController.dispose);
        addTearDown(focusNode.dispose);
        await tester.pumpWidget(
          _wrapTestApp(
            Stack(
              children: [
                SmartActionDock(
                  controller: textController,
                  focusNode: focusNode,
                  hasInlineText: false,
                  isInlineAddFocused: true,
                  quickQuantity: 2,
                  quickStoreName: 'Walmart',
                  quickTag: null,
                  onQuantityChanged: (_) {},
                  onStoreChanged: (_) {},
                  onTagChanged: (_) {},
                  onQuickAdd: (_) {},
                  onOpenFullForm: () {},
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final tooltip in [
          'Decrease quantity',
          'Increase quantity',
          'Clear store',
        ]) {
          final size = tester.getSize(find.byTooltip(tooltip));
          expect(size.width, greaterThanOrEqualTo(44), reason: tooltip);
          expect(size.height, greaterThanOrEqualTo(44), reason: tooltip);
        }
      } finally {
        handle.dispose();
      }
    });
  });
}
