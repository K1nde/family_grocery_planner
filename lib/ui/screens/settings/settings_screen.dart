import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../components/buttons/app_button.dart';
import '../../components/cards/app_card.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_spacing.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _copyInviteCode(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: 'K4T9LZ'));

    if (context.mounted) {
      showAppSnackBar(context, 'Invite code copied');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profile',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'user@example.com',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Family',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Smith Family',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Invite code: K4T9LZ',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy invite code',
                        icon: const Icon(Icons.copy_outlined),
                        onPressed: () => _copyInviteCode(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              variant: AppButtonVariant.destructive,
              label: 'Sign out',
              expand: true,
              onPressed: () {
                showAppSnackBar(context, 'Sign out placeholder');
              },
            ),
          ],
        ),
      ),
    );
  }
}