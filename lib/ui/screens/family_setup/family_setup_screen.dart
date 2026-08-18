import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../ui/components/feedback/app_snackbar.dart';
import '../../../ui/theme/app_spacing.dart';
import '../../../features/family/presentation/providers/family_setup_providers.dart';

enum _FamilySetupMode { choice, create, join }

class FamilySetupScreen extends ConsumerStatefulWidget {
  const FamilySetupScreen({super.key});

  @override
  ConsumerState<FamilySetupScreen> createState() => _FamilySetupScreenState();
}

class _FamilySetupScreenState extends ConsumerState<FamilySetupScreen> {
  _FamilySetupMode _mode = _FamilySetupMode.choice;
  final _familyNameController = TextEditingController();
  final _inviteCodeController = TextEditingController();

  @override
  void dispose() {
    _familyNameController.dispose();
    _inviteCodeController.dispose();
    super.dispose();
  }

  void _backToChoice() => setState(() => _mode = _FamilySetupMode.choice);

  Future<void> _createFamily() async {
    final name = _familyNameController.text.trim();
    await ref.read(createFamilyProvider.notifier).createFamily(name);
  }

  Future<void> _joinFamily() async {
    final code = _inviteCodeController.text.trim().toUpperCase();
    await ref.read(joinFamilyProvider.notifier).joinFamily(code);
  }

  // --- РЕАЛИЗАЦИЯ UI ДЛЯ РАЗНЫХ РЕЖИМОВ ---

  List<Widget> _buildChoice(BuildContext context) {
    final theme = Theme.of(context);
    return [
      const SizedBox(height: AppSpacing.xxl),
      Text(
        'Welcome!',
        style: theme.textTheme.headlineMedium,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: AppSpacing.md),
      Text(
        'Create a new family space or join an existing one with an invite code.',
        style: theme.textTheme.bodyMedium,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: AppSpacing.xl),
      ElevatedButton(
        onPressed: () => setState(() => _mode = _FamilySetupMode.create),
        child: const Text('Create Family'),
      ),
      const SizedBox(height: AppSpacing.md),
      OutlinedButton(
        onPressed: () => setState(() => _mode = _FamilySetupMode.join),
        child: const Text('Join with Invite Code'),
      ),
    ];
  }

  List<Widget> _buildCreate(BuildContext context) {
    return [
      TextField(
        controller: _familyNameController,
        decoration: const InputDecoration(
          labelText: 'Family Name',
          hintText: 'e.g. Smith Family',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      ElevatedButton(
        onPressed: _createFamily,
        child: const Text('Create Family'),
      ),
      const SizedBox(height: AppSpacing.md),
      Center(
        child: TextButton(
          onPressed: _backToChoice,
          child: const Text('Back'),
        ),
      ),
    ];
  }

  List<Widget> _buildJoin(BuildContext context) {
    return [
      TextField(
        controller: _inviteCodeController,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(
          labelText: 'Invite Code',
          hintText: 'e.g. K4T9LZ',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      ElevatedButton(
        onPressed: _joinFamily,
        child: const Text('Join Family'),
      ),
      const SizedBox(height: AppSpacing.md),
      Center(
        child: TextButton(
          onPressed: _backToChoice,
          child: const Text('Back'),
        ),
      ),
    ];
  }

  // --- ОСНОВНОЙ BUILD ---

  @override
  Widget build(BuildContext context) {
    // Слушаем результаты create / join
    ref.listen<CreateFamilyState>(createFamilyProvider, (_, next) {
      if (next.error != null) showAppSnackBar(context, next.error!);
      if (next.createdFamily != null) {
        context.pushReplacement('/invite', extra: next.createdFamily);
      }
    });

    ref.listen<JoinFamilyState>(joinFamilyProvider, (_, next) {
      if (next.error != null) showAppSnackBar(context, next.error!);
      if (next.joinedFamily != null) {
    // ✅ НЕ делаем context.go — роутер сам перенаправит,
    // когда userProfileStreamProvider эмитнет новый профиль с familyId.
    // Явный редирект создаёт race condition с обновлением Firestore.
  }
    });

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Family setup')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_mode == _FamilySetupMode.choice) ..._buildChoice(context),
              if (_mode == _FamilySetupMode.create) ...[
                Text('Create family', style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xl),
                ..._buildCreate(context),
              ],
              if (_mode == _FamilySetupMode.join) ...[
                Text('Join family', style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xl),
                ..._buildJoin(context),
              ],
            ],
          ),
        ),
      ),
    );
  }
}