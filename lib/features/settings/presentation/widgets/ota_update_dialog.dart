import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/ota_apk_installer_service.dart';
import '../../models/settings_models.dart';
import 'ota_update_status_box.dart';

/// Aksi pengguna pada dialog pembaruan OTA.
enum OtaDialogAction {
  update,
  ignore,
  dismiss,
}

/// Dialog pembaruan aplikasi OTA yang mendukung:
/// - Mode Opsional (`Abaikan` / `Tutup`) dan mode Wajib (tidak bisa ditutup).
/// - Unduhan APK langsung di dalam aplikasi (Android) + instalasi otomatis.
/// - Pemulihan otomatis saat pengguna kembali dari pengaturan izin Android.
/// - Tombol cadangan `Pasang Pembaruan`, `Coba Lagi`, dan `Unduh via Browser`
///   bila proses otomatis gagal atau dibatalkan.
class OtaUpdateDialog extends StatefulWidget {
  const OtaUpdateDialog({
    required this.release,
    required this.showIgnoreOption,
    required this.onDownload,
    this.apkInstaller,
    super.key,
  });

  final OtaReleaseCheckResult release;
  final bool showIgnoreOption;
  final Future<void> Function() onDownload;
  final OtaApkInstallerService? apkInstaller;

  static Future<OtaDialogAction?> show(
    BuildContext context, {
    required OtaReleaseCheckResult release,
    required bool showIgnoreOption,
    required Future<void> Function() onDownload,
    OtaApkInstallerService? apkInstaller,
  }) {
    return AppMotion.showSmoothDialog<OtaDialogAction>(
      context: context,
      barrierDismissible: !release.isMandatory,
      builder: (_) => OtaUpdateDialog(
        release: release,
        showIgnoreOption: showIgnoreOption,
        onDownload: onDownload,
        apkInstaller: apkInstaller,
      ),
    );
  }

  @override
  State<OtaUpdateDialog> createState() => _OtaUpdateDialogState();
}

