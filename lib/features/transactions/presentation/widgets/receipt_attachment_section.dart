import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../providers/transaction_provider.dart';

/// Baris tombol cepat Suara & Scan Struk di dalam Form Transaksi.
class SmartInputActionBar extends StatelessWidget {
  const SmartInputActionBar({
    required this.onTapVoice,
    required this.onTapReceiptScan,
    super.key,
  });

  final VoidCallback onTapVoice;
  final VoidCallback onTapReceiptScan;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Color accent = AppColors.accent(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: _SmartActionChipButton(
            key: const Key('form_voice_input_btn'),
            icon: LucideIcons.mic,
            label: l10n.voiceInputBtnLabel,
            tooltip: l10n.voiceRecordTooltip,
            accentColor: accent,
            onTap: onTapVoice,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SmartActionChipButton(
            key: const Key('form_receipt_scan_btn'),
            icon: LucideIcons.scanLine,
            label: l10n.receiptScanBtnLabel,
            tooltip: l10n.receiptScanTooltip,
            accentColor: accent,
            onTap: onTapReceiptScan,
          ),
        ),
      ],
    );
  }
}

class _SmartActionChipButton extends StatelessWidget {
  const _SmartActionChipButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.accentColor,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.surface(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border(context), width: 1),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(icon, size: 17, color: accentColor),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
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

/// Kartu pratinjau lampiran foto struk yang tersimpan atau akan disimpan pada transaksi.
class ReceiptAttachmentSection extends ConsumerStatefulWidget {
  const ReceiptAttachmentSection({
    required this.existingReceiptFileName,
    required this.pendingTempImagePath,
    required this.removeExistingReceipt,
    required this.onRemovePhoto,
    required this.onReplacePhoto,
    super.key,
  });

  final String? existingReceiptFileName;
  final String? pendingTempImagePath;
  final bool removeExistingReceipt;
  final VoidCallback onRemovePhoto;
  final VoidCallback onReplacePhoto;

  @override
  ConsumerState<ReceiptAttachmentSection> createState() =>
      _ReceiptAttachmentSectionState();
}

class _ReceiptAttachmentSectionState
    extends ConsumerState<ReceiptAttachmentSection> {
  Future<File?>? _resolvedFuture;
  String? _cachedFileName;

  bool get _hasActivePhoto =>
      (widget.pendingTempImagePath != null &&
          widget.pendingTempImagePath!.isNotEmpty) ||
      (!widget.removeExistingReceipt &&
          widget.existingReceiptFileName != null &&
          widget.existingReceiptFileName!.isNotEmpty);

  void _ensureFuture() {
    final String? fileName = widget.existingReceiptFileName;
    if (fileName == null || fileName.isEmpty) {
      _cachedFileName = null;
      _resolvedFuture = null;
      return;
    }
    if (_cachedFileName != fileName || _resolvedFuture == null) {
      _cachedFileName = fileName;
      _resolvedFuture = ref
          .read(receiptStorageServiceProvider)
          .resolveReceiptFile(fileName);
    }
  }

  @override
  void initState() {
    super.initState();
    _ensureFuture();
  }

  @override
  void didUpdateWidget(covariant ReceiptAttachmentSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existingReceiptFileName != widget.existingReceiptFileName) {
      _ensureFuture();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasActivePhoto) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = context.l10n;
    if (widget.pendingTempImagePath != null &&
        widget.pendingTempImagePath!.isNotEmpty) {
      return _buildCard(context, l10n, File(widget.pendingTempImagePath!));
    }

    _ensureFuture();
    return FutureBuilder<File?>(
      future: _resolvedFuture,
      builder: (BuildContext context, AsyncSnapshot<File?> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const SizedBox(height: 74);
        }
        return _buildCard(context, l10n, snapshot.data);
      },
    );
  }

  Widget _buildCard(
    BuildContext context,
    AppLocalizations l10n,
    File? resolvedFile,
  ) {
    final bool fileExists = resolvedFile != null && resolvedFile.existsSync();
    return TactileCard(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: <Widget>[
          Semantics(
            button: fileExists,
            label: fileExists ? l10n.receiptAttachmentViewTooltip : null,
            excludeSemantics: fileExists,
            child: InkWell(
              onTap: fileExists
                  ? () => ReceiptImageViewerDialog.show(
                        context,
                        file: resolvedFile,
                      )
                  : null,
              borderRadius: BorderRadius.circular(8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 52,
                  height: 52,
                  color: AppColors.surfaceSecondary(context),
                  child: fileExists
                      ? Image.file(resolvedFile, fit: BoxFit.cover)
                      : Icon(
                          LucideIcons.imageOff,
                          size: 20,
                          color: AppColors.textSecondary(context),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.receiptAttachmentSectionTitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  fileExists
                      ? l10n.receiptAttachmentSavedHint
                      : l10n.receiptImageMissingMsg,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (fileExists)
            IconButton(
              tooltip: l10n.receiptAttachmentViewTooltip,
              onPressed: () => ReceiptImageViewerDialog.show(
                context,
                file: resolvedFile,
              ),
              icon: Icon(
                LucideIcons.maximize2,
                size: 17,
                color: AppColors.accent(context),
              ),
            ),
          IconButton(
            tooltip: l10n.receiptAttachmentReplaceBtn,
            onPressed: widget.onReplacePhoto,
            icon: const Icon(LucideIcons.refreshCw, size: 17),
          ),
          IconButton(
            tooltip: l10n.receiptAttachmentRemoveTooltip,
            onPressed: widget.onRemovePhoto,
            icon: Icon(
              LucideIcons.trash2,
              size: 17,
              color: AppColors.negative(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog penampil foto struk layar penuh dengan dukungan cubit-perbesar (InteractiveViewer).
class ReceiptImageViewerDialog extends StatelessWidget {
  const ReceiptImageViewerDialog({
    required this.file,
    super.key,
  });

  final File file;

  static Future<void> show(
    BuildContext context, {
    required File file,
  }) {
    return AppMotion.showSmoothDialog<void>(
      context: context,
      builder: (_) => ReceiptImageViewerDialog(file: file),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.receiptViewerTitle),
        ),
        body: Center(
          child: InteractiveViewer(
            minScale: 0.75,
            maxScale: 4.0,
            child: Image.file(
              file,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.receiptImageMissingMsg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
