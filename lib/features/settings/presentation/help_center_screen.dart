import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/localization_helper.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/tactile_card.dart';
import '../../../l10n/app_localizations.dart';
import '../../wallets/presentation/widgets/welcome_tour_sheet.dart';

/// Halaman Pusat Bantuan & Panduan KasKita (dengan pencarian langsung):
/// - Panduan cepat 5 fitur inti
/// - Glosarium istilah penting (Dana Aman, Kekayaan Bersih, Konsumsi Murni)
/// - Tanya Jawab Umum (FAQ)
class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matches(String a, String b) {
    if (_query.isEmpty) return true;
    final String q = _query.toLowerCase();
    return a.toLowerCase().contains(q) || b.toLowerCase().contains(q);
  }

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
    ].where((e) => _matches(e.title, e.body)).toList();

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
    ].where((e) => _matches(e.title, e.body)).toList();

    final List<({String q, String a})> faqItems = <({String q, String a})>[
      (q: l10n.helpFaqOfflineQ, a: l10n.helpFaqOfflineA),
      (q: l10n.helpFaqBackupFormatQ, a: l10n.helpFaqBackupFormatA),
      (q: l10n.helpFaqStatementQ, a: l10n.helpFaqStatementA),
    ].where((e) => _matches(e.q, e.a)).toList();

    final bool noResults =
        quickGuides.isEmpty && glossaryItems.isEmpty && faqItems.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.helpCenterTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
          TextField(
            key: const Key('help_center_search_field'),
            controller: _searchController,
            onChanged: (String val) => setState(() => _query = val.trim()),
            decoration: InputDecoration(
              hintText: l10n.helpSearchHint,
              prefixIcon: const Icon(LucideIcons.search, size: 17),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      tooltip: l10n.reset,
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(LucideIcons.x, size: 16),
                    )
                  : null,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          if (_query.isEmpty) ...<Widget>[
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
          ],
          if (noResults)
            EmptyStateView(
              icon: LucideIcons.searchX,
              title: l10n.helpSearchEmptyTitle,
              subtitle: l10n.helpSearchEmptySubtitle,
            )
          else ...<Widget>[
            if (quickGuides.isNotEmpty) ...<Widget>[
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
                        initiallyExpanded: _query.isNotEmpty,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],
            if (glossaryItems.isNotEmpty) ...<Widget>[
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
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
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
            ],
            if (faqItems.isNotEmpty) ...<Widget>[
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
                        initiallyExpanded: _query.isNotEmpty,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
          ],
        ),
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
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        leading: Icon(
          icon,
          size: 18,
          color: AppColors.accent(context),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        children: <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              body,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
