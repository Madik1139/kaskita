import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/backup_restore_service.dart';
import '../../providers/settings_provider.dart';
import 'data_import_sheet.dart';

/// Sub-menu terpusat untuk Cadangkan (.ZIP utama, .JSON/.DB lanjutan) dan Pulihkan Data.
class BackupRestoreSubmenuSheet extends ConsumerWidget {
  const BackupRestoreSubmenuSheet({
    required this.onRunExport,
    required this.onRestore,
    super.key,
  });

  final Future<void> Function({
    required String actionKey,
    required String title,
    required Future<bool> Function() onSaveToDevice,
    required Future<void> Function() onShare,
  }) onRunExport;
  final Future<void> Function() onRestore;

  static Future<void> show(
    BuildContext context, {
    required Future<void> Function({
      required String actionKey,
      required String title,
      required Future<bool> Function() onSaveToDevice,
      required Future<void> Function() onShare,
    }) onRunExport,
    required Future<void> Function() onRestore,
  }) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BackupRestoreSubmenuSheet(
        onRunExport: onRunExport,
        onRestore: onRestore,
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
                Icon(LucideIcons.archive, size: 19, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.backupSubmenuTitle,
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
              borderColor: accent.withValues(alpha: 0.45),
              child: ListTile(
                key: const Key('backup_zip_tile'),
                leading: Icon(LucideIcons.archive, size: 20, color: accent),
                title: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      l10n.exportBackupZipBtn,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        l10n.backupRecommendedBadge,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  l10n.exportBackupZipSubtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                trailing: const Icon(LucideIcons.chevronRight, size: 16),
                onTap: () {
                  final BackupRestoreService backupService =
                      ref.read(backupRestoreServiceProvider);
                  Navigator.of(context).pop();
                  onRunExport(
                    actionKey: 'export_zip',
                    title: l10n.exportBackupZipBtn,
                    onSaveToDevice: backupService.saveZipBackupToDevice,
                    onShare: backupService.exportAndShareZipBackup,
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.backupAdvancedFormatsTitle,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 6),
            TactileCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  ListTile(
                    key: const Key('backup_json_tile'),
                    leading: const Icon(LucideIcons.fileJson, size: 19),
                    title: Text(l10n.exportBackupJsonBtn),
                    subtitle: Text(
                      l10n.backupJsonSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 16),
                    onTap: () {
                      final BackupRestoreService backupService =
                          ref.read(backupRestoreServiceProvider);
                      Navigator.of(context).pop();
                      onRunExport(
                        actionKey: 'export_json',
                        title: l10n.exportBackupJsonBtn,
                        onSaveToDevice: backupService.saveJsonBackupToDevice,
                        onShare: backupService.exportAndShareJsonBackup,
                      );
                    },
                  ),
                  const Divider(),
                  ListTile(
                    key: const Key('backup_db_tile'),
                    leading: const Icon(LucideIcons.databaseBackup, size: 19),
                    title: Text(l10n.exportBackupDbBtn),
                    subtitle: Text(
                      l10n.backupDbSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 16),
                    onTap: () {
                      final BackupRestoreService backupService =
                          ref.read(backupRestoreServiceProvider);
                      Navigator.of(context).pop();
                      onRunExport(
                        actionKey: 'export_db',
                        title: l10n.exportBackupDbBtn,
                        onSaveToDevice: backupService.saveDbBackupToDevice,
                        onShare: backupService.exportAndShareDbBackup,
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.backupRestoreSectionTitle,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 6),
            TactileCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  ListTile(
                    key: const Key('backup_restore_tile'),
                    leading: Icon(
                      LucideIcons.folderUp,
                      size: 19,
                      color: AppColors.mutation(context),
                    ),
                    title: Text(
                      l10n.restoreBackupBtn,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      l10n.backupRestoreSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 16),
                    onTap: () {
                      Navigator.of(context).pop();
                      onRestore();
                    },
                  ),
                  const Divider(),
                  ListTile(
                    key: const Key('backup_import_spreadsheet_tile'),
                    leading: Icon(
                      LucideIcons.fileSpreadsheet,
                      size: 19,
                      color: accent,
                    ),
                    title: Text(
                      l10n.importDataMenuTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      l10n.importDataMenuSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 16),
                    onTap: () {
                      final NavigatorState nav = Navigator.of(context);
                      nav.pop();
                      DataImportSheet.show(nav.context);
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
