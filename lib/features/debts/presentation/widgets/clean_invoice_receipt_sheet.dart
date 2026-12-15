import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/debt_models.dart';

/// Modal Bottom Sheet untuk Pratinjau & Bagikan Struk Tagihan Bersih (Clean Invoice Receipt PNG).
class CleanInvoiceReceiptSheet extends StatefulWidget {
  const CleanInvoiceReceiptSheet({
    required this.detail,
    super.key,
  });

  final ContactDetailStateModel detail;

  static Future<void> show(
    BuildContext context, {
    required ContactDetailStateModel detail,
  }) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CleanInvoiceReceiptSheet(detail: detail),
    );
  }

  @override
  State<CleanInvoiceReceiptSheet> createState() =>
      _CleanInvoiceReceiptSheetState();
}

class _CleanInvoiceReceiptSheetState extends State<CleanInvoiceReceiptSheet> {
  final GlobalKey _receiptBoundaryKey = GlobalKey();
  bool _isSharing = false;
  String? _errorText;

  Future<void> _captureAndSharePng() async {
    if (_isSharing) {
      return;
    }
    setState(() {
      _isSharing = true;
      _errorText = null;
    });
    final String shareCaption = context.l10n.invoiceShareCaption(
      widget.detail.contact.name,
      CurrencyFormatter.format(widget.detail.contact.netBalance.abs()),
    );
    ui.Image? image;
    try {
      final RenderRepaintBoundary? boundary = _receiptBoundaryKey.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        return;
      }
      final double rawHeight = boundary.size.height;
      final double safePixelRatio = rawHeight > 0
          ? (3800.0 / rawHeight).clamp(1.0, 3.0)
          : 2.5;
      image = await boundary.toImage(pixelRatio: safePixelRatio);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        return;
      }
      final Uint8List pngBytes = byteData.buffer.asUint8List();
      final Directory tempDir = await getTemporaryDirectory();
      final String safeName = widget.detail.contact.name
          .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')
          .toLowerCase();
      final File file =
          File(p.join(tempDir.path, 'struk_kaskita_$safeName.png'));
      await file.writeAsBytes(pngBytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path)],
          text: shareCaption,
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(
          () => _errorText = AppException.resolveError(error, context.l10n),
        );
      }
    } finally {
      image?.dispose();
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  String _buildPlainTextSummary(AppLocalizations l10n) {
    final ContactSummaryModel c = widget.detail.contact;
    final String status = c.netBalance > 0
        ? l10n.contactStatusTheyOwe
        : c.netBalance < 0
            ? l10n.contactStatusIOwe
            : l10n.contactStatusSettled;
    final StringBuffer sb = StringBuffer()
      ..writeln('${l10n.invoiceHeaderTitle} — ${c.name}')
      ..writeln('${l10n.invoiceStatusLabel}: $status')
      ..writeln(
        '${l10n.invoiceRemainingTotal}: ${CurrencyFormatter.format(c.netBalance.abs())}',
      );
    if (widget.detail.activeDebts.isNotEmpty) {
      sb.writeln('');
      sb.writeln(l10n.activeDebtsSectionTitle);
      for (final DebtItemModel item in widget.detail.activeDebts) {
        final String tag = item.debtType == 'RECEIVABLE'
            ? l10n.modeReceivable
            : l10n.modePayable;
        sb.writeln(
          '- [$tag] ${item.note}: ${CurrencyFormatter.format(item.remainingAmount)}',
        );
      }
    }
    sb.writeln('');
    sb.write(l10n.appTitle);
    return sb.toString();
  }

  Future<void> _copySummaryText() async {
    final AppLocalizations l10n = context.l10n;
    await Clipboard.setData(ClipboardData(text: _buildPlainTextSummary(l10n)));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.invoiceTextCopiedMsg)),
      );
    }
  }

  Future<void> _sendViaWhatsApp() async {
    final AppLocalizations l10n = context.l10n;
    final String summary = _buildPlainTextSummary(l10n);
    final String rawDigits =
        widget.detail.contact.phoneNote.replaceAll(RegExp(r'[^0-9]'), '');
    String phone = '';
    if (rawDigits.length >= 8) {
      phone = rawDigits.startsWith('0')
          ? '62${rawDigits.substring(1)}'
          : rawDigits;
    }
    final Uri uri = Uri.parse(
      phone.isNotEmpty
          ? 'https://wa.me/$phone?text=${Uri.encodeComponent(summary)}'
          : 'https://wa.me/?text=${Uri.encodeComponent(summary)}',
    );
    try {
      final bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        setState(() => _errorText = l10n.whatsappLaunchFailedMsg);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorText = l10n.whatsappLaunchFailedMsg);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.shareInvoiceBtn,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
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
          Flexible(
            child: SingleChildScrollView(
              child: RepaintBoundary(
                key: _receiptBoundaryKey,
                child: CleanInvoiceReceiptCard(
                  detail: widget.detail,
                  l10n: l10n,
                  langCode: langCode,
                ),
              ),
            ),
          ),
          if (_errorText != null) ...<Widget>[
            const SizedBox(height: 10),
            Semantics(
              container: true,
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.negativeBg(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.negative(context)),
                ),
                child: Text(
                  _errorText!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.negative(context),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _copySummaryText,
                  icon: const Icon(LucideIcons.copy, size: 15),
                  label: Text(l10n.copySummaryTextBtn),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _sendViaWhatsApp,
                  icon: const Icon(LucideIcons.messageCircle, size: 15),
                  label: Text(l10n.sendWhatsAppBtn),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _isSharing ? null : _captureAndSharePng,
            icon: _isSharing
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LucideIcons.share2, size: 16),
            label: Text(l10n.shareInvoiceActionBtn),
          ),
        ],
      ),
      ),
    );
  }
}

