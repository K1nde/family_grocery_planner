import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../ui/components/app_top_bar.dart';
import '../../../../ui/components/buttons/springy_button.dart';
import '../../../../ui/components/feedback/app_snackbar.dart';
import '../../../../ui/theme/app_colors.dart';
import '../../../../ui/theme/app_scroll_physics.dart';
import '../../../../ui/theme/app_spacing.dart';
import '../../../../ui/theme/app_text_styles.dart';
import '../providers/family_setup_providers.dart';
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
    if (name.isEmpty) return;
    await ref.read(createFamilyProvider.notifier).createFamily(name);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createFamilyProvider);
    final isLoading = state.isLoading;
    final horizontalPadding = AppSpacing.getScreenPadding(context);

    // Слушаем изменения state: ошибки и навигация
    ref.listen<CreateFamilyState>(createFamilyProvider, (_, next) {
      if (next.error != null) {
        showAppSnackBar(context, next.error!);
      }
      if (next.createdFamily != null) {
        context.pushReplacement('/invite', extra: next.createdFamily);
      }
    });

    // Если userId ещё не загрузился — показываем loader
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.textPrimary,
            strokeWidth: 2,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(
        title: context.l10n.createFamilyTitle,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const SnappyBouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  const SizedBox(height: 12),

                  // Notion Workspace Icon Badge
                  Center(
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDF3EC), // Notion pastel sage
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF448361).withValues(alpha: 0.25),
                          width: 1.0,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.group_add_outlined,
                          size: 26,
                          color: Color(0xFF448361),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Notion Typography Header
                  Text(
                    context.l10n.createFamilyTitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.authTitle.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Label
                  Text(
                    context.l10n.familyNameLabel,
                    style: AppTextStyles.authFieldLabel.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Notion Unboxed TextField
                  TextField(
                    controller: _familyNameController,
                    enabled: !isLoading,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(30),
                    ],
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    style: AppTextStyles.authFieldText,
                    decoration: InputDecoration(
                      hintText: context.l10n.familyNameHint,
                      hintStyle: AppTextStyles.authFieldHint.copyWith(
                        color: AppColors.textTertiary,
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.home_outlined,
                        color: AppColors.textTertiary,
                        size: 18,
                      ),
                      filled: true,
                      fillColor: AppColors.surface,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppColors.textPrimary,
                          width: 1.2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                    ),
                    onSubmitted: (_) => _createFamily(),
                  ),

                  const SizedBox(height: 24),

                  // Кнопка "Создать семью" (Obsidian CTA)
                  SpringyButton(
                    scaleDown: 0.97,
                    onTap: isLoading ? null : _createFamily,
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.textPrimary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: isLoading
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : Text(
                                context.l10n.createFamilyButton,
                                style: AppTextStyles.authButtonLabel.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.5,
                                ),
                              ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Кнопка "Отмена" (Flat Notion Outline)
                  SpringyButton(
                    scaleDown: 0.97,
                    onTap: isLoading ? null : () => context.pop(),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          context.l10n.cancel,
                          style: AppTextStyles.authButtonLabel.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}