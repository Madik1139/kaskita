import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/ota_apk_installer_service.dart';
import '../../models/settings_models.dart';

/// Status tampilan proses pembaruan in-app di dalam `OtaUpdateDialog`.
enum OtaUpdatePhase {
  idle,
  downloading,
  readyToInstall,
  permissionRequired,
  error,
}

/// Panel status taktil ber-border 1px untuk menampilkan progres unduhan APK,
/// panduan izin pemasangan, atau pesan error beserta tombol cadangan browser.
class OtaUpdateStatusBox extends StatelessWidget {
  const OtaUpdateStatusBox({
    required this.phase,
    required this.apkFileName,
    this.progress,
    this.errorMessage,
    this.onBrowserFallback,
    super.key,
  });

  final OtaUpdatePhase phase;
  final String apkFileName;
  final OtaDownloadProgress? progress;
  final String? errorMessage;
  final VoidCallback? onBrowserFallback;

  @override
  Widget build(BuildContext context) {
    if (phase == OtaUpdatePhase.idle) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = context.l10n;
    final Color accentColor = _resolveAccentColor(context);
    final Color bgColor = _resolveBackgroundColor(context, accentColor);
    final Color borderColor = phase == OtaUpdatePhase.downloading
        ? AppColors.border(context)
        : accentColor.withValues(alpha: 0.45);

    return Container(
      key: const Key('ota_status_box'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _buildHeaderRow(context, l10n, accentColor),
          const SizedBox(height: 6),
          Text(
            apkFileName,
            key: const Key('ota_apk_filename_text'),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary(context),
                  fontWeight: FontWeight.w600,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
          ),
          if (phase == OtaUpdatePhase.downloading) ...<Widget>[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                key: const Key('ota_download_progress_bar'),
                value: progress?.fraction,
                minHeight: 6,
                backgroundColor: AppColors.border(context),
                color: AppColors.accent(context),
              ),
            ),
            const SizedBox(height: 6),
            _buildProgressMetrics(context),
          ] else if (phase == OtaUpdatePhase.readyToInstall) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              l10n.otaReadyToInstallBody,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary(context),
                  ),
            ),
          ] else if (phase == OtaUpdatePhase.permissionRequired) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              l10n.otaPermissionRequiredBody,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary(context),
                  ),
            ),
          ] else if (phase == OtaUpdatePhase.error &&
              errorMessage != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              errorMessage!,
              key: const Key('ota_error_message_text'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.negative(context),
                  ),
            ),
          ],
          if (onBrowserFallback != null &&
              phase != OtaUpdatePhase.downloading) ...<Widget>[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('ota_browser_fallback_btn'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onBrowserFallback,
                icon: const Icon(LucideIcons.externalLink, size: 14),
                label: Text(l10n.otaDownloadViaBrowserBtn),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeaderRow(
    BuildContext context,
    AppLocalizations l10n,
    Color accentColor,
  ) {
    final IconData icon;
    final String title;
    switch (phase) {
      case OtaUpdatePhase.downloading:
        icon = LucideIcons.download;
        title = l10n.otaDownloadingTitle;
      case OtaUpdatePhase.readyToInstall:
        icon = LucideIcons.circleCheck;
        title = l10n.otaReadyToInstallTitle;
      case OtaUpdatePhase.permissionRequired:
        icon = LucideIcons.shieldAlert;
        title = l10n.otaPermissionRequiredTitle;
      case OtaUpdatePhase.error:
        icon = LucideIcons.triangleAlert;
        title = l10n.otaInstallNowBtn;
      case OtaUpdatePhase.idle:
        return const SizedBox.shrink();
    }

    return Row(
      children: <Widget>[
        Icon(icon, size: 16, color: accentColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressMetrics(BuildContext context) {
    final int received = progress?.receivedBytes ?? 0;
    final int total = progress?.totalBytes ?? -1;
    final int? percent = progress?.percent;
    final String sizeText = total > 0
        ? '${OtaApkInstallerService.formatBytes(received)} / '
            '${OtaApkInstallerService.formatBytes(total)}'
        : OtaApkInstallerService.formatBytes(received);

    final TextStyle? style = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.textSecondary(context),
          fontWeight: FontWeight.w600,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(percent != null ? '$percent%' : '...', style: style),
        Text(sizeText, style: style),
      ],
    );
  }

  Color _resolveAccentColor(BuildContext context) {
    switch (phase) {
      case OtaUpdatePhase.downloading:
        return AppColors.accent(context);
      case OtaUpdatePhase.readyToInstall:
        return AppColors.positive(context);
      case OtaUpdatePhase.permissionRequired:
        return AppColors.warning(context);
      case OtaUpdatePhase.error:
        return AppColors.negative(context);
      case OtaUpdatePhase.idle:
        return AppColors.accent(context);
    }
  }

  Color _resolveBackgroundColor(BuildContext context, Color accentColor) {
    if (phase == OtaUpdatePhase.downloading) {
      return AppColors.surfaceSecondary(context);
    }
    return accentColor.withValues(alpha: 0.08);
  }
}