/// Widget Struk Tagihan Bersih (selalu dirender dengan tema kertas terang `#F7F6F2`
/// dan tinta gelap `#141518` sesuai spesifikasi desain Bagian 4.3).
class CleanInvoiceReceiptCard extends StatelessWidget {
  const CleanInvoiceReceiptCard({
    required this.detail,
    required this.l10n,
    required this.langCode,
    super.key,
  });

  final ContactDetailStateModel detail;
  final AppLocalizations l10n;
  final String langCode;

  @override
  Widget build(BuildContext context) {
    final ContactSummaryModel contact = detail.contact;
    final String statusText = contact.netBalance > 0
        ? l10n.contactStatusTheyOwe
        : contact.netBalance < 0
            ? l10n.contactStatusIOwe
            : l10n.contactStatusSettled;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.lightBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.lightBorder, width: 1.5),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(
          fontFamily: AppTheme.fontFamilyName,
          color: AppColors.lightTextPrimary,
          fontSize: 12,
          height: 1.4,
          fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.invoiceHeaderTitle,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: AppColors.lightAccentPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              l10n.invoicePrintedDate(
                '${DateFormatter.mediumDate(DateTime.now(), localeCode: langCode)}, ${DateFormatter.time24(DateTime.now())}',
              ),
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.lightTextSecondary,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(color: AppColors.lightBorder, height: 1),
            ),
            _buildKeyValRow(l10n.invoiceContactName, contact.name.toUpperCase()),
            const SizedBox(height: 4),
            _buildKeyValRow(l10n.invoiceStatusLabel, statusText),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.lightSurface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.lightBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      l10n.invoiceRemainingTotal,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.lightTextSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        CurrencyFormatter.format(contact.netBalance.abs()),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: contact.netBalance > 0
                              ? AppColors.lightPositive
                              : contact.netBalance < 0
                                  ? AppColors.lightNegative
                                  : AppColors.lightTextPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(color: AppColors.lightBorder, height: 1),
            ),
            Text(
              l10n.invoiceUnpaidListTitle,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 6),
            if (detail.activeDebts.isEmpty)
              Text(l10n.noActiveDebtsText)
            else ...<Widget>[
              for (final DebtItemModel item in detail.activeDebts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '• [${item.debtType == 'RECEIVABLE' ? l10n.modeReceivable : l10n.modePayable}] ${_formatPaymentDate(item.createdAt)} - ${item.note}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '  ${l10n.initialAndRemainingLabel(CurrencyFormatter.format(item.principalAmount), CurrencyFormatter.format(item.remainingAmount))}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (detail.paymentHistory.isNotEmpty) ...<Widget>[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(color: AppColors.lightBorder, height: 1),
              ),
              Text(
                l10n.invoiceRecentPaymentsTitle,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 4),
              for (final DebtPaymentModel pay
                  in detail.paymentHistory.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    '✓ ${_formatPaymentDate(pay.paymentDate)} - ${pay.note} (-${CurrencyFormatter.format(pay.amountPaid)})',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.lightPositive,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (detail.paymentHistory.length > 3)
                Text(
                  l10n.morePaymentsCountLabel(detail.paymentHistory.length - 3),
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.lightTextSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(color: AppColors.lightBorder, height: 1),
            ),
            Text(
              l10n.invoiceFooterText,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.lightTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPaymentDate(String rawDate) {
    final DateTime? parsed = DateTime.tryParse(rawDate);
    if (parsed == null) {
      return rawDate;
    }
    return DateFormatter.mediumDate(parsed, localeCode: langCode);
  }

  Widget _buildKeyValRow(String key, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          key,
          style: const TextStyle(color: AppColors.lightTextSecondary),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
