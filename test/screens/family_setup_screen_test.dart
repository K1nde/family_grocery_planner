import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_setup_providers.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/screens/family_setup/family_setup_screen.dart';

class _FakeJoinFamilyNotifier extends JoinFamilyNotifier {
  _FakeJoinFamilyNotifier(this.joinCalls);

  final List<String> joinCalls;

  @override
  JoinFamilyState build() => const JoinFamilyState();

  @override
  Future<void> joinFamily(String code) async {
    joinCalls.add(code);
  }
}

class _FakeCreateFamilyNotifier extends CreateFamilyNotifier {
  @override
  CreateFamilyState build() => const CreateFamilyState();

  @override
  Future<void> createFamily(String name) async {}
}

Widget _buildTestApp({
  required List<String> joinCalls,
  required UserProfile profile,
  Family? currentFamily,
  String? initialInviteCode,
}) {
  return ProviderScope(
    overrides: [
      authStateProvider.overrideWithValue(AsyncData(profile)),
      currentFamilyProvider.overrideWithValue(AsyncData(currentFamily)),
      joinFamilyProvider.overrideWith(() => _FakeJoinFamilyNotifier(joinCalls)),
      createFamilyProvider.overrideWith(_FakeCreateFamilyNotifier.new),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: FamilySetupScreen(initialInviteCode: initialInviteCode),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('FamilySetupScreen deep link & switch confirmation', () {
    testWidgets(
      'pre-fills invite code from deep link without auto-submitting',
      (tester) async {
        final joinCalls = <String>[];
        const profile = UserProfile(
          uid: 'u1',
          email: 'u1@example.com',
          familyId: 'fam_1',
        );
        const currentFamily = Family(
          id: 'fam_1',
          name: 'Current',
          ownerId: 'u1',
          inviteCode: 'OLD111',
          memberIds: ['u1'],
        );

        await tester.pumpWidget(
          _buildTestApp(
            joinCalls: joinCalls,
            profile: profile,
            currentFamily: currentFamily,
            initialInviteCode: 'abc123',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ABC123'), findsOneWidget);
        expect(joinCalls, isEmpty);
      },
    );

    testWidgets(
      'joins directly without confirmation when user has no existing family',
      (tester) async {
        final joinCalls = <String>[];
        const profile = UserProfile(
          uid: 'u1',
          email: 'u1@example.com',
          familyId: null,
        );

        await tester.pumpWidget(
          _buildTestApp(
            joinCalls: joinCalls,
            profile: profile,
            initialInviteCode: 'abc123',
          ),
        );
        await tester.pumpAndSettle();

        final cta = find.byKey(const ValueKey('family_setup_primary_cta'));
        await tester.ensureVisible(cta);
        await tester.tap(cta);
        await tester.pumpAndSettle();

        expect(find.text('Switch family?'), findsNothing);
        expect(joinCalls, ['ABC123']);
      },
    );

    testWidgets(
      'prompts confirmation for multi-member family and cancels / confirms properly',
      (tester) async {
        final joinCalls = <String>[];
        const profile = UserProfile(
          uid: 'u1',
          email: 'u1@example.com',
          familyId: 'fam_1',
        );
        const currentFamily = Family(
          id: 'fam_1',
          name: 'Current',
          ownerId: 'u1',
          inviteCode: 'OLD111',
          memberIds: ['u1', 'u2'],
        );

        await tester.pumpWidget(
          _buildTestApp(
            joinCalls: joinCalls,
            profile: profile,
            currentFamily: currentFamily,
            initialInviteCode: 'abc123',
          ),
        );
        await tester.pumpAndSettle();

        final cta = find.byKey(const ValueKey('family_setup_primary_cta'));
        await tester.ensureVisible(cta);
        await tester.tap(cta);
        await tester.pumpAndSettle();

        expect(find.text('Switch family?'), findsOneWidget);
        expect(
          find.text(
            'Joining with code ABC123 will remove you from your current family and switch you to the new one.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(joinCalls, isEmpty);

        await tester.tap(cta);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Switch family'));
        await tester.pumpAndSettle();
        expect(joinCalls, ['ABC123']);
      },
    );

    testWidgets(
      'shows sole-member deletion warning when user is the only family member',
      (tester) async {
        final joinCalls = <String>[];
        const profile = UserProfile(
          uid: 'u1',
          email: 'u1@example.com',
          familyId: 'fam_1',
        );
        const currentFamily = Family(
          id: 'fam_1',
          name: 'Solo Family',
          ownerId: 'u1',
          inviteCode: 'OLD111',
          memberIds: ['u1'],
        );

        await tester.pumpWidget(
          _buildTestApp(
            joinCalls: joinCalls,
            profile: profile,
            currentFamily: currentFamily,
            initialInviteCode: 'abc123',
          ),
        );
        await tester.pumpAndSettle();

        final cta = find.byKey(const ValueKey('family_setup_primary_cta'));
        await tester.ensureVisible(cta);
        await tester.tap(cta);
        await tester.pumpAndSettle();

        expect(find.text('Switch family?'), findsOneWidget);
        expect(
          find.text(
            'You are the only member of your current family. Joining with code ABC123 will delete your current family and switch you to the new one.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Switch family'));
        await tester.pumpAndSettle();
        expect(joinCalls, ['ABC123']);
      },
    );
  });
}
