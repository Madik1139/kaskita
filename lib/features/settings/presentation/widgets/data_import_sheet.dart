import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/providers/ledger_overview_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../reports/providers/report_provider.dart';
import '../../../transactions/providers/transaction_provider.dart';
import '../../../wallets/providers/category_provider.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../data/data_import_service.dart';

/// Modal Bottom Sheet untuk memilih, mempratinjau, & mengimpor file CSV / Excel
/// (termasuk format ekspor Money Manager & KasKita CSV).
class DataImportSheet extends ConsumerStatefulWidget {
  const DataImportSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const DataImportSheet(),
    );
  }

  @override
  ConsumerState<DataImportSheet> createState() => _DataImportSheetState();
}

class _DataImportSheetState extends ConsumerState<DataImportSheet> {
  final DataImportService _service =
      DataImportService(DatabaseHelper.instance);
  ImportPreviewResult? _preview;
  bool _isBusy = false;
  String? _errorText;

  Future<void> _pickFile() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    final AppLocalizations l10n = context.l10n;
    try {
      final ImportPreviewResult? parsed = await _service.pickAndParseFile();
      if (!mounted) return;
      if (parsed == null) {
        setState(() => _isBusy = false);
        return;
      }
      if (parsed.drafts.isEmpty) {
        setState(() {
          _preview = null;
          _errorText = l10n.importNoValidRowsErr;
          _isBusy = false;
        });
        return;
      }
      setState(() {
        _preview = parsed;
        _isBusy = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorText = l10n.importUnsupportedFileErr;
          _isBusy = false;
        });
      }
    }
  }

  Future<void> _confirmImport() async {
    final ImportPreviewResult? preview = _preview;
    if (preview == null || preview.drafts.isEmpty || _isBusy) return;
    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    final AppLocalizations l10n = context.l10n;
    try {
      final int imported = await _service.commitImport(preview.drafts);
      await ref.read(walletsProvider.notifier).refresh();
      await ref.read(categoriesProvider.notifier).refresh();
      await ref.read(transactionsProvider.notifier).refresh();
      await ref.read(ledgerOverviewProvider.notifier).refreshOverview();
      ref.invalidate(reportsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.importSuccessMsg(imported))),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorText = l10n.importUnsupportedFileErr;
          _isBusy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final Color accent = AppColors.accent(context);
    final ImportPreviewResult? preview = _preview;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
                Icon(LucideIcons.fileSpreadsheet, size: 19, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.importSheetTitle,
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
            Text(
              l10n.importSheetSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('import_pick_file_btn'),
              onPressed: _isBusy ? null : _pickFile,
              icon: _isBusy
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.folderOpen, size: 16),
              label: Text(l10n.importPickFileBtn),
            ),
            if (_errorText != null) ...<Widget>[
              const SizedBox(height: 10),
              TactileCard(
                backgroundColor: AppColors.negativeBg(context),
                borderColor: AppColors.negative(context),
                padding: const EdgeInsets.all(10),
                child: Text(
                  _errorText!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.negative(context),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
            if (preview != null) ...<Widget>[
              const SizedBox(height: 12),
              TactileCard(
                backgroundColor: AppColors.surfaceSecondary(context),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      preview.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${l10n.importDetectedFormatLabel}: ${preview.detectedFormat}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      '${l10n.importValidRowsLabel}: ${preview.drafts.length}  •  ${l10n.importSkippedRowsLabel}: ${preview.skippedRows}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary(context),
                          ),
                    ),
                    if (preview.newWalletNames.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        l10n.importNewWalletsLabel(
                          preview.newWalletNames.join(', '),
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    if (preview.newCategoryNames.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        l10n.importNewCategoriesLabel(
                          preview.newCategoryNames.join(', '),
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.importPreviewLabel,
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 6),
              TactileCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    for (int i = 0;
                        i < preview.drafts.length && i < 3;
                        i++) ...<Widget>[
                      if (i > 0) const Divider(),
                      ListTile(
                        dense: true,
                        title: Text(
                          preview.drafts[i].note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${DateFormatter.mediumDate(preview.drafts[i].date, localeCode: langCode)} • ${preview.drafts[i].walletName}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        trailing: TabularCurrencyText(
                          amount: preview.drafts[i].amount,
                          fontSize: 12.5,
                          semanticType: switch (preview.drafts[i].trxType) {
                            'INCOME' => CurrencySemanticType.positive,
                            'EXPENSE' => CurrencySemanticType.negative,
                            _ => CurrencySemanticType.mutation,
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('import_confirm_btn'),
                onPressed: _isBusy ? null : _confirmImport,
                icon: const Icon(LucideIcons.download, size: 16),
                label: Text(l10n.importConfirmBtn(preview.drafts.length)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
