import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../models/family.dart';
import '../../../../ui/components/app_top_bar.dart';
import '../../../../ui/components/buttons/app_button.dart';
import '../../../../ui/components/feedback/app_snackbar.dart';
import '../../../../ui/theme/app_spacing.dart';

class InviteScreen extends StatelessWidget {
  final Family family;

  const InviteScreen({super.key, required this.family});

  void _copyCode(BuildContext context) {
    final code = family.inviteCode;
    Clipboard.setData(ClipboardData(text: code));
    showAppSnackBar(context, context.l10n.codeCopiedSuccess(code));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppTopBar(
        title: context.l10n.inviteToFamilyTitle,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/shopping-list');
          }
        },
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.inviteFamilyDialogTitle,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.l10n.inviteFamilyDialogMessage(family.name),
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxl),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      family.name,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      '${context.l10n.inviteCode}:',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      family.inviteCode,
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: context.l10n.copyCodeButton,
                expand: true,
                onPressed: () => _copyCode(context),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                label: context.l10n.closeButton,
                expand: true,
                onPressed: () {
                  context.go('/shopping-list');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}