import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/models/settings_models.dart';
import '../../../settings/providers/ai_config_provider.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../domain/receipt_ocr_parser.dart';
import '../../models/smart_input_result.dart';
import '../../models/transaction_model.dart';
import '../../providers/smart_input_provider.dart';
import 'receipt_attachment_section.dart';

/// Modal Bottom Sheet pratinjau hasil Scan Struk (Gemini AI Hybrid / OCR on-device)
/// dengan toggle "Simpan foto struk" yang default-nya NONAKTIF (`false`).
class ReceiptScanPreviewSheet extends ConsumerStatefulWidget {
  const ReceiptScanPreviewSheet({
    required this.imagePath,
    required this.wallets,
    required this.categories,
    required this.contacts,
    this.initialSavePhoto = false,
    super.key,
  });

  final String imagePath;
  final List<WalletModel> wallets;
  final List<CategoryModel> categories;
  final List<ContactOptionModel> contacts;
  final bool initialSavePhoto;

  static Future<SmartInputResult?> show(
    BuildContext context, {
    required String imagePath,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required List<ContactOptionModel> contacts,
    bool initialSavePhoto = false,
  }) {
    return AppMotion.showSmoothBottomSheet<SmartInputResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ReceiptScanPreviewSheet(
        imagePath: imagePath,
        wallets: wallets,
        categories: categories,
        contacts: contacts,
        initialSavePhoto: initialSavePhoto,
      ),
    );
  }

  @override
  ConsumerState<ReceiptScanPreviewSheet> createState() =>
      _ReceiptScanPreviewSheetState();
}

