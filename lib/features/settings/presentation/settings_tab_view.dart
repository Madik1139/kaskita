import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/providers/app_preferences_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_motion.dart';
import '../../../core/utils/localization_helper.dart';
import '../../../core/widgets/export_destination_sheet.dart';
import '../../../core/widgets/tactile_card.dart';
import '../../../l10n/app_localizations.dart';
import '../models/settings_models.dart';
import '../providers/ai_config_provider.dart';
import '../providers/settings_provider.dart';
import 'help_center_screen.dart';
import 'widgets/ai_settings_card.dart';
import 'widgets/backup_restore_submenu_sheet.dart';
import 'widgets/export_center_submenu_sheet.dart';
import 'widgets/feedback_sheet.dart';
import 'widgets/ota_update_dialog.dart';
import 'widgets/pin_lock_and_setup_views.dart';
import 'widgets/security_and_reminders_card.dart';
import 'widgets/settings_preferences_cards.dart';
import 'widgets/whats_new_sheet.dart';

/// Tampilan Tab 4 (Pengaturan):
/// - Preferensi Bahasa, Tema, Tampilan Awal Beranda, & Hari Awal Kalender
/// - Manajemen Dompet, Kategori, & Transaksi Berulang
/// - Keamanan Aplikasi (PIN 6 Digit / Biometrik) & Pengingat Jatuh Tempo
/// - Cadangkan / Pulihkan Data & Ekspor Laporan / e-Statement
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

    await OtaUpdateDialog.show(
      context,
      release: release,
      showIgnoreOption: false,
      apkInstaller: ref.read(otaApkInstallerServiceProvider),
      onDownload: () => _runWithFeedback('ota', () async {
        await ref.read(otaUpdateServiceProvider).openReleaseUrl(
              release.downloadUrl ?? release.releaseUrl,
            );
      }),
    );
  }

  Future<void> _shareApp() async {
    final AppLocalizations l10n = context.l10n;
    await SharePlus.instance.share(
      ShareParams(
        text: l10n.shareAppMessage(AppConstants.githubReleasesWebUrl),
        subject: AppConstants.appName,
      ),
    );
  }

  Future<void> _showPrivacyPolicySheet() async {
    final AppLocalizations l10n = context.l10n;
    await AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext ctx) => SafeArea(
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
                    color: AppColors.border(ctx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Icon(
                    LucideIcons.shieldCheck,
                    size: 19,
                    color: AppColors.accent(ctx),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.privacyPolicyMenuTitle,
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TactileCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.privacyPolicyBody1,
                      style: Theme.of(ctx).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.privacyPolicyBody2,
                      style: Theme.of(ctx).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.privacyPolicyBody3,
                      style: Theme.of(ctx).textTheme.bodyMedium,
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
                  key: const Key('settings_backup_submenu_tile'),
                  enabled: !_isBusy,
                  leading: Icon(
                    LucideIcons.archive,
                    size: 19,
                    color: AppColors.accent(context),
                  ),
                  title: Text(
                    l10n.backupSubmenuTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.backupSubmenuSubtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: _buildTrailingFor(
                    _busyAction == 'export_zip' ||
                            _busyAction == 'export_json' ||
                            _busyAction == 'export_db' ||
                            _busyAction == 'restore'
                        ? _busyAction!
                        : 'backup_idle',
                    LucideIcons.chevronRight,
                  ),
                  onTap: () => BackupRestoreSubmenuSheet.show(
                    context,
                    onRunExport: _runExportWithDestination,
                    onRestore: _confirmAndRestoreBackup,
                  ),
                ),
                const Divider(),
                ListTile(
                  key: const Key('settings_export_submenu_tile'),
                  enabled: !_isBusy,
                  leading: Icon(
                    LucideIcons.fileOutput,
                    size: 19,
                    color: AppColors.accent(context),
                  ),
                  title: Text(
                    l10n.exportSubmenuTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.exportSubmenuSubtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: _buildTrailingFor(
                    'export_csv',
                    LucideIcons.chevronRight,
                  ),
                  onTap: () => ExportCenterSubmenuSheet.show(
                    context,
                    langCode: langCode,
                    onRunExport: _runExportWithDestination,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _buildSectionHeader(context, l10n.helpAndFeedbackSectionTitle),
          const SizedBox(height: 8),
          TactileCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                ListTile(
                  key: const Key('settings_help_center_tile'),
                  leading: Icon(
                    LucideIcons.circleHelp,
                    size: 19,
                    color: AppColors.accent(context),
                  ),
                  title: Text(
                    l10n.helpCenterTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.helpCenterSubtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: const Icon(LucideIcons.chevronRight, size: 16),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const HelpCenterScreen(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  key: const Key('settings_feedback_tile'),
                  leading: Icon(
                    LucideIcons.messageSquarePlus,
                    size: 19,
                    color: AppColors.accent(context),
                  ),
                  title: Text(
                    l10n.feedbackMenuTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.feedbackMenuSubtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: const Icon(LucideIcons.chevronRight, size: 16),
                  onTap: () => FeedbackSheet.show(context),
                ),
                const Divider(),
                ListTile(
                  key: const Key('settings_share_app_tile'),
                  leading: Icon(
                    LucideIcons.share2,
                    size: 19,
                    color: AppColors.accent(context),
                  ),
                  title: Text(
                    l10n.shareAppMenuTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.shareAppMenuSubtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: const Icon(LucideIcons.chevronRight, size: 16),
                  onTap: _shareApp,
                ),
                const Divider(),
                ListTile(
                  key: const Key('settings_privacy_policy_tile'),
                  leading: Icon(
                    LucideIcons.shieldCheck,
                    size: 19,
                    color: AppColors.accent(context),
                  ),
                  title: Text(
                    l10n.privacyPolicyMenuTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.privacyPolicyMenuSubtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: const Icon(LucideIcons.chevronRight, size: 16),
                  onTap: _showPrivacyPolicySheet,
                ),
                const Divider(),
                ListTile(
                  key: const Key('settings_licenses_tile'),
                  leading: const Icon(LucideIcons.fileCode, size: 19),
                  title: Text(
                    l10n.openSourceLicensesTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.openSourceLicensesSubtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: const Icon(LucideIcons.chevronRight, size: 16),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: AppConstants.appName,
                    applicationVersion: 'v${AppConstants.appVersion}',
                  ),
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
                  key: const Key('settings_whats_new_tile'),
                  leading: Icon(
                    LucideIcons.sparkles,
                    size: 19,
                    color: AppColors.accent(context),
                  ),
                  title: Text(
                    l10n.whatsNewHistoryTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.whatsNewHistorySubtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: const Icon(LucideIcons.chevronRight, size: 16),
                  onTap: () => WhatsNewSheet.show(
                    context,
                    showPreviousVersions: true,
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
