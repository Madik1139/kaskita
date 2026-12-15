import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../models/smart_input_result.dart';
import '../../models/transaction_model.dart';
import '../../providers/smart_input_provider.dart';
import 'receipt_scan_sheet.dart';
import 'voice_input_sheet.dart';

/// Helper terpadu untuk membuka alur Input Suara / Scan Struk dari Form Transaksi
/// serta memilih sumber gambar (Kamera / Galeri) secara bersih.
class TransactionSmartInputHelper {
  const TransactionSmartInputHelper._();

  static Future<SmartInputResult?> runAction({
    required BuildContext context,
    required WidgetRef ref,
    required TransactionQuickInputAction action,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required List<ContactOptionModel> contacts,
    bool initialSavePhoto = false,
  }) async {
    FocusScope.of(context).unfocus();
    switch (action) {
      case TransactionQuickInputAction.voice:
        return VoiceInputSheet.show(
          context,
          wallets: wallets,
          categories: categories,
          contacts: contacts,
        );
      case TransactionQuickInputAction.receipt:
        return _runReceiptFlow(
          context: context,
          ref: ref,
          wallets: wallets,
          categories: categories,
          contacts: contacts,
          initialSavePhoto: initialSavePhoto,
        );
    }
  }

  static Future<SmartInputResult?> scanFromImagePath({
    required BuildContext context,
    required String imagePath,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required List<ContactOptionModel> contacts,
    bool initialSavePhoto = false,
  }) {
    FocusScope.of(context).unfocus();
    return ReceiptScanPreviewSheet.show(
      context,
      imagePath: imagePath,
      wallets: wallets,
      categories: categories,
      contacts: contacts,
      initialSavePhoto: initialSavePhoto,
    );
  }

  static Future<ImageSource?> pickReceiptSource(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppMotion.showSmoothBottomSheet<ImageSource>(
      context: context,
      useSafeArea: true,
      builder: (BuildContext ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border(ctx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.receiptSourceSheetTitle,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      child: _ReceiptSourceOptionCard(
                        key: const Key('receipt_source_camera_btn'),
                        icon: LucideIcons.camera,
                        label: l10n.receiptSourceCamera,
                        onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ReceiptSourceOptionCard(
                        key: const Key('receipt_source_gallery_btn'),
                        icon: LucideIcons.image,
                        label: l10n.receiptSourceGallery,
                        onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<String?> pickPhotoOnly({
    required BuildContext context,
    required WidgetRef ref,
  }) async {
    FocusScope.of(context).unfocus();
    final ImageSource? source = await pickReceiptSource(context);
    if (source == null || !context.mounted) return null;
    try {
      return await ref.read(receiptOcrServiceProvider).pickImage(source: source);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.resolveError(error, context.l10n))),
        );
      }
      return null;
    }
  }

  static Future<SmartInputResult?> _runReceiptFlow({
    required BuildContext context,
    required WidgetRef ref,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required List<ContactOptionModel> contacts,
    required bool initialSavePhoto,
  }) async {
    final ImageSource? source = await pickReceiptSource(context);
    if (source == null || !context.mounted) return null;

    String? imagePath;
    try {
      imagePath =
          await ref.read(receiptOcrServiceProvider).pickImage(source: source);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.resolveError(error, context.l10n))),
        );
      }
      return null;
    }

    if (imagePath == null || !context.mounted) return null;
    return ReceiptScanPreviewSheet.show(
      context,
      imagePath: imagePath,
      wallets: wallets,
      categories: categories,
      contacts: contacts,
      initialSavePhoto: initialSavePhoto,
    );
  }

  /// Memastikan kategori hasil deteksi cocok dengan tipe transaksi target.
  static int? resolveValidCategoryId({
    required SmartInputResult result,
    required String targetTrxType,
    required List<CategoryModel> categories,
  }) {
    final int? detectedId = result.matchedCategoryId;
    if (detectedId == null ||
        (targetTrxType != 'EXPENSE' && targetTrxType != 'INCOME')) {
      return null;
    }
    final bool exists = categories.any(
      (CategoryModel c) => c.id == detectedId && c.type == targetTrxType,
    );
    return exists ? detectedId : null;
  }
}

class _ReceiptSourceOptionCard extends StatelessWidget {
  const _ReceiptSourceOptionCard({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = AppColors.accent(context);
    return TactileCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 24, color: accent),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
