import 'dart:io';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/utils/product_icon_resolver.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/item_form_controller.dart';

/// Отображает шторку выбора фото товара (Камера / Галерея / Удалить).
void showItemImagePickerSheet(
  BuildContext context,
  ItemFormController controller,
) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final hasPhoto = controller.selectedImageUrl != null &&
          controller.selectedImageUrl!.isNotEmpty;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 28),
                  Text(
                    context.l10n.itemPhotoModalTitle,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: AppColors.primaryShadow,
                    size: 20,
                  ),
                ),
                title: Text(
                  context.l10n.takePhoto,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: AppColors.textTertiary,
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  controller.pickImage(
                    ImageSource.camera,
                    uploadErrorText: context.l10n.uploadImageFailed,
                  );
                },
              ),
              const Divider(color: AppColors.divider, height: 1),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.photo_library_rounded,
                    color: AppColors.primaryShadow,
                    size: 20,
                  ),
                ),
                title: Text(
                  context.l10n.chooseFromGallery,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: AppColors.textTertiary,
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  controller.pickImage(
                    ImageSource.gallery,
                    uploadErrorText: context.l10n.uploadImageFailed,
                  );
                },
              ),
              if (hasPhoto) ...[
                const Divider(color: AppColors.divider, height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    context.l10n.removePhoto,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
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
    final img = imageUrl?.trim();
    if (img != null && img.isNotEmpty) {
      if (img.startsWith('http://') || img.startsWith('https://')) {
        final secureUrl =
            img.startsWith('http://') ? 'https://${img.substring(7)}' : img;
        return Image.network(
          secureUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              color: AppColors.primaryAccent.withValues(alpha: 0.08),
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryAccent,
                  ),
                ),
              ),
            );
          },
          errorBuilder: (_, _, _) => _buildPlaceholder(),
        );
      }
      final file = File(img);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildPlaceholder(),
        );
      }
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    final info = categoryInfo ?? ProductIconResolver.resolve(itemName);
    return Container(
      color: info.backgroundColor,
      alignment: Alignment.center,
      child: FaIcon(
        info.icon,
        size: 32,
        color: info.color,
      ),
    );
  }
}
