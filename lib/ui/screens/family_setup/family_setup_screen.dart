import 'package:flutter/material.dart';

import '../../components/buttons/app_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/app_text_field.dart';
import '../../theme/app_spacing.dart';

enum _FamilySetupMode {
  choice,
  create,
  join,
}

class FamilySetupScreen extends StatefulWidget {
  const FamilySetupScreen({super.key});

  @override
  State<FamilySetupScreen> createState() => _FamilySetupScreenState();
}

class _FamilySetupScreenState extends State<FamilySetupScreen> {
  _FamilySetupMode _mode = _FamilySetupMode.choice;

  final _familyNameController = TextEditingController();
  final _inviteCodeController = TextEditingController();

  @override
  void dispose() {
    _familyNameController.dispose();
    _inviteCodeController.dispose();
    super.dispose();
  }

  void _backToChoice() {
    setState(() {
      _mode = _FamilySetupMode.choice;
    });
  }

  List<Widget> _buildChoice(BuildContext context) {
    final theme = Theme.of(context);

    return [
      Text(
        'You don’t have a family yet.',
        style: theme.textTheme.titleLarge,
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(
        'Create a family or join with an invite code.',
        style: theme.textTheme.bodyMedium,
      ),
      const SizedBox(height: AppSpacing.xxl),
      AppButton(
        label: 'Create Family',
        expand: true,
        onPressed: () {
          setState(() {
            _mode = _FamilySetupMode.create;
          });
        },
      ),
      const SizedBox(height: AppSpacing.md),
      AppButton(
        variant: AppButtonVariant.secondary,
        label: 'Join with Invite Code',
        expand: true,
        onPressed: () {
          setState(() {
            _mode = _FamilySetupMode.join;
          });
        },
      ),
    ];
  }

  List<Widget> _buildCreate(BuildContext context) {
    return [
      AppTextField(
        label: 'Family name',
        hint: 'My Family',
        helper: 'Optional',
        controller: _familyNameController,
      ),
      const SizedBox(height: AppSpacing.xl),
      AppButton(
        label: 'Create Family',
        expand: true,
        onPressed: () {
          showAppSnackBar(context, 'Family created placeholder');
        },
      ),
      const SizedBox(height: AppSpacing.md),
      AppButton(
        variant: AppButtonVariant.text,
        label: 'Back',
        expand: true,
        onPressed: _backToChoice,
      ),
    ];
  }

  List<Widget> _buildJoin(BuildContext context) {
    return [
      AppTextField(
        label: 'Invite code',
        hint: 'K4T9LZ',
        helper: 'Enter the 6-character invite code',
        controller: _inviteCodeController,
      ),
      const SizedBox(height: AppSpacing.xl),
      AppButton(
        label: 'Join',
        expand: true,
        onPressed: () {
          showAppSnackBar(context, 'Join family placeholder');
        },
      ),
      const SizedBox(height: AppSpacing.md),
      AppButton(
        variant: AppButtonVariant.text,
        label: 'Back',
        expand: true,
        onPressed: _backToChoice,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family setup'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_mode == _FamilySetupMode.choice)
                ..._buildChoice(context),
              if (_mode == _FamilySetupMode.create) ...[
                Text(
                  'Create family',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xl),
                ..._buildCreate(context),
              ],
              if (_mode == _FamilySetupMode.join) ...[
                Text(
                  'Join family',
                  style: theme.textTheme.titleLarge,
                ),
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