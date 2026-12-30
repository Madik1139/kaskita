import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../reports/models/monthly_statement_model.dart';
import '../../../reports/presentation/widgets/monthly_statement_sheet.dart';
import '../../data/backup_restore_service.dart';
import '../../providers/settings_provider.dart';

/// Sub-menu terpusat untuk seluruh fitur Ekspor Laporan & e-Statement
/// (Bulanan, Tahunan, Rentang Kustom PDF/CSV, serta CSV seluruh transaksi).
class ExportCenterSubmenuSheet extends ConsumerWidget {
  const ExportCenterSubmenuSheet({
    required this.langCode,
    required this.onRunExport,
    super.key,
  });

  final String langCode;
  final Future<void> Function({
    required String actionKey,
    required String title,
    required Future<bool> Function() onSaveToDevice,
    required Future<void> Function() onShare,
  }) onRunExport;

  static Future<void> show(
    BuildContext context, {
    required String langCode,
    required Future<void> Function({
      required String actionKey,
      required String title,
      required Future<bool> Function() onSaveToDevice,
      required Future<void> Function() onShare,
    }) onRunExport,
  }) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ExportCenterSubmenuSheet(
        langCode: langCode,
        onRunExport: onRunExport,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final Color accent = AppColors.accent(context);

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
                Icon(LucideIcons.fileOutput, size: 19, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.exportSubmenuTitle,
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
            TactileCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  ListTile(
                    key: const Key('export_monthly_statement_tile'),
                    leading: Icon(LucideIcons.fileText, size: 19, color: accent),
                    title: Text(
                      l10n.exportStatementBtn,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      l10n.exportStatementSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 16),
                    onTap: () {
                      final NavigatorState nav = Navigator.of(context);
                      nav.pop();
                      MonthlyStatementSheet.show(
                        nav.context,
                        initialPeriodType: StatementPeriodType.monthly,
                      );
                    },
                  ),
                  const Divider(),
                  ListTile(
                    key: const Key('export_annual_statement_tile'),
                    leading: Icon(
                      LucideIcons.calendarCheck2,
                      size: 19,
                      color: accent,
                    ),
                    title: Text(
                      l10n.exportStatementAnnualTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      l10n.exportStatementAnnualSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 16),
                    onTap: () {
                      final NavigatorState nav = Navigator.of(context);
                      nav.pop();
                      MonthlyStatementSheet.show(
                        nav.context,
                        initialPeriodType: StatementPeriodType.annual,
                      );
                    },
                  ),
                  const Divider(),
                  ListTile(
                    key: const Key('export_custom_statement_tile'),
                    leading: const Icon(LucideIcons.calendarRange, size: 19),
                    title: Text(
                      l10n.exportStatementCustomTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      l10n.exportStatementCustomSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 16),
                    onTap: () {
                      final NavigatorState nav = Navigator.of(context);
                      nav.pop();
                      MonthlyStatementSheet.show(
                        nav.context,
                        initialPeriodType: StatementPeriodType.custom,
                      );
                    },
                  ),
                  const Divider(),
                  ListTile(
                    key: const Key('export_all_csv_tile'),
                    leading: const Icon(LucideIcons.fileSpreadsheet, size: 19),
                    title: Text(l10n.exportAllCsvTitle),
                    subtitle: Text(
                      l10n.exportAllCsvSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 16),
                    onTap: () {
                      final BackupRestoreService backupService =
                          ref.read(backupRestoreServiceProvider);
                      Navigator.of(context).pop();
                      onRunExport(
                        actionKey: 'export_csv',
                        title: l10n.exportAllCsvTitle,
                        onSaveToDevice: () => backupService
                            .saveCsvReportToDevice(languageCode: langCode),
                        onShare: () => backupService
                            .exportAndShareCsvReport(languageCode: langCode),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