class _ReceiptScanPreviewSheetState
    extends ConsumerState<ReceiptScanPreviewSheet> {
  bool _isScanning = true;
  bool _usingAiMode = false;
  late bool _savePhoto;
  bool _showRawText = false;
  SmartInputResult _parsed = const SmartInputResult();
  String? _fallbackNotice;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _savePhoto = widget.initialSavePhoto;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _runScan();
    });
  }

  Future<void> _runScan() async {
    AiConfigModel? aiConfig = ref.read(aiConfigProvider).valueOrNull;
    if (aiConfig == null) {
      try {
        aiConfig = await ref.read(aiConfigProvider.future);
      } catch (_) {
        aiConfig = null;
      }
    }
    final String? apiKey = (aiConfig != null && aiConfig.isActive)
        ? await ref.read(aiConfigServiceProvider).getApiKey()
        : null;
    if (!mounted) return;
    final bool tryAi = apiKey != null && apiKey.isNotEmpty;
    final String langCode = context.currentLanguageCode;
    final AppLocalizations l10n = context.l10n;

    setState(() {
      _isScanning = true;
      _usingAiMode = tryAi;
      _fallbackNotice = null;
      _errorMessage = null;
    });

    if (tryAi) {
      try {
        final SmartInputResult aiResult = await ref
            .read(geminiTransactionAiServiceProvider)
            .parseReceiptImage(
              apiKey: apiKey,
              model: aiConfig!.model,
              imagePath: widget.imagePath,
              wallets: widget.wallets,
              categories: widget.categories,
              contacts: widget.contacts,
              referenceDate: DateTime.now(),
              savePhoto: _savePhoto,
              languageCode: langCode,
            );
        if (!mounted) return;
        setState(() {
          _parsed = aiResult;
          _isScanning = false;
        });
        return;
      } catch (error) {
        if (!mounted) return;
        final String notice = (error is AppException &&
                (error.code == AppErrorCode.aiApiKeyInvalid ||
                    error.code == AppErrorCode.aiRateLimited))
            ? error.toLocalizedMessage(l10n)
            : l10n.aiFallbackOfflineNotice;
        setState(() {
          _usingAiMode = false;
          _fallbackNotice = notice;
        });
      }
    }

    try {
      final String rawText = await ref
          .read(receiptOcrServiceProvider)
          .recognizeTextFromFile(widget.imagePath);
      if (!mounted) return;
      final SmartInputResult parsed = ReceiptOcrParser.parse(
        rawText,
        categories: widget.categories,
        tempImagePath: widget.imagePath,
        savePhoto: _savePhoto,
      );
      setState(() {
        _parsed = parsed;
        _isScanning = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _parsed = SmartInputResult(
          trxType: 'EXPENSE',
          tempImagePath: widget.imagePath,
          savePhoto: _savePhoto,
        );
        _errorMessage = AppException.resolveError(error, l10n);
      });
    }
  }

  String? _resolveCategoryName(AppLocalizations l10n, int? categoryId) {
    if (categoryId == null) return null;
    for (final CategoryModel cat in widget.categories) {
      if (cat.id == categoryId) {
        return LocalizationHelper.localizeCategoryName(cat.name, l10n);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final File imageFile = File(widget.imagePath);
    final String? categoryName =
        _resolveCategoryName(l10n, _parsed.matchedCategoryId);

    final bool canRetryScan = !_isScanning &&
        (_errorMessage != null ||
            _fallbackNotice != null ||
            _parsed.amount == null ||
            _parsed.amount! <= 0);
    final CurrencySemanticType amountSemantic = switch (_parsed.trxType) {
      'INCOME' => CurrencySemanticType.positive,
      'EXPENSE' => CurrencySemanticType.negative,
      _ => CurrencySemanticType.mutation,
    };

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        l10n.receiptScanPreviewTitle,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: (_parsed.parsedByAi || _usingAiMode)
                          ? l10n.aiStatusBadgeActive
                          : l10n.aiStatusBadgeOffline,
                      variant: (_parsed.parsedByAi || _usingAiMode)
                          ? BadgeVariant.positive
                          : BadgeVariant.neutral,
                      compact: true,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(LucideIcons.x, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TactileCard(
            padding: const EdgeInsets.all(10),
            backgroundColor: AppColors.surfaceSecondary(context),
            child: Row(
              children: <Widget>[
                Semantics(
                  button: true,
                  label: l10n.receiptAttachmentViewTooltip,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => ReceiptImageViewerDialog.show(
                      context,
                      file: imageFile,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 68,
                        height: 86,
                        child: Image.file(
                          imageFile,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Center(
                            child: Icon(
                              LucideIcons.imageOff,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _isScanning
                      ? Row(
                          children: <Widget>[
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _usingAiMode
                                    ? l10n.aiAnalyzingStatus
                                    : l10n.receiptScanningStatus,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (_parsed.amount != null && _parsed.amount! > 0)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: TabularCurrencyText(
                                  amount: _parsed.amount!,
                                  fontSize: 22,
                                  semanticType: amountSemantic,
                                ),
                              )
                            else
                              Text(
                                l10n.receiptNoAmountDetected,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            if (_parsed.note != null &&
                                _parsed.note!.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 4),
                              Text(
                                _parsed.note!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: <Widget>[
                                if (categoryName != null)
                                  StatusBadge(label: categoryName, compact: true),
                                if (_parsed.trxDate != null)
                                  StatusBadge(
                                    label: DateFormatter.mediumDate(
                                      _parsed.trxDate!,
                                      localeCode: langCode,
                                    ),
                                    compact: true,
                                  ),
                              ],
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          if (_fallbackNotice != null) ...<Widget>[
            const SizedBox(height: 8),
            TactileCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              backgroundColor: AppColors.warningBg(context),
              borderColor: AppColors.warning(context).withValues(alpha: 0.45),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      LucideIcons.info,
                      size: 14,
                      color: AppColors.warning(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _fallbackNotice!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textPrimary(context),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_errorMessage != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.negative(context),
                  ),
            ),
          ],
          const SizedBox(height: 10),
          TactileCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              key: const Key('save_receipt_photo_switch'),
              secondary: Icon(
                LucideIcons.imagePlus,
                size: 20,
                color: _savePhoto
                    ? AppColors.accent(context)
                    : AppColors.textSecondary(context),
              ),
              title: Text(
                l10n.saveReceiptPhotoToggleTitle,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                l10n.saveReceiptPhotoToggleSubtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              value: _savePhoto,
              onChanged: _isScanning
                  ? null
                  : (bool val) => setState(() => _savePhoto = val),
            ),
          ),
          if (!_isScanning && _parsed.rawText.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Semantics(
              button: true,
              expanded: _showRawText,
              child: InkWell(
                onTap: () => setState(() => _showRawText = !_showRawText),
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          _showRawText
                              ? LucideIcons.chevronUp
                              : LucideIcons.chevronDown,
                          size: 15,
                          color: AppColors.textSecondary(context),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.receiptRawTextToggle,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_showRawText)
              TactileCard(
                backgroundColor: AppColors.surfaceSecondary(context),
                padding: const EdgeInsets.all(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 130),
                  child: SingleChildScrollView(
                    child: Text(
                      _parsed.rawText,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 14),
          if (canRetryScan) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      l10n.cancel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('receipt_retry_btn'),
                    onPressed: _runScan,
                    icon: const Icon(LucideIcons.rotateCcw, size: 15),
                    label: Text(
                      l10n.rescanReceiptBtn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              key: const Key('receipt_apply_btn'),
              onPressed: _isScanning
                  ? null
                  : () => Navigator.of(context).pop(
                        _parsed.copyWith(
                          tempImagePath: widget.imagePath,
                          savePhoto: _savePhoto,
                        ),
                      ),
              icon: const Icon(LucideIcons.check, size: 16),
              label: Text(
                l10n.applyToFormBtn,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ] else
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      l10n.cancel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    key: const Key('receipt_apply_btn'),
                    onPressed: _isScanning
                        ? null
                        : () => Navigator.of(context).pop(
                              _parsed.copyWith(
                                tempImagePath: widget.imagePath,
                                savePhoto: _savePhoto,
                              ),
                            ),
                    icon: const Icon(LucideIcons.check, size: 16),
                    label: Text(
                      l10n.applyToFormBtn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
      ),
    );
  }
}
