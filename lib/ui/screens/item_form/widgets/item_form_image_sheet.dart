import 'dart:io';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/utils/product_icon_resolver.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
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
      final hasPhoto = controller.selectedImageUrl != null &&
          controller.selectedImageUrl!.isNotEmpty;
      return Dialog(
        backgroundColor: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.outlineVariant, width: 1.0),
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
                    constraints: const BoxConstraints(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: AppColors.textPrimary,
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
              const Divider(color: AppColors.outlineVariant, height: 1),
              const SizedBox(height: 8),
              ListTile(
                dense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                leading: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7F3F8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: Color(0xFF337EA9),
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
                trailing: const Icon(
                  Icons.chevron_right,
                  color: AppColors.textTertiary,
                  size: 18,
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  controller.pickImage(
                    ImageSource.camera,
                    uploadErrorText: context.l10n.uploadImageFailed,
                  );
                },
              ),
              ListTile(
                dense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                leading: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F0F7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.photo_library_rounded,
                    color: Color(0xFF9065B0),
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
                trailing: const Icon(
                  Icons.chevron_right,
                  color: AppColors.textTertiary,
                  size: 18,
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
                const Divider(color: AppColors.outlineVariant, height: 1),
                ListTile(
                  dense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  leading: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDEBEC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFD44C47),
                      size: 18,
                    ),
                  ),
                  title: Text(
                    context.l10n.removePhoto,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: const Color(0xFFD44C47),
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
              color: AppColors.surfaceVariant,
              child: const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.textSecondary,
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
