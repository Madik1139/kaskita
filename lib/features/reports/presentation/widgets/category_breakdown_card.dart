import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/category_icon_mapper.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/report_models.dart';
import '../../providers/report_provider.dart';

/// Kartu Statistik Pengeluaran & Pemasukan per Kategori
/// dengan filter rentang Harian / Mingguan / Bulanan / Tahunan.
class CategoryBreakdownCard extends ConsumerWidget {
  const CategoryBreakdownCard({
    required this.report,
    super.key,
  });

  final ReportSummaryState report;

  void _shiftAnchor(WidgetRef ref, int delta) {
    final DateTime cur = ref.read(reportAnchorDateProvider);
    final DateTime next = switch (report.categoryGranularity) {
      ReportPeriodGranularity.daily => cur.add(Duration(days: delta)),
      ReportPeriodGranularity.weekly => cur.add(Duration(days: delta * 7)),
      ReportPeriodGranularity.monthly => DateTime(cur.year, cur.month + delta, 1),
      ReportPeriodGranularity.yearly => DateTime(cur.year + delta, 1, 1),
    };
    ref.read(reportAnchorDateProvider.notifier).state = next;
  }

  String _formatPeriodLabel(String langCode) {
    final DateTime start = report.categoryRangeStart;
    final DateTime end = report.categoryRangeEnd;
    return switch (report.categoryGranularity) {
      ReportPeriodGranularity.daily =>
        DateFormatter.mediumDate(start, localeCode: langCode),
      ReportPeriodGranularity.weekly =>
        '${DateFormatter.mediumDate(start, localeCode: langCode)} - ${DateFormatter.mediumDate(end, localeCode: langCode)}',
      ReportPeriodGranularity.monthly =>
        DateFormatter.fullMonthYear(start, localeCode: langCode),
      ReportPeriodGranularity.yearly => '${start.year}',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final bool isIncome = report.categoryType == ReportCategoryType.income;
    final String title = isIncome
        ? l10n.incomeCategoryBreakdownTitle
        : l10n.expenseCategoryBreakdownTitle;

    return TactileCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              if (report.totalPureExpenseInMonth > 0)
                TabularCurrencyText(
                  amount: report.totalPureExpenseInMonth,
                  fontSize: 13.5,
                  showPlusSign: isIncome,
                  semanticType: isIncome
                      ? CurrencySemanticType.positive
                      : CurrencySemanticType.negative,
                ),
            ],
          ),
          const SizedBox(height: 10),
          // Switcher Pengeluaran vs Pemasukan
          Row(
            children: <Widget>[
              Expanded(
                child: ChoiceChip(
                  label: Center(child: Text(l10n.modeExpense)),
                  selected: !isIncome,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => ref
                      .read(reportCategoryTypeProvider.notifier)
                      .state = ReportCategoryType.expense,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: Center(child: Text(l10n.modeIncome)),
                  selected: isIncome,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => ref
                      .read(reportCategoryTypeProvider.notifier)
                      .state = ReportCategoryType.income,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Switcher Granularitas: Harian | Mingguan | Bulanan | Tahunan
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                _GranularityChip(
                  label: l10n.reportPeriodDaily,
                  selected: report.categoryGranularity ==
                      ReportPeriodGranularity.daily,
                  onTap: () => ref
                      .read(reportGranularityProvider.notifier)
                      .state = ReportPeriodGranularity.daily,
                ),
                const SizedBox(width: 6),
                _GranularityChip(
                  label: l10n.reportPeriodWeekly,
                  selected: report.categoryGranularity ==
                      ReportPeriodGranularity.weekly,
                  onTap: () => ref
                      .read(reportGranularityProvider.notifier)
                      .state = ReportPeriodGranularity.weekly,
                ),
                const SizedBox(width: 6),
                _GranularityChip(
                  label: l10n.reportPeriodMonthly,
                  selected: report.categoryGranularity ==
                      ReportPeriodGranularity.monthly,
                  onTap: () => ref
                      .read(reportGranularityProvider.notifier)
                      .state = ReportPeriodGranularity.monthly,
                ),
                const SizedBox(width: 6),
                _GranularityChip(
                  label: l10n.reportPeriodYearly,
                  selected: report.categoryGranularity ==
                      ReportPeriodGranularity.yearly,
                  onTap: () => ref
                      .read(reportGranularityProvider.notifier)
                      .state = ReportPeriodGranularity.yearly,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          // Navigator Rentang Periode
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondary(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border(context)),
            ),
            child: Row(
              children: <Widget>[
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _shiftAnchor(ref, -1),
                  icon: const Icon(LucideIcons.chevronLeft, size: 17),
                ),
                Expanded(
                  child: Text(
                    _formatPeriodLabel(langCode),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(context),
                        ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _shiftAnchor(ref, 1),
                  icon: const Icon(LucideIcons.chevronRight, size: 17),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (report.categoryBreakdown.isEmpty)
            Text(
              l10n.emptyReportChartText,
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            Column(
              children: report.categoryBreakdown.map((CategoryBreakdownItem item) {
                final Color barColor =
                    CategoryIconMapper.parseHexColor(item.colorHex);
                final String localizedCat =
                    LocalizationHelper.localizeCategoryName(
                  item.categoryName,
                  l10n,
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            CategoryIconMapper.getIcon(item.iconName),
                            size: 15,
                            color: barColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              localizedCat,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${item.percentage.toStringAsFixed(1)}%',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                          const SizedBox(width: 10),
                          TabularCurrencyText(
                            amount: item.totalAmount,
                            fontSize: 12.5,
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: (item.percentage / 100).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: AppColors.surfaceSecondary(context),
                          color: barColor,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _GranularityChip extends StatelessWidget {
  const _GranularityChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = AppColors.accent(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.14)
              : AppColors.surfaceSecondary(context),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? accent : AppColors.border(context),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? accent : AppColors.textSecondary(context),
          ),
        ),
      ),
    );
  }
}
