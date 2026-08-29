import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/family/presentation/providers/family_setup_providers.dart';
import '../../components/app_top_bar.dart';
import '../../theme/app_text_styles.dart';

class JoinFamilyScreen extends ConsumerStatefulWidget {
  const JoinFamilyScreen({super.key});

  @override
  ConsumerState<JoinFamilyScreen> createState() => _JoinFamilyScreenState();
}

class _JoinFamilyScreenState extends ConsumerState<JoinFamilyScreen> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _joinFamily() async {
    final code = _codeController.text.trim().toUpperCase();
    await ref.read(joinFamilyProvider.notifier).joinFamily(code);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(joinFamilyProvider);

    return Scaffold(
      appBar: AppTopBar(
        title: context.l10n.joinFamilyTitle,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.enterInviteCode,
              style: AppTextStyles.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.inviteCodeHelper,
              style: AppTextStyles.bodySecondary,
            ),
            const SizedBox(height: 32),
            TextFormField(
              controller: _codeController,
              decoration: InputDecoration(
                labelText: context.l10n.inviteCode,
                hintText: 'ABC123',
                border: const OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                LengthLimitingTextInputFormatter(6),
              ],
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return context.l10n.enterInviteCodeError;
                }
                if (value.length != 6) {
                  return context.l10n.inviteCodeLengthError;
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            if (state.error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            ElevatedButton(
              onPressed: state.isLoading ? null : _joinFamily,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: state.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      context.l10n.joinFamilyButton,
                      style: AppTextStyles.authButtonLabel,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}