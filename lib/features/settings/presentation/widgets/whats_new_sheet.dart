import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/release_notes_service.dart';
import '../help_center_screen.dart';

/// Modal Bottom Sheet "Apa yang Baru" yang muncul otomatis setelah update versi/OTA
/// atau dapat dibuka kapan saja dari Pengaturan.
class WhatsNewSheet extends StatelessWidget {
  const WhatsNewSheet({
    this.showPreviousVersions = false,
    super.key,
  });

  final bool showPreviousVersions;

  static Future<void> show(
    BuildContext context, {
    bool showPreviousVersions = false,
  }) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => WhatsNewSheet(showPreviousVersions: showPreviousVersions),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final Color accent = AppColors.accent(context);

    final AppReleaseNoteEntry latest = ReleaseNotesService.entries.firstWhere(
      (AppReleaseNoteEntry e) => e.version == AppConstants.appVersion,
      orElse: () => ReleaseNotesService.entries.first,
    );
    final List<AppReleaseNoteEntry> older = ReleaseNotesService.entries
        .where((AppReleaseNoteEntry e) => e.version != latest.version)
        .toList();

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
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: accent.withValues(alpha: 0.3)),
                  ),
                  child: Icon(LucideIcons.sparkles, size: 18, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.whatsNewSheetTitle(latest.version),
                        key: const Key('whats_new_title'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        latest.dateLabel,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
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
            Text(
              l10n.whatsNewSheetSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            _ReleaseNoteCard(
              highlights: latest.highlightsFor(langCode),
              accent: accent,
              highlighted: true,
            ),
            if (showPreviousVersions && older.isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              Text(
                l10n.whatsNewPreviousVersionsLabel,
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 8),
              for (final AppReleaseNoteEntry entry in older) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _ReleaseNoteCard(
                    headerTitle: 'v${entry.version} • ${entry.dateLabel}',
                    highlights: entry.highlightsFor(langCode),
                    accent: accent,
                    highlighted: false,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 16),
            if (latest.hasGuide)
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('whats_new_open_guide_btn'),
                      onPressed: () {
                        final NavigatorState nav = Navigator.of(context);
                        nav.pop();
                        nav.push(
                          MaterialPageRoute<void>(
                            builder: (_) => const HelpCenterScreen(),
                          ),
                        );
                      },
                      icon: const Icon(LucideIcons.bookOpen, size: 16),
                      label: Text(l10n.whatsNewOpenGuideBtn),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      key: const Key('whats_new_got_it_btn'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.whatsNewGotItBtn),
                    ),
                  ),
                ],
              )
            else
              FilledButton(
                key: const Key('whats_new_got_it_btn'),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.whatsNewGotItBtn),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReleaseNoteCard extends StatelessWidget {
  const _ReleaseNoteCard({
    required this.highlights,
    required this.accent,
    required this.highlighted,
    this.headerTitle,
  });

  final String? headerTitle;
  final List<String> highlights;
  final Color accent;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return TactileCard(
      padding: const EdgeInsets.all(12),
      backgroundColor: highlighted
          ? AppColors.surface(context)
          : AppColors.surfaceSecondary(context),
      borderColor: highlighted
          ? accent.withValues(alpha: 0.4)
          : AppColors.border(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (headerTitle != null) ...<Widget>[
            Text(
              headerTitle!,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(context),
                  ),
            ),
            const SizedBox(height: 8),
          ],
          for (int i = 0; i < highlights.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    LucideIcons.circleCheck,
                    size: 14,
                    color: highlighted ? accent : AppColors.textSecondary(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    highlights[i],
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textPrimary(context),
                          height: 1.4,
                        ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
