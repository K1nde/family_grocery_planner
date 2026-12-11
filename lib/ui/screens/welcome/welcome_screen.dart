import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/providers/welcome_seen_provider.dart';
import '../../components/buttons/app_button.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/illustrations/mascot_illustration.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

class _WelcomeSlideData {
  const _WelcomeSlideData({
    required this.assetPath,
    required this.fallbackIcon,
    required this.badgeIcon,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.features,
  });

  final String assetPath;
  final IconData fallbackIcon;
  final IconData badgeIcon;
  final String badge;
  final String title;
  final String subtitle;
  final List<String> features;
}

/// 3-слайдовый экран знакомства с приложением перед экраном входа/регистрации.
/// Объясняет ценность создания аккаунта с помощью маскота Сэма и кнопки «Пропустить».
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({
    super.key,
    this.onCompleted,
  });

  final VoidCallback? onCompleted;

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  late final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isCompleting = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<_WelcomeSlideData> _buildSlides(AppLocalizations l10n) => [
        _WelcomeSlideData(
          assetPath: MascotAssets.welcomeFamily,
          fallbackIcon: Icons.local_grocery_store_outlined,
          badgeIcon: Icons.people_alt_outlined,
          badge: l10n.welcomeSlide1Badge,
          title: l10n.welcomeSlide1Title,
          subtitle: l10n.welcomeSlide1Subtitle,
          features: [
            l10n.welcomeSlide1Feature1,
            l10n.welcomeSlide1Feature2,
          ],
        ),
        _WelcomeSlideData(
          assetPath: MascotAssets.welcomeCloud,
          fallbackIcon: Icons.storefront_outlined,
          badgeIcon: Icons.storefront_outlined,
          badge: l10n.welcomeSlide2Badge,
          title: l10n.welcomeSlide2Title,
          subtitle: l10n.welcomeSlide2Subtitle,
          features: [
            l10n.welcomeSlide2Feature1,
            l10n.welcomeSlide2Feature2,
          ],
        ),
        _WelcomeSlideData(
          assetPath: MascotAssets.welcomeBudget,
          fallbackIcon: Icons.insights_rounded,
          badgeIcon: Icons.insights_rounded,
          badge: l10n.welcomeSlide3Badge,
          title: l10n.welcomeSlide3Title,
          subtitle: l10n.welcomeSlide3Subtitle,
          features: [
            l10n.welcomeSlide3Feature1,
            l10n.welcomeSlide3Feature2,
          ],
        ),
      ];

  Future<void> _handleNext(int totalSlides) async {
    if (_currentPage >= totalSlides - 1) return;
    await _pageController.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _completeWelcome() async {
    if (_isCompleting) return;
    _isCompleting = true;
    await ref.read(welcomeSeenProvider.notifier).markSeen();
    widget.onCompleted?.call();
    if (!mounted) return;
    GoRouter.maybeOf(context)?.go('/auth');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final l10n = context.l10n;
    final slides = _buildSlides(l10n);
    final screenSize = MediaQuery.sizeOf(context);
    final horizontalPadding = screenSize.width <= 360 ? 16.0 : 22.0;
    final illustrationSize = (screenSize.height * 0.27).clamp(185.0, 250.0);
    final isLastSlide = _currentPage >= slides.length - 1;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header: step indicator pill + Skip button
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    12,
                    horizontalPadding,
                    4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: AppRadius.smallBorder,
                            border: Border.all(
                              color: colors.outlineVariant,
                              width: 1.0,
                            ),
                          ),
                          child: Text(
                            l10n.welcomeStepIndicator(
                              _currentPage + 1,
                              slides.length,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SpringyButton(
                        key: const ValueKey('welcome_skip_button'),
                        semanticLabel: l10n.welcomeSkipButton,
                        scaleDown: 0.96,
                        onTap: _completeWelcome,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              child: ExcludeSemantics(
                                child: Text(
                                  l10n.welcomeSkipButton,
                                  style: AppTextStyles.bodySecondary.copyWith(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Slides PageView
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: slides.length,
                    physics: const SnappyBouncingScrollPhysics(),
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) {
                      final slide = slides[index];
                      return _WelcomeSlidePage(
                        slide: slide,
                        horizontalPadding: horizontalPadding,
                        illustrationSize: illustrationSize,
                      );
                    },
                  ),
                ),

                // Footer: indicators + Obsidian CTA button
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    8,
                    horizontalPadding,
                    20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(slides.length, (index) {
                          final isActive = index == _currentPage;
                          return AnimatedContainer(
                            key: ValueKey('welcome_dot_$index'),
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: isActive ? 20 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? colors.textPrimary
                                  : colors.outline,
                              borderRadius: AppRadius.checkboxBorder,
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 14),
                      AppButton(
                        key: const ValueKey('welcome_primary_cta'),
                        label: isLastSlide
                            ? l10n.welcomeGetStartedButton
                            : l10n.welcomeNextButton,
                        icon: Icons.arrow_forward_rounded,
                        variant: AppButtonVariant.obsidian,
                        expand: true,
                        onPressed: isLastSlide
                            ? _completeWelcome
                            : () => _handleNext(slides.length),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeSlidePage extends StatelessWidget {
  const _WelcomeSlidePage({
    required this.slide,
    required this.horizontalPadding,
    required this.illustrationSize,
  });

  final _WelcomeSlideData slide;
  final double horizontalPadding;
  final double illustrationSize;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final minHeight =
            (constraints.maxHeight - 16).clamp(0.0, double.infinity);

        return SingleChildScrollView(
          physics: const SnappyBouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 8,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: MascotIllustration(
                    assetPath: slide.assetPath,
                    height: illustrationSize,
                    width: illustrationSize,
                    fallbackIcon: slide.fallbackIcon,
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: AppRadius.smallBorder,
                      border: Border.all(
                        color: colors.outlineVariant,
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          slide.badgeIcon,
                          size: 14,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            slide.badge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.authTitle.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    height: 1.22,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  slide.subtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.authSubtitle.copyWith(
                    fontSize: 13.8,
                    color: colors.textSecondary,
                    height: 1.44,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: AppRadius.buttonBorder,
                    border: Border.all(
                      color: colors.outlineVariant,
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < slide.features.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        _WelcomeFeatureRow(text: slide.features[i]),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WelcomeFeatureRow extends StatelessWidget {
  const _WelcomeFeatureRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 1),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: AppRadius.checkboxBorder,
            border: Border.all(
              color: colors.primary.withValues(alpha: 0.35),
              width: 1.0,
            ),
          ),
          child: Center(
            child: Icon(
              Icons.check_rounded,
              size: 11,
              color: colors.primaryDark,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.bodySecondary.copyWith(
              fontSize: 13.2,
              color: colors.textPrimary,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
