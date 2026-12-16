import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/localization_helper.dart';
import '../../../core/widgets/tactile_card.dart';
import '../../../l10n/app_localizations.dart';
import '../../wallets/presentation/widgets/welcome_tour_sheet.dart';

/// Halaman Pusat Bantuan & Panduan KasKita:
/// - Panduan cepat 5 fitur inti
/// - Glosarium istilah penting (Dana Aman, Kekayaan Bersih, Konsumsi Murni)
/// - Tanya Jawab Umum (FAQ)
class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    final List<({IconData icon, String title, String body})> quickGuides =
        <({IconData icon, String title, String body})>[
      (
        icon: LucideIcons.circlePlus,
        title: l10n.helpGuideRecordTitle,
        body: l10n.helpGuideRecordBody,
      ),
      (
        icon: LucideIcons.users,
        title: l10n.helpGuideSplitTitle,
        body: l10n.helpGuideSplitBody,
      ),
      (
        icon: LucideIcons.bookOpen,
        title: l10n.helpGuideDebtTitle,
        body: l10n.helpGuideDebtBody,
      ),
      (
        icon: LucideIcons.fileText,
        title: l10n.helpGuideBudgetTitle,
        body: l10n.helpGuideBudgetBody,
      ),
      (
        icon: LucideIcons.shieldCheck,
        title: l10n.helpGuideBackupTitle,
        body: l10n.helpGuideBackupBody,
      ),
    ];

    final List<({IconData icon, Color color, String title, String body})>
        glossaryItems =
        <({IconData icon, Color color, String title, String body})>[
      (
        icon: LucideIcons.shield,
        color: AppColors.positive(context),
        title: l10n.helpGlossarySafeFundsTitle,
        body: l10n.helpGlossarySafeFundsBody,
      ),
      (
        icon: LucideIcons.landmark,
        color: AppColors.accent(context),
        title: l10n.helpGlossaryNetWorthTitle,
        body: l10n.helpGlossaryNetWorthBody,
      ),
      (
        icon: LucideIcons.scale,
        color: AppColors.mutation(context),
        title: l10n.helpGlossaryPureExpenseTitle,
        body: l10n.helpGlossaryPureExpenseBody,
      ),
    ];

    final List<({String q, String a})> faqItems = <({String q, String a})>[
      (q: l10n.helpFaqOfflineQ, a: l10n.helpFaqOfflineA),
      (q: l10n.helpFaqBackupFormatQ, a: l10n.helpFaqBackupFormatA),
      (q: l10n.helpFaqStatementQ, a: l10n.helpFaqStatementA),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.helpCenterTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: <Widget>[
          TactileCard(
            padding: EdgeInsets.zero,
            borderColor: AppColors.accent(context).withValues(alpha: 0.4),
            child: ListTile(
              key: const Key('help_replay_tour_tile'),
              leading: Icon(
                LucideIcons.compass,
                size: 19,
                color: AppColors.accent(context),
              ),
              title: Text(
                l10n.helpReplayTourTitle,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                l10n.helpReplayTourSubtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              trailing: const Icon(LucideIcons.chevronRight, size: 16),
              onTap: () => WelcomeTourSheet.show(context, isReplay: true),
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel(l10n.helpQuickStartSection),
          const SizedBox(height: 8),
          TactileCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                for (int i = 0; i < quickGuides.length; i++) ...<Widget>[
                  if (i > 0) const Divider(),
                  _ExpandableGuideTile(
                    icon: quickGuides[i].icon,
                    title: quickGuides[i].title,
                    body: quickGuides[i].body,
                    initiallyExpanded: i == 0,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel(l10n.helpGlossarySection),
          const SizedBox(height: 8),
          for (int i = 0; i < glossaryItems.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            TactileCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    glossaryItems[i].icon,
                    size: 18,
                    color: glossaryItems[i].color,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          glossaryItems[i].title,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          glossaryItems[i].body,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          _SectionLabel(l10n.helpFaqSection),
          const SizedBox(height: 8),
          TactileCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                for (int i = 0; i < faqItems.length; i++) ...<Widget>[
                  if (i > 0) const Divider(),
                  _ExpandableGuideTile(
                    icon: LucideIcons.circleHelp,
                    title: faqItems[i].q,
                    body: faqItems[i].a,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}

class _ExpandableGuideTile extends StatelessWidget {
  const _ExpandableGuideTile({
    required this.icon,
    required this.title,
    required this.body,
    this.initiallyExpanded = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: Icon(icon, size: 19, color: AppColors.accent(context)),
        title: Text(
          title,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedAlignment: Alignment.centerLeft,
        children: <Widget>[
          Text(
            body,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textPrimary(context),
                  height: 1.45,
                ),
          ),
        ],
      ),
    );
  }
}
