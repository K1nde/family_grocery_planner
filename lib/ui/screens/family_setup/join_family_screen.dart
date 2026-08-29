import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ui/components/app_top_bar.dart';
import '../../../features/family/presentation/providers/family_setup_providers.dart';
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

    ref.listen<JoinFamilyState>(joinFamilyProvider, (previous, next) {
      if (next.joinedFamily != null) {
        // Переход к Shopping List
        // context.go('/shopping-list');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Joined ${next.joinedFamily!.name}!'),
          ),
        );
      }
    });

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Присоединиться к семье',
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Enter invite code',
              style: AppTextStyles.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Ask your family member for the 6-character invite code.',
              style: AppTextStyles.bodySecondary,
            ),
            const SizedBox(height: 32),
            TextFormField(
              controller: _codeController,
              decoration: const InputDecoration(
                labelText: 'Invite Code',
                hintText: 'ABC123',
                border: OutlineInputBorder(),
                helperText: '6 characters',
              ),
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                LengthLimitingTextInputFormatter(6),
              ],
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Enter invite code';
                }
                if (value.length != 6) {
                  return 'Code must be 6 characters';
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
                      'Join Family',
                      style: AppTextStyles.authButtonLabel,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}