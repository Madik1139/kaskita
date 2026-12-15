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

  String _formatAutoLockGraceLabel(AppLocalizations l10n, int seconds) {
    if (seconds <= 0) {
      return l10n.autoLockGraceImmediate;
    }
    if (seconds < 60) {
      return l10n.autoLockGraceSeconds(seconds);
    }
    return l10n.autoLockGraceMinutes(seconds ~/ 60);
  }

  Future<void> _pickAutoLockGraceSeconds(int currentSeconds) async {
    final AppLocalizations l10n = context.l10n;
    final int? selected = await AppMotion.showSmoothDialog<int>(
      context: context,
      builder: (BuildContext ctx) => SimpleDialog(
        title: Text(l10n.autoLockGraceTitle),
        children: AppConstants.supportedAppLockGraceSeconds.map((int sec) {
          final bool isSelected = sec == currentSeconds;
          return ListTile(
            dense: true,
            leading: Icon(
              isSelected ? LucideIcons.circleCheck : LucideIcons.circle,
              size: 18,
              color: isSelected
                  ? AppColors.accent(ctx)
                  : AppColors.textSecondary(ctx),
            ),
            title: Text(
              _formatAutoLockGraceLabel(l10n, sec),
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            onTap: () => Navigator.of(ctx).pop(sec),
          );
        }).toList(),
      ),
    );
    if (selected == null || selected == currentSeconds || !mounted) {
      return;
    }
    await _runWithFeedback('auto_lock_grace', () async {
      await ref
          .read(settingsProvider.notifier)
          .saveAutoLockGraceSeconds(selected);
    });
  }

  Future<void> _pickDailyReminderTime(
    int currentHour,
    int currentMinute,
    String langCode,
  ) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: currentHour, minute: currentMinute),
    );
    if (picked == null || !mounted) {
      return;
    }
    final String formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await _runWithFeedback('daily_reminder_time', () async {
      await ref
          .read(settingsProvider.notifier)
          .setDailyReminderTime(picked.hour, picked.minute, langCode);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.dailyReminderScheduledMsg(formatted)),
          ),
        );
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
                      await _runWithFeedback('disable_pin', () async {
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
                    const Divider(),
                    ListTile(
                      dense: true,
                      leading: const Icon(LucideIcons.timer, size: 18),
                      title: Text(l10n.autoLockGraceTitle),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            _formatAutoLockGraceLabel(
                              l10n,
                              config.autoLockGraceSeconds,
                            ),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 4),
                          const Icon(LucideIcons.chevronRight, size: 16),
                        ],
                      ),
                      onTap: _isBusy
                          ? null
                          : () => _pickAutoLockGraceSeconds(
                                config.autoLockGraceSeconds,
                              ),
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
                    onChanged: (bool val) =>
                        _runWithFeedback('reminders', () async {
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
                  const Divider(),
                  SwitchListTile(
                    secondary: Icon(
                      LucideIcons.clock,
                      size: 20,
                      color: AppColors.accent(context),
                    ),
                    title: Text(
                      l10n.dailyReminderToggleTitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      l10n.dailyReminderToggleSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    value: config.dailyReminderEnabled,
                    onChanged: (bool val) =>
                        _runWithFeedback('daily_reminder', () async {
                      final bool granted = await ref
                          .read(settingsProvider.notifier)
                          .setDailyReminder(val, langCode);
                      if (val && mounted) {
                        final String hhmm =
                            '${config.dailyReminderHour.toString().padLeft(2, '0')}:${config.dailyReminderMinute.toString().padLeft(2, '0')}';
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              granted
                                  ? l10n.dailyReminderScheduledMsg(hhmm)
                                  : l10n.notificationPermissionDeniedMsg,
                            ),
                          ),
                        );
                      }
                    }),
                  ),
                  if (config.dailyReminderEnabled) ...<Widget>[
                    const Divider(),
                    ListTile(
                      dense: true,
                      leading: const Icon(LucideIcons.bell, size: 18),
                      title: Text(l10n.dailyReminderTimeTitle),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            '${config.dailyReminderHour.toString().padLeft(2, '0')}:${config.dailyReminderMinute.toString().padLeft(2, '0')}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 4),
                          const Icon(LucideIcons.chevronRight, size: 16),
                        ],
                      ),
                      onTap: _isBusy
                          ? null
                          : () => _pickDailyReminderTime(
                                config.dailyReminderHour,
                                config.dailyReminderMinute,
                                langCode,
                              ),
                    ),
                  ],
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
                  trailing: _buildTrailingFor('export_zip', LucideIcons.share2),
                  onTap: () => _runWithFeedback('export_zip', () async {
                    await ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareZipBackup();
                  }),
                ),
                const Divider(),
                ListTile(
                  enabled: !_isBusy || _busyAction == 'export_json',
                  leading: const Icon(LucideIcons.fileJson, size: 19),
                  title: Text(l10n.exportBackupJsonBtn),
                  trailing:
                      _buildTrailingFor('export_json', LucideIcons.share2),
                  onTap: () => _runWithFeedback('export_json', () async {
                    await ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareJsonBackup();
                  }),
                ),
                const Divider(),
                ListTile(
                  enabled: !_isBusy || _busyAction == 'export_db',
                  leading: const Icon(LucideIcons.databaseBackup, size: 19),
                  title: Text(l10n.exportBackupDbBtn),
                  trailing: _buildTrailingFor('export_db', LucideIcons.share2),
                  onTap: () => _runWithFeedback('export_db', () async {
                    await ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareDbBackup();
                  }),
                ),
                const Divider(),
                ListTile(
                  enabled: !_isBusy || _busyAction == 'export_csv',
                  leading: const Icon(LucideIcons.fileSpreadsheet, size: 19),
                  title: Text(l10n.exportCsvBtn),
                  trailing: _buildTrailingFor('export_csv', LucideIcons.share2),
                  onTap: () => _runWithFeedback('export_csv', () async {
                    await ref
                        .read(backupRestoreServiceProvider)
                        .exportAndShareCsvReport(languageCode: langCode);
                  }),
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
