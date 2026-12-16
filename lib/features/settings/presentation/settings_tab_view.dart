import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/providers/app_preferences_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_motion.dart';
import '../../../core/utils/localization_helper.dart';
import '../../../core/widgets/export_destination_sheet.dart';
import '../../../core/widgets/tactile_card.dart';
import '../../../l10n/app_localizations.dart';
import '../../reports/presentation/widgets/monthly_statement_sheet.dart';
import '../models/settings_models.dart';
import '../providers/ai_config_provider.dart';
import '../providers/settings_provider.dart';
import 'widgets/ai_settings_card.dart';
import 'widgets/pin_lock_and_setup_views.dart';
import 'widgets/security_and_reminders_card.dart';
import 'widgets/settings_preferences_cards.dart';

/// Tampilan Tab 4 (Pengaturan):
/// - Preferensi Bahasa & Tema
/// - Manajemen Dompet & Kategori
/// - Keamanan Aplikasi (PIN 6 Digit / Biometrik) & Pengingat Jatuh Tempo
/// - Cadangkan / Pulihkan Data, Ekspor CSV, & Reset Data (Rp0)
/// - Cek Pembaruan Aplikasi OTA via GitHub Releases
class SettingsTabView extends ConsumerStatefulWidget {
  const SettingsTabView({super.key});

  @override
  ConsumerState<SettingsTabView> createState() => _SettingsTabViewState();
}

class _SettingsTabViewState extends ConsumerState<SettingsTabView> {
  String? _busyAction;

  bool get _isBusy => _busyAction != null;

