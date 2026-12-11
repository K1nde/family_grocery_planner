import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/media/product_image_cache.dart';
import '../../../../features/items/utils/product_icon_resolver.dart';
import '../../../components/feedback/app_snackbar.dart';
import '../../../components/media/app_cached_image.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import '../controllers/item_form_controller.dart';

/// Отображает модальное окно выбора фото товара (Камера / Галерея / Удалить).
void showItemImagePickerSheet(
  BuildContext context,
  ItemFormController controller,
) {
  FocusScope.of(context).unfocus();
  showDialog<void>(
    context: context,
    builder: (ctx) {
      final colors = AppThemeColors.of(ctx);
      final hasPhoto = controller.selectedImageUrl != null &&
          controller.selectedImageUrl!.isNotEmpty;
      return Dialog(
        backgroundColor: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mediumBorder,
          side: BorderSide(color: colors.outlineVariant, width: 1.0),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    tooltip: context.l10n.cancel,
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: colors.textPrimary,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.l10n.itemPhotoModalTitle,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: colors.outlineVariant, height: 1),
              const SizedBox(height: 8),
              ListTile(
                dense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.smallBorder,
                ),
                leading: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors.notionBlueBg,
                    borderRadius: AppRadius.smallBorder,
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    color: colors.notionBlue,
                    size: 18,
                  ),
                ),
                title: Text(
                  context.l10n.takePhoto,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right,
                  color: colors.textTertiary,
                  size: 18,
                ),
                onTap: () {
                  final uploadErr = context.l10n.uploadImageFailed;
                  final deniedErr = context.l10n.photoPermissionDeniedError;
                  Navigator.of(ctx).pop();
                  controller.pickImage(
                    ImageSource.camera,
                    uploadErrorText: uploadErr,
                    permissionDeniedText: deniedErr,
                    onError: (msg) {
                      if (context.mounted) {
                        showAppSnackBar(context, msg, isError: true);
                      }
                    },
                  );
                },
              ),
              ListTile(
                dense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.smallBorder,
                ),
                leading: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors.notionPurpleBg,
                    borderRadius: AppRadius.smallBorder,
                  ),
                  child: Icon(
                    Icons.photo_library_rounded,
                    color: colors.notionPurple,
                    size: 18,
                  ),
                ),
                title: Text(
                  context.l10n.chooseFromGallery,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right,
                  color: colors.textTertiary,
                  size: 18,
                ),
                onTap: () {
                  final uploadErr = context.l10n.uploadImageFailed;
                  final deniedErr = context.l10n.photoPermissionDeniedError;
                  Navigator.of(ctx).pop();
                  controller.pickImage(
                    ImageSource.gallery,
                    uploadErrorText: uploadErr,
                    permissionDeniedText: deniedErr,
                    onError: (msg) {
                      if (context.mounted) {
                        showAppSnackBar(context, msg, isError: true);
                      }
                    },
                  );
                },
              ),
              if (hasPhoto) ...[
                Divider(color: colors.outlineVariant, height: 1),
                ListTile(
                  dense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.smallBorder,
                  ),
                  leading: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: colors.notionRedBg,
                      borderRadius: AppRadius.smallBorder,
                    ),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: colors.notionRed,
                      size: 18,
                    ),
                  ),
                  title: Text(
                    context.l10n.removePhoto,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: colors.notionRed,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    controller.clearImage();
                  },
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// Виджет предпросмотра изображения товара или умного плейсхолдера со схематической иконкой категории.
class ItemImagePreviewWidget extends StatelessWidget {
  const ItemImagePreviewWidget({
    super.key,
    required this.imageUrl,
    required this.itemName,
    this.categoryInfo,
  });

  final String? imageUrl;
  final String itemName;
  final ProductCategoryInfo? categoryInfo;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final img = imageUrl?.trim();
    if (img != null && img.isNotEmpty) {
      return AppCachedImage(
        imageUrl: img,
        memCacheWidth: ProductImageCache.formPreviewMemCacheSize,
        memCacheHeight: ProductImageCache.formPreviewMemCacheSize,
        fit: BoxFit.cover,
        placeholderBuilder: (_) => Container(
          color: colors.surfaceVariant,
          child: Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colors.textSecondary,
              ),
            ),
          ),
        ),
        errorBuilder: (_) => _buildPlaceholder(colors),
      );
    }
    return _buildPlaceholder(colors);
  }

  Widget _buildPlaceholder(AppThemeColors colors) {
    final info = categoryInfo ?? ProductIconResolver.resolve(itemName);
    final bgColor = colors.adaptIconBackground(
      info.backgroundColor,
      info.color,
    );
    final fgColor = colors.adaptIconColor(info.color);
    return Container(
      color: bgColor,
      alignment: Alignment.center,
      child: FaIcon(
        info.icon,
        size: 22,
        color: fgColor,
      ),
    );
  }
}
