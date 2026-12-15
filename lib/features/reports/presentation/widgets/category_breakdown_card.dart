import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/category_icon_mapper.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../core/widgets/tactile_filter_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/report_models.dart';
import '../../providers/report_provider.dart';
import 'category_doughnut_chart.dart';
import 'category_drilldown_sheet.dart';

/// Kartu Statistik Pengeluaran & Pemasukan per Kategori
/// dengan grafik donat interaktif serta filter rentang Harian / Mingguan / Bulanan / Tahunan.
class CategoryBreakdownCard extends ConsumerStatefulWidget {
  const CategoryBreakdownCard({
    required this.report,
    super.key,
  });

  final ReportSummaryState report;

  @override
  ConsumerState<CategoryBreakdownCard> createState() =>
      _CategoryBreakdownCardState();
}

class _CategoryBreakdownCardState extends ConsumerState<CategoryBreakdownCard> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant CategoryBreakdownCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.report.categoryType != widget.report.categoryType ||
        oldWidget.report.categoryGranularity !=
            widget.report.categoryGranularity ||
        oldWidget.report.categoryRangeStart !=
            widget.report.categoryRangeStart ||
        oldWidget.report.categoryRangeEnd != widget.report.categoryRangeEnd ||
        oldWidget.report.categoryBreakdown.length !=
            widget.report.categoryBreakdown.length) {
      _selectedIndex = null;
    }
  }

  void _shiftAnchor(int delta) {
    final DateTime cur = ref.read(reportAnchorDateProvider);
    final DateTime next = switch (widget.report.categoryGranularity) {
      ReportPeriodGranularity.daily => cur.add(Duration(days: delta)),
      ReportPeriodGranularity.weekly => cur.add(Duration(days: delta * 7)),
      ReportPeriodGranularity.monthly => DateTime(cur.year, cur.month + delta, 1),
      ReportPeriodGranularity.yearly => DateTime(cur.year + delta, 1, 1),
    };
    ref.read(reportAnchorDateProvider.notifier).state = next;
  }

  String _formatPeriodLabel(String langCode) {
    final DateTime start = widget.report.categoryRangeStart;
    final DateTime end = widget.report.categoryRangeEnd;
    if (widget.report.categoryGranularity == ReportPeriodGranularity.weekly &&
        start.year == end.year &&
        start.month == end.month) {
      final String monthName =
          DateFormatter.shortMonthByIndex(start.month, localeCode: langCode);
      final String sDay = start.day.toString().padLeft(2, '0');
      final String eDay = end.day.toString().padLeft(2, '0');
      return '$sDay–$eDay $monthName ${start.year}';
    }
    return switch (widget.report.categoryGranularity) {
      ReportPeriodGranularity.daily =>
        DateFormatter.mediumDate(start, localeCode: langCode),
      ReportPeriodGranularity.weekly =>
        '${DateFormatter.mediumDate(start, localeCode: langCode)} - ${DateFormatter.mediumDate(end, localeCode: langCode)}',
      ReportPeriodGranularity.monthly =>
        DateFormatter.fullMonthYear(start, localeCode: langCode),
      ReportPeriodGranularity.yearly => '${start.year}',
    };
  }

  void _toggleSelection(int? index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ReportSummaryState report = widget.report;
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final bool isIncome = report.categoryType == ReportCategoryType.income;
    final String title = isIncome
        ? l10n.incomeCategoryBreakdownTitle
        : l10n.expenseCategoryBreakdownTitle;
    final int? safeSelectedIndex = _selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < report.categoryBreakdown.length
        ? _selectedIndex
        : null;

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
              if (report.totalPureExpenseInMonth > 0) ...<Widget>[
                const SizedBox(width: 8),
                TabularCurrencyText(
                  amount: report.totalPureExpenseInMonth,
                  fontSize: 13.5,
                  showPlusSign: isIncome,
                  semanticType: isIncome
                      ? CurrencySemanticType.positive
                      : CurrencySemanticType.negative,
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          // Switcher Pengeluaran vs Pemasukan
          Row(
            children: <Widget>[
              Expanded(
                child: TactileFilterChip(
                  label: l10n.modeExpense,
                  expand: true,
                  selected: !isIncome,
                  onTap: () => ref
                      .read(reportCategoryTypeProvider.notifier)
                      .state = ReportCategoryType.expense,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TactileFilterChip(
                  label: l10n.modeIncome,
                  expand: true,
                  selected: isIncome,
                  onTap: () => ref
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
                TactileFilterChip(
                  label: l10n.reportPeriodDaily,
                  selected: report.categoryGranularity ==
                      ReportPeriodGranularity.daily,
                  onTap: () => ref
                      .read(reportGranularityProvider.notifier)
                      .state = ReportPeriodGranularity.daily,
                ),
                const SizedBox(width: 6),
                TactileFilterChip(
                  label: l10n.reportPeriodWeekly,
                  selected: report.categoryGranularity ==
                      ReportPeriodGranularity.weekly,
                  onTap: () => ref
                      .read(reportGranularityProvider.notifier)
                      .state = ReportPeriodGranularity.weekly,
                ),
                const SizedBox(width: 6),
                TactileFilterChip(
                  label: l10n.reportPeriodMonthly,
                  selected: report.categoryGranularity ==
                      ReportPeriodGranularity.monthly,
                  onTap: () => ref
                      .read(reportGranularityProvider.notifier)
                      .state = ReportPeriodGranularity.monthly,
                ),
                const SizedBox(width: 6),
                TactileFilterChip(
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
                  tooltip: l10n.previousPeriodTooltip,
                  onPressed: () => _shiftAnchor(-1),
                  icon: const Icon(LucideIcons.chevronLeft, size: 17),
                ),
                Expanded(
                  child: Tooltip(
                    message: l10n.jumpToCurrentPeriodTooltip,
                    excludeFromSemantics: true,
                    child: Semantics(
                      button: true,
                      label:
                          '${_formatPeriodLabel(langCode)}, ${l10n.jumpToCurrentPeriodTooltip}',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => ref
                            .read(reportAnchorDateProvider.notifier)
                            .state = DateTime.now(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _formatPeriodLabel(langCode),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary(context),
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.nextPeriodTooltip,
                  onPressed: () => _shiftAnchor(1),
                  icon: const Icon(LucideIcons.chevronRight, size: 17),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (report.categoryBreakdown.isEmpty)
            EmptyStateView(
              icon: LucideIcons.pieChart,
              title: l10n.noTransactionsInPeriodTitle,
              subtitle: isIncome
                  ? l10n.emptyCategoryIncomePeriodText
                  : l10n.emptyCategoryExpensePeriodText,
              framed: false,
            )
          else ...<Widget>[
            CategoryDoughnutChart(
              items: report.categoryBreakdown,
              totalAmount: report.totalPureExpenseInMonth,
              isIncome: isIncome,
              selectedIndex: safeSelectedIndex,
              onSelectedChanged: _toggleSelection,
            ),
            Divider(
              height: 20,
              thickness: 1,
              color: AppColors.border(context),
            ),
            Column(
              children: List<Widget>.generate(
                report.categoryBreakdown.length,
                (int index) {
                  final CategoryBreakdownItem item =
                      report.categoryBreakdown[index];
                  final bool isSelected = safeSelectedIndex == index;
                  final Color catColor =
                      CategoryIconMapper.resolveAdaptiveColor(
                    context,
                    item.colorHex,
                  );
                  final String localizedCat =
                      LocalizationHelper.localizeCategoryName(
                    item.categoryName,
                    l10n,
                  );

                  return MergeSemantics(
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () =>
                              _toggleSelection(isSelected ? null : index),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? catColor.withValues(alpha: 0.1)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? catColor.withValues(alpha: 0.45)
                                    : Colors.transparent,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: catColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Icon(
                                    CategoryIconMapper.getIcon(item.iconName),
                                    size: 14,
                                    color: catColor,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Text(
                                        localizedCat,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                        ),
                                      ),
                                      if (item.transactionCount > 0)
                                        Text(
                                          l10n.categoryTrxCountLabel(
                                            item.transactionCount,
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(fontSize: 10.5),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${item.percentage.toStringAsFixed(1)}%',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: isSelected
                                            ? catColor
                                            : AppColors.textSecondary(context),
                                        fontFeatures: AppTheme.tabularFigures,
                                      ),
                                ),
                                const SizedBox(width: 8),
                                ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 110),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: TabularCurrencyText(
                                      amount: item.totalAmount,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: l10n.viewCategoryTransactionsTooltip,
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                  padding: EdgeInsets.zero,
                                  icon: Icon(
                                    LucideIcons.chevronRight,
                                    size: 16,
                                    color: AppColors.textSecondary(context),
                                  ),
                                  onPressed: () => CategoryDrilldownSheet.show(
                                    context,
                                    item: item,
                                    startDate: report.categoryRangeStart,
                                    endDate: report.categoryRangeEnd,
                                    trxType: isIncome ? 'INCOME' : 'EXPENSE',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
