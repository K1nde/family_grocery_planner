import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../ui/components/app_top_bar.dart';
import '../../../../ui/components/buttons/app_button.dart';
import '../../../../ui/components/feedback/app_snackbar.dart';
import '../../../../ui/theme/app_spacing.dart';
import '../providers/family_setup_providers.dart';
import '../../../../ui/components/fields/app_text_field.dart';
import '../../../auth/providers/auth_providers.dart';

class CreateFamilyScreen extends ConsumerStatefulWidget {
  const CreateFamilyScreen({super.key});

  @override
  ConsumerState<CreateFamilyScreen> createState() => _CreateFamilyScreenState();
}

class _CreateFamilyScreenState extends ConsumerState<CreateFamilyScreen> {
  final _familyNameController = TextEditingController();

  @override
  void dispose() {
    _familyNameController.dispose();
    super.dispose();
  }

  Future<void> _createFamily() async {
    final name = _familyNameController.text.trim();
    await ref.read(createFamilyProvider.notifier).createFamily(name);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createFamilyProvider);
    final isLoading = state.isLoading;

    // Слушаем изменения state: ошибки и навигация
    ref.listen<CreateFamilyState>(createFamilyProvider, (_, next) {
      if (next.error != null) {
        showAppSnackBar(context, next.error!);
      }
      if (next.createdFamily != null) {
        // ✅ ПРАВИЛЬНО: передаём маршрут как строку + extra с объектом Family
        context.pushReplacement('/invite', extra: next.createdFamily);
      }
    });

    // Если userId ещё не загрузился — показываем loader
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppTopBar(
        title: context.l10n.createFamilyTitle,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.createFamilyTitle,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppTextField(
                label: context.l10n.familyNameLabel,
                hint: context.l10n.familyNameHint,
                controller: _familyNameController,
                enabled: !isLoading,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: context.l10n.createFamilyButton,
                expand: true,
                onPressed: isLoading ? null : _createFamily,
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                variant: AppButtonVariant.text,
                label: context.l10n.cancel,
                expand: true,
                onPressed: isLoading ? null : () => context.pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}