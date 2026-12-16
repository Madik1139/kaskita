import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/settings_models.dart';

/// Aksi pengguna pada dialog pembaruan OTA.
enum OtaDialogAction {
  update,
  ignore,
  dismiss,
}

/// Dialog pembaruan aplikasi OTA yang mendukung mode Opsional (Abaikan / Unduh)
/// dan mode Wajib (tidak bisa ditutup, pengguna wajib mengunduh pembaruan).
class OtaUpdateDialog extends StatelessWidget {
  const OtaUpdateDialog({
    required this.release,
    required this.showIgnoreOption,
    required this.onDownload,
    super.key,
  });

  final OtaReleaseCheckResult release;
  final bool showIgnoreOption;
  final Future<void> Function() onDownload;

  static Future<OtaDialogAction?> show(
    BuildContext context, {
    required OtaReleaseCheckResult release,
    required bool showIgnoreOption,
    required Future<void> Function() onDownload,
  }) {
    return AppMotion.showSmoothDialog<OtaDialogAction>(
      context: context,
      barrierDismissible: !release.isMandatory,
      builder: (_) => OtaUpdateDialog(
        release: release,
        showIgnoreOption: showIgnoreOption,
        onDownload: onDownload,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool mandatory = release.isMandatory;
    final Color badgeColor =
        mandatory ? AppColors.negative(context) : AppColors.accent(context);

    return PopScope(
      canPop: !mandatory,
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
                  ? l10n.otaMandatoryTitle(release.latestVersion)
                  : l10n.updateAvailableTitle(release.latestVersion),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${release.currentVersion} -> ${release.latestVersion}',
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
              if (release.releaseNotes.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(release.releaseNotes),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          if (!mandatory && showIgnoreOption)
            TextButton(
              key: const Key('ota_ignore_btn'),
              onPressed: () => Navigator.of(context).pop(OtaDialogAction.ignore),
              child: Text(l10n.otaIgnoreVersionBtn),
            )
          else if (!mandatory)
            TextButton(
              key: const Key('ota_close_btn'),
              onPressed: () =>
                  Navigator.of(context).pop(OtaDialogAction.dismiss),
              child: Text(l10n.close),
            ),
          FilledButton.icon(
            key: const Key('ota_download_btn'),
            style: mandatory
                ? FilledButton.styleFrom(
                    backgroundColor: AppColors.negative(context),
                    foregroundColor: AppColors.onNegative(context),
                  )
                : null,
            onPressed: () async {
              await onDownload();
              if (!mandatory && context.mounted) {
                Navigator.of(context).pop(OtaDialogAction.update);
              }
            },
            icon: const Icon(LucideIcons.download, size: 16),
            label: Text(l10n.downloadUpdateBtn),
          ),
        ],
      ),
    );
  }
}
