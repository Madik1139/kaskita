import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/providers/app_preferences_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_motion.dart';
import '../../../core/utils/localization_helper.dart';
import '../../../core/widgets/tactile_card.dart';
import '../../../l10n/app_localizations.dart';
import '../models/settings_models.dart';
import '../providers/ai_config_provider.dart';
import '../providers/settings_provider.dart';
import 'widgets/ai_settings_card.dart';
import 'widgets/pin_lock_and_setup_views.dart';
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
  bool _isBusy = false;

  Future<void> _runWithFeedback(Future<void> Function() action) async {
    if (_isBusy) {
      return;
    }
    setState(() => _isBusy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppException.resolveError(error, context.l10n)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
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
    await _runWithFeedback(() async {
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
    await _runWithFeedback(() async {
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
    await _runWithFeedback(() async {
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
          child: Text(
            release.releaseNotes.isNotEmpty
                ? release.releaseNotes
                : '${release.currentVersion} -> ${release.latestVersion}',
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
    await _runWithFeedback(() async {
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
            data: (AppSecurityConfigModel config) => TactileCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  SwitchListTile(
                    secondary: Icon(
                      LucideIcons.shieldCheck,
                      size: 20,
                      color: AppColors.accent(context),
                    ),
                    title: Text(
                      l10n.appLockToggleTitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      l10n.appLockToggleSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    value: config.appLockEnabled,
                    onChanged: (bool val) async {
                      if (val) {
                        await PinSetupSheet.show(context);
                        return;
                      }
                      if (await PinVerifySheet.show(context) != true ||
                          !context.mounted) {
                        return;
                      }
                      await _runWithFeedback(() async {
                        await ref
                            .read(settingsProvider.notifier)
                            .disablePinLock();
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(content: Text(l10n.pinDisabledMsg)),
                          );
                        }
                      });
                    },
                  ),
                  if (config.appLockEnabled) ...<Widget>[
                    const Divider(),
                    ListTile(
                      dense: true,
                      leading: const Icon(LucideIcons.keyRound, size: 18),
                      title: Text(l10n.changePinAction),
                      trailing: const Icon(LucideIcons.chevronRight, size: 16),
                      onTap: () async {
                        if (await PinVerifySheet.show(context) == true &&
                            context.mounted) {
                          await PinSetupSheet.show(context);
                        }
                      },
                    ),
                  ],
                  const Divider(),
                  SwitchListTile(
                    secondary: Icon(
                      LucideIcons.bellRing,
                      size: 20,
                      color: AppColors.warning(context),
                    ),
                    title: Text(
                      l10n.dueReminderToggleTitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      l10n.dueReminderToggleSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    value: config.dueRemindersEnabled,
                    onChanged: (bool val) => _runWithFeedback(() async {
                      final int count = await ref
                          .read(settingsProvider.notifier)
                          .setAndSyncReminders(val, langCode);
                      if (val && mounted) {
                        final bool granted = ref
                            .read(notificationReminderServiceProvider)
                            .isPermissionGranted;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              granted
                                  ? l10n.remindersScheduledMsg(count)
                                  : l10n.notificationPermissionDeniedMsg,
                            ),
                          ),
                        );
                      }
                    }),
                  ),
                ],
              ),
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
                  trailing: const Icon(LucideIcons.share2, size: 16),
                  onTap: () => _runWithFeedback(() async {
                    await ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareZipBackup();
                  }),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(LucideIcons.fileJson, size: 19),
                  title: Text(l10n.exportBackupJsonBtn),
                  trailing: const Icon(LucideIcons.share2, size: 16),
                  onTap: () => _runWithFeedback(() async {
                    await ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareJsonBackup();
                  }),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(LucideIcons.databaseBackup, size: 19),
                  title: Text(l10n.exportBackupDbBtn),
                  trailing: const Icon(LucideIcons.share2, size: 16),
                  onTap: () => _runWithFeedback(() async {
                    await ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareDbBackup();
                  }),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(LucideIcons.fileSpreadsheet, size: 19),
                  title: Text(l10n.exportCsvBtn),
                  trailing: const Icon(LucideIcons.share2, size: 16),
                  onTap: () => _runWithFeedback(() async {
                    await ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareCsvReport(languageCode: langCode);
                  }),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(
                    LucideIcons.folderUp,
                    size: 19,
                    color: AppColors.mutation(context),
                  ),
                  title: Text(
                    l10n.restoreBackupBtn,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(LucideIcons.chevronRight, size: 16),
                  onTap: () => _confirmAndRestoreBackup(),
                ),
                const Divider(),
                ListTile(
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
                  trailing: Icon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: AppColors.negative(context),
                  ),
                  onTap: _confirmAndResetAllData,
                ),
              ],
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
                  leading: Icon(
                    LucideIcons.refreshCw,
                    size: 19,
                    color: AppColors.accent(context),
                  ),
                  title: Text(
                    l10n.checkUpdateBtn,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: _isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(LucideIcons.chevronRight, size: 16),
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