class _OtaUpdateDialogState extends State<OtaUpdateDialog>
    with WidgetsBindingObserver {
  OtaUpdatePhase _phase = OtaUpdatePhase.idle;
  OtaDownloadProgress? _progress;
  OtaDownloadCancelToken? _cancelToken;
  String? _downloadedFilePath;
  String? _errorMessage;
  bool _waitingForInstallPermission = false;
  bool _isLaunchingInstall = false;

  bool get _supportsInAppInstall =>
      widget.apkInstaller?.supportsInAppApkInstall(widget.release) ?? false;

  String get _apkFileName => OtaApkInstallerService.buildApkFileName(
        version: widget.release.latestVersion,
        downloadUrl: widget.release.downloadUrl,
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _waitingForInstallPermission &&
        _downloadedFilePath != null) {
      _resumeInstallAfterPermission();
    }
  }

  Future<void> _resumeInstallAfterPermission() async {
    final OtaApkInstallerService? installer = widget.apkInstaller;
    if (installer == null) {
      return;
    }
    final bool allowed = await installer.canRequestPackageInstalls();
    if (!mounted) {
      return;
    }
    if (allowed) {
      _waitingForInstallPermission = false;
      await _triggerInstall();
    }
  }

  Future<void> _startInAppDownload() async {
    final OtaApkInstallerService? installer = widget.apkInstaller;
    final String? downloadUrl = widget.release.downloadUrl;
    if (installer == null || downloadUrl == null) {
      await _openBrowserFallback();
      return;
    }

    final OtaDownloadCancelToken token = OtaDownloadCancelToken();
    setState(() {
      _phase = OtaUpdatePhase.downloading;
      _progress = const OtaDownloadProgress(receivedBytes: 0, totalBytes: -1);
      _errorMessage = null;
      _downloadedFilePath = null;
      _waitingForInstallPermission = false;
      _cancelToken = token;
    });

    try {
      final String savedPath = await installer.downloadApk(
        downloadUrl: downloadUrl,
        version: widget.release.latestVersion,
        cancelToken: token,
        onProgress: (OtaDownloadProgress progress) {
          if (!mounted) return;
          setState(() {
            _progress = progress;
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _downloadedFilePath = savedPath;
        _cancelToken = null;
      });
      await _triggerInstall();
    } on OtaDownloadCancelledException {
      if (!mounted) return;
      setState(() {
        _phase = OtaUpdatePhase.idle;
        _progress = null;
        _cancelToken = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = OtaUpdatePhase.error;
        _errorMessage = AppException.resolveError(error, context.l10n);
        _cancelToken = null;
      });
    }
  }

  void _setInstallFailed() {
    setState(() {
      _phase = OtaUpdatePhase.error;
      _errorMessage = const AppException(AppErrorCode.otaInstallFailed)
          .toLocalizedMessage(context.l10n);
    });
  }

  Future<void> _triggerInstall() async {
    final OtaApkInstallerService? installer = widget.apkInstaller;
    final String? filePath = _downloadedFilePath;
    if (installer == null || filePath == null || _isLaunchingInstall) return;

    _isLaunchingInstall = true;
    try {
      final OtaInstallLaunchResult result = await installer.installApk(filePath);
      if (!mounted) return;
      switch (result) {
        case OtaInstallLaunchResult.launched:
          setState(() {
            _phase = OtaUpdatePhase.readyToInstall;
            _errorMessage = null;
            _waitingForInstallPermission = false;
          });
        case OtaInstallLaunchResult.permissionRequired:
          setState(() {
            _phase = OtaUpdatePhase.permissionRequired;
            _errorMessage = null;
          });
        case OtaInstallLaunchResult.failed:
          _setInstallFailed();
      }
    } catch (_) {
      if (mounted) _setInstallFailed();
    } finally {
      _isLaunchingInstall = false;
    }
  }

  Future<void> _openPermissionSettings() async {
    final OtaApkInstallerService? installer = widget.apkInstaller;
    if (installer == null) return;
    _waitingForInstallPermission = true;
    final bool opened = await installer.openUnknownAppSourcesSettings();
    if (!mounted) return;
    if (!opened) {
      _waitingForInstallPermission = false;
      _setInstallFailed();
    }
  }

  Future<void> _openBrowserFallback() async {
    await widget.onDownload();
    if (!_supportsInAppInstall && !widget.release.isMandatory && mounted) {
      Navigator.of(context).pop(OtaDialogAction.update);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool mandatory = widget.release.isMandatory;
    final bool isDownloading = _phase == OtaUpdatePhase.downloading;
    final Color badgeColor =
        mandatory ? AppColors.negative(context) : AppColors.accent(context);

    return PopScope(
      canPop: !mandatory && !isDownloading,
      child: AlertDialog(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (mandatory) ...<Widget>[
              Container(
                key: const Key('ota_mandatory_badge'),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.45)),
                ),
                child: Text(
                  l10n.otaMandatoryBadge,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: badgeColor,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
            Text(
              mandatory
                  ? l10n.otaMandatoryTitle(widget.release.latestVersion)
                  : l10n.updateAvailableTitle(widget.release.latestVersion),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${widget.release.currentVersion} -> '
                '${widget.release.latestVersion}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: badgeColor,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
              ),
              if (mandatory) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  l10n.otaMandatoryNotice,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textPrimary(context),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
              if (widget.release.releaseNotes.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(widget.release.releaseNotes),
              ],
              if (_supportsInAppInstall)
                OtaUpdateStatusBox(
                  phase: _phase,
                  apkFileName: _apkFileName,
                  progress: _progress,
                  errorMessage: _errorMessage,
                  onBrowserFallback: _openBrowserFallback,
                ),
            ],
          ),
        ),
        actions: _buildActions(context, l10n, mandatory),
      ),
    );
  }

  List<Widget> _buildActions(
    BuildContext context,
    AppLocalizations l10n,
    bool mandatory,
  ) {
    if (_phase == OtaUpdatePhase.downloading) {
      return <Widget>[
        TextButton(
          key: const Key('ota_cancel_download_btn'),
          onPressed: () => _cancelToken?.cancel(),
          child: Text(l10n.otaCancelDownloadBtn),
        ),
      ];
    }

    final ButtonStyle? primaryStyle = mandatory
        ? FilledButton.styleFrom(
            backgroundColor: AppColors.negative(context),
            foregroundColor: AppColors.onNegative(context),
          )
        : null;
    final bool useIgnore =
        _phase == OtaUpdatePhase.idle && widget.showIgnoreOption;

    return <Widget>[
      if (!mandatory)
        TextButton(
          key: Key(useIgnore ? 'ota_ignore_btn' : 'ota_close_btn'),
          onPressed: () => Navigator.of(context).pop(
            useIgnore ? OtaDialogAction.ignore : OtaDialogAction.dismiss,
          ),
          child: Text(useIgnore ? l10n.otaIgnoreVersionBtn : l10n.close),
        ),
      _buildPrimaryAction(l10n, primaryStyle),
    ];
  }

  Widget _buildPrimaryAction(AppLocalizations l10n, ButtonStyle? style) {
    final (String keyName, IconData icon, String label, VoidCallback onTap) =
        switch (_phase) {
      OtaUpdatePhase.permissionRequired => (
          'ota_open_permission_btn',
          LucideIcons.settings,
          l10n.otaOpenPermissionSettingsBtn,
          _openPermissionSettings,
        ),
      OtaUpdatePhase.readyToInstall => (
          'ota_install_btn',
          LucideIcons.packageCheck,
          l10n.otaInstallNowBtn,
          _triggerInstall,
        ),
      OtaUpdatePhase.error when _downloadedFilePath != null => (
          'ota_install_btn',
          LucideIcons.packageCheck,
          l10n.otaInstallNowBtn,
          _triggerInstall,
        ),
      OtaUpdatePhase.error => (
          'ota_retry_download_btn',
          LucideIcons.refreshCw,
          l10n.otaRetryDownloadBtn,
          _startInAppDownload,
        ),
      _ => (
          'ota_download_btn',
          LucideIcons.download,
          _supportsInAppInstall
              ? l10n.otaDownloadAndInstallBtn
              : l10n.downloadUpdateBtn,
          _supportsInAppInstall ? _startInAppDownload : _openBrowserFallback,
        ),
    };
    return FilledButton.icon(
      key: Key(keyName),
      style: style,
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label),
    );
  }
}