  Widget _buildTrailingFor(String actionKey, IconData idleIcon, {Color? color}) {
    if (_busyAction == actionKey) {
      return SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          semanticsLabel: context.l10n.loadingDataSemantics,
        ),
      );
    }
    return Icon(idleIcon, size: 16, color: color);
  }

  Future<void> _runWithFeedback(
    String actionKey,
    Future<void> Function() action,
  ) async {
    if (_isBusy) {
      return;
    }
    setState(() => _busyAction = actionKey);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(AppException.resolveError(error, context.l10n)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busyAction = null);
      }
    }
  }

  Future<void> _runExportWithDestination({
    required String actionKey,
    required String title,
    required Future<bool> Function() onSaveToDevice,
    required Future<void> Function() onShare,
  }) async {
    if (_isBusy) {
      return;
    }
    final ExportDestination? destination = await ExportDestinationSheet.show(
      context,
      title: title,
    );
    if (destination == null || !mounted) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    await _runWithFeedback(actionKey, () async {
      if (destination == ExportDestination.saveToDevice) {
        final bool saved = await onSaveToDevice();
        if (saved && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.fileSavedToDeviceMsg)),
          );
        }
      } else {
        await onShare();
      }
    });
  }

  Future<bool> _verifyPinIfLockEnabled() async {
    final bool lockEnabled =
        ref.read(settingsProvider).valueOrNull?.appLockEnabled ?? false;
    if (!lockEnabled) {
      return true;
    }
    final bool? verified = await PinVerifySheet.show(context);
    return verified == true && mounted;
  }

  Future<void> _confirmAndRestoreBackup() async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await AppMotion.showSmoothDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.restoreBackupConfirmTitle),
        content: Text(l10n.restoreBackupConfirmSubtitle),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.negative(ctx),
              foregroundColor: AppColors.onNegative(ctx),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.restoreBackupConfirmBtn),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    if (!await _verifyPinIfLockEnabled()) {
      return;
    }
    await _runWithFeedback('restore', () async {
      final bool restored = await ref
          .read(settingsProvider.notifier)
          .restoreFromBackupFile();
      if (restored && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.backupRestoredMsg)),
        );
      }
    });
  }

  Future<void> _confirmAndResetAllData() async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await AppMotion.showSmoothDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.resetDataConfirmTitle),
        content: Text(l10n.resetDataConfirmSubtitle),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.negative(ctx),
              foregroundColor: AppColors.onNegative(ctx),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.resetDataConfirmBtn),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }
    if (!await _verifyPinIfLockEnabled()) {
      return;
    }
    await _runWithFeedback('reset', () async {
      await ref.read(settingsProvider.notifier).resetAllFinancialData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.resetDataSuccessMsg)),
        );
      }
    });
  }

  Future<void> _checkOtaUpdates() async {
    if (_isBusy) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.checkingUpdateMsg)),
    );

    OtaReleaseCheckResult? result;
    await _runWithFeedback('ota', () async {
      result = await ref.read(otaUpdateServiceProvider).checkLatestRelease();
    });
    if (!mounted || result == null) {
      return;
    }

    final OtaReleaseCheckResult release = result!;
    messenger.hideCurrentSnackBar();
    if (!release.hasUpdate) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.alreadyLatestVersionMsg(release.currentVersion)),
        ),
      );
      return;
    }

    final bool? shouldDownload = await AppMotion.showSmoothDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.updateAvailableTitle(release.latestVersion)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${release.currentVersion} -> ${release.latestVersion}',
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent(ctx),
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
              ),
              if (release.releaseNotes.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(release.releaseNotes),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.close),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(LucideIcons.download, size: 16),
            label: Text(l10n.downloadUpdateBtn),
          ),
        ],
      ),
    );

    if (shouldDownload != true || !mounted) {
      return;
    }
    await _runWithFeedback('ota', () async {
      await ref.read(otaUpdateServiceProvider).openReleaseUrl(
            release.downloadUrl ?? release.releaseUrl,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = ref.watch(appLocaleProvider).languageCode;
    final AsyncValue<AppSecurityConfigModel> settingsAsync =
        ref.watch(settingsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(settingsProvider.notifier).refresh();
        await ref.read(aiConfigProvider.notifier).refresh();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: <Widget>[
          _buildSectionHeader(context, l10n.preferencesSectionTitle),
          const SizedBox(height: 8),
          const PreferencesSettingsCard(),
          const SizedBox(height: 18),
          _buildSectionHeader(context, l10n.ledgerManagementSectionTitle),
          const SizedBox(height: 8),
          const LedgerManagementSettingsCard(),
          const SizedBox(height: 18),
          _buildSectionHeader(context, l10n.aiSectionTitle),
          const SizedBox(height: 8),
          const AiSettingsCard(),
          const SizedBox(height: 18),
          _buildSectionHeader(context, l10n.securitySectionTitle),
          const SizedBox(height: 8),
          settingsAsync.when(
            loading: () => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: l10n.loadingDataSemantics,
                ),
              ),
            ),
            error: (Object err, StackTrace _) => TactileCard(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(AppException.resolveError(err, l10n)),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () =>
                        ref.read(settingsProvider.notifier).refresh(),
                    child: Text(l10n.tryAgainBtn),
                  ),
                ],
              ),
            ),
            data: (AppSecurityConfigModel config) => SecurityAndRemindersCard(
              config: config,
              isBusy: _isBusy,
              langCode: langCode,
              runWithFeedback: _runWithFeedback,
            ),
          ),
          const SizedBox(height: 18),
          _buildSectionHeader(context, l10n.dataBackupSectionTitle),
          const SizedBox(height: 8),
          TactileCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                ListTile(
                  enabled: !_isBusy || _busyAction == 'export_zip',
                  leading: Icon(
                    LucideIcons.archive,
                    size: 19,
                    color: AppColors.accent(context),
                  ),
                  title: Text(
                    l10n.exportBackupZipBtn,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.exportBackupZipSubtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing:
                      _buildTrailingFor('export_zip', LucideIcons.chevronRight),
                  onTap: () => _runExportWithDestination(
                    actionKey: 'export_zip',
                    title: l10n.exportBackupZipBtn,
                    onSaveToDevice: () => ref
                        .read(backupRestoreServiceProvider)
                        .saveZipBackupToDevice(),
                    onShare: () => ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareZipBackup(),
                  ),
                ),
                const Divider(),
                ListTile(
                  enabled: !_isBusy || _busyAction == 'export_json',
                  leading: const Icon(LucideIcons.fileJson, size: 19),
                  title: Text(l10n.exportBackupJsonBtn),
                  trailing: _buildTrailingFor(
                    'export_json',
                    LucideIcons.chevronRight,
                  ),
                  onTap: () => _runExportWithDestination(
                    actionKey: 'export_json',
                    title: l10n.exportBackupJsonBtn,
                    onSaveToDevice: () => ref
                        .read(backupRestoreServiceProvider)
                        .saveJsonBackupToDevice(),
                    onShare: () => ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareJsonBackup(),
                  ),
                ),
                const Divider(),
                ListTile(
                  enabled: !_isBusy || _busyAction == 'export_db',
                  leading: const Icon(LucideIcons.databaseBackup, size: 19),
                  title: Text(l10n.exportBackupDbBtn),
                  trailing:
                      _buildTrailingFor('export_db', LucideIcons.chevronRight),
                  onTap: () => _runExportWithDestination(
                    actionKey: 'export_db',
                    title: l10n.exportBackupDbBtn,
                    onSaveToDevice: () => ref
                        .read(backupRestoreServiceProvider)
                        .saveDbBackupToDevice(),
                    onShare: () => ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareDbBackup(),
                  ),
                ),
                const Divider(),
                ListTile(
                  key: const Key('settings_export_statement_tile'),
                  enabled: !_isBusy,
                  leading: Icon(
                    LucideIcons.fileText,
                    size: 19,
                    color: AppColors.accent(context),
                  ),
                  title: Text(
                    l10n.exportStatementBtn,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.exportStatementSubtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: const Icon(LucideIcons.chevronRight, size: 16),
                  onTap: () => MonthlyStatementSheet.show(context),
                ),
                const Divider(),
                ListTile(
                  enabled: !_isBusy || _busyAction == 'export_csv',
                  leading: const Icon(LucideIcons.fileSpreadsheet, size: 19),
                  title: Text(l10n.exportCsvBtn),
                  trailing:
                      _buildTrailingFor('export_csv', LucideIcons.chevronRight),
                  onTap: () => _runExportWithDestination(
                    actionKey: 'export_csv',
                    title: l10n.exportCsvBtn,
                    onSaveToDevice: () => ref
                        .read(backupRestoreServiceProvider)
                        .saveCsvReportToDevice(languageCode: langCode),
                    onShare: () => ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareCsvReport(languageCode: langCode),
                  ),
                ),
                const Divider(),
                ListTile(
                  enabled: !_isBusy || _busyAction == 'restore',
                  leading: Icon(
                    LucideIcons.folderUp,
                    size: 19,
                    color: AppColors.mutation(context),
                  ),
                  title: Text(
                    l10n.restoreBackupBtn,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing:
                      _buildTrailingFor('restore', LucideIcons.chevronRight),
                  onTap: () => _confirmAndRestoreBackup(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TactileCard(
            padding: EdgeInsets.zero,
            borderColor: AppColors.negative(context).withValues(alpha: 0.45),
            child: ListTile(
              enabled: !_isBusy || _busyAction == 'reset',
              leading: Icon(
                LucideIcons.rotateCcw,
                size: 19,
                color: AppColors.negative(context),
              ),
              title: Text(
                l10n.resetDataTitle,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.negative(context),
                ),
              ),
              subtitle: Text(
                l10n.resetDataSubtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              trailing: _buildTrailingFor(
                'reset',
                LucideIcons.chevronRight,
                color: AppColors.negative(context),
              ),
              onTap: _confirmAndResetAllData,
            ),
          ),
          const SizedBox(height: 18),
          _buildSectionHeader(context, l10n.otaSectionTitle),
          const SizedBox(height: 8),
          TactileCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(LucideIcons.info, size: 19),
                  title: Text(l10n.currentVersionLabel),
                  trailing: const Text(
                    'v${AppConstants.appVersion}',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const Divider(),
                ListTile(
                  enabled: !_isBusy || _busyAction == 'ota',
                  leading: Icon(
                    LucideIcons.refreshCw,
                    size: 19,
                    color: AppColors.accent(context),
                  ),
                  title: Text(
                    l10n.checkUpdateBtn,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: _buildTrailingFor('ota', LucideIcons.chevronRight),
                  onTap: _checkOtaUpdates,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}
