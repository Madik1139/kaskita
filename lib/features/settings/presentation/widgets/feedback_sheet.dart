import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';

/// Modal Bottom Sheet untuk mengirim masukan / laporan bug melalui GitHub Issues atau Email.
class FeedbackSheet extends StatelessWidget {
  const FeedbackSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const FeedbackSheet(),
    );
  }

  static String buildVersionSummary({String? osName}) {
    final String os = osName ?? Platform.operatingSystem;
    return '${AppConstants.appName} v${AppConstants.appVersion} ($os)';
  }

  /// Membentuk URI `mailto:` ke alamat email masukan resmi KasKita.
  static Uri buildMailtoUri({required bool isEn, String? osName}) {
    final String summary = buildVersionSummary(osName: osName);
    final String subject = isEn
        ? 'KasKita Feedback (v${AppConstants.appVersion})'
        : 'Masukan & Saran KasKita (v${AppConstants.appVersion})';
    final String body = isEn
        ? 'App: $summary\n\nFeedback / Bug Report:\n'
        : 'Aplikasi: $summary\n\nMasukan / Laporan Kendala:\n';
    return Uri(
      scheme: 'mailto',
      path: AppConstants.feedbackEmail,
      query:
          'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
    );
  }

  Future<void> _openGithubIssues(BuildContext context) async {
    final Uri uri = Uri.parse(AppConstants.githubIssuesUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _openEmail(BuildContext context) async {
    final bool isEn = context.currentLanguageCode.toLowerCase().startsWith('en');
    final Uri mailUri = buildMailtoUri(isEn: isEn);
    await launchUrl(mailUri, mode: LaunchMode.externalApplication);
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _copyVersionInfo(BuildContext context) async {
    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: buildVersionSummary()));
    if (!context.mounted) return;
    Navigator.of(context).pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.feedbackInfoCopiedMsg)),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                Icon(LucideIcons.messageSquarePlus, size: 19, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.feedbackSheetTitle,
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
              l10n.feedbackSheetSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TactileCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  ListTile(
                    key: const Key('feedback_github_tile'),
                    leading: Icon(LucideIcons.bug, size: 19, color: accent),
                    title: Text(
                      l10n.feedbackGithubTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      l10n.feedbackGithubSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.externalLink, size: 16),
                    onTap: () => _openGithubIssues(context),
                  ),
                  const Divider(),
                  ListTile(
                    key: const Key('feedback_email_tile'),
                    leading: const Icon(LucideIcons.mail, size: 19),
                    title: Text(
                      l10n.feedbackEmailTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${AppConstants.feedbackEmail} • '
                      '${l10n.feedbackEmailSubtitle}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.externalLink, size: 16),
                    onTap: () => _openEmail(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('feedback_copy_version_btn'),
              onPressed: () => _copyVersionInfo(context),
              icon: const Icon(LucideIcons.copy, size: 16),
              label: Text(l10n.feedbackCopyInfoBtn),
            ),
          ],
        ),
      ),
    );
  }
}
