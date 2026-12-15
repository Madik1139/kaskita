import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../core/widgets/tactile_filter_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/report_models.dart';

enum _ComparisonChartMode { expenseVsReceivable, incomeVsExpense }

/// Kartu Grafik Batang 6 Bulan (`fl_chart`):
/// Dapat beralih antara Konsumsi Murni vs Piutang, atau Pemasukan vs Konsumsi Murni.
class MonthlyComparisonChartCard extends StatefulWidget {
  const MonthlyComparisonChartCard({
    required this.points,
    super.key,
  });

  final List<MonthlyComparisonPoint> points;

  @override
  State<MonthlyComparisonChartCard> createState() =>
      _MonthlyComparisonChartCardState();
}

class _MonthlyComparisonChartCardState
    extends State<MonthlyComparisonChartCard> {
  _ComparisonChartMode _mode = _ComparisonChartMode.expenseVsReceivable;

  @override
  Widget build(BuildContext context) {
    final List<MonthlyComparisonPoint> points = widget.points;
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final bool isIncomeMode = _mode == _ComparisonChartMode.incomeVsExpense;
    final Color firstColor = isIncomeMode
        ? AppColors.positive(context)
        : AppColors.negative(context);
    final Color secondColor = isIncomeMode
        ? AppColors.negative(context)
        : AppColors.positive(context);
    final String firstLabel =
        isIncomeMode ? l10n.summaryIncomeLabel : l10n.legendPureExpense;
    final String secondLabel =
        isIncomeMode ? l10n.legendPureExpense : l10n.legendReceivablesOut;

    int maxVal = 0;
    for (final MonthlyComparisonPoint p in points) {
      final int v1 = isIncomeMode ? p.totalIncome : p.pureExpense;
      final int v2 = isIncomeMode ? p.pureExpense : p.receivableLent;
      maxVal = math.max(maxVal, math.max(v1, v2));
    }
    final double chartMaxY = maxVal <= 0 ? 100000.0 : (maxVal * 1.2);
    final double textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    final String rangeSubtitle = points.isNotEmpty
        ? _formatRangeSubtitle(points.first, points.last, langCode)
        : '';

    final String chartSummaryDetails = points.map((MonthlyComparisonPoint pt) {
      final String mLabel =
          DateFormatter.shortMonthByIndex(pt.month, localeCode: langCode);
      final int v1 = isIncomeMode ? pt.totalIncome : pt.pureExpense;
      final int v2 = isIncomeMode ? pt.pureExpense : pt.receivableLent;
      return '$mLabel: $firstLabel ${CurrencyFormatter.format(v1)}, $secondLabel ${CurrencyFormatter.format(v2)}';
    }).join('; ');

    return TactileCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.monthlyComparisonTitle,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              if (rangeSubtitle.isNotEmpty) ...<Widget>[
                const SizedBox(width: 8),
                Text(
                  rangeSubtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              TactileFilterChip(
                label: l10n.chartModeExpenseVsReceivable,
                selected: !isIncomeMode,
                onTap: () => setState(
                  () => _mode = _ComparisonChartMode.expenseVsReceivable,
                ),
              ),
              TactileFilterChip(
                label: l10n.chartModeIncomeVsExpense,
                selected: isIncomeMode,
                onTap: () => setState(
                  () => _mode = _ComparisonChartMode.incomeVsExpense,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: <Widget>[
              _LegendDot(color: firstColor, label: firstLabel),
              _LegendDot(color: secondColor, label: secondLabel),
            ],
          ),
          const SizedBox(height: 16),
          if (maxVal <= 0)
            EmptyStateView(
              icon: LucideIcons.chartColumn,
              title: l10n.noTransactionsInPeriodTitle,
              subtitle: l10n.emptyCategoryExpensePeriodText,
              framed: false,
            )
          else
            Semantics(
              label: l10n.sixMonthChartSemantics(chartSummaryDetails),
              excludeSemantics: true,
              child: SizedBox(
                height: 190,
                child: BarChart(
                  duration: AppMotion.durationOf(
                    context,
                    const Duration(milliseconds: 220),
                  ),
                  BarChartData(
                    maxY: chartMaxY,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: AppColors.border(context),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipColor: (_) => AppColors.surface(context),
                        tooltipBorder: BorderSide(
                          color: AppColors.border(context),
                          width: 1,
                        ),
                        getTooltipItem: (
                          BarChartGroupData group,
                          int groupIndex,
                          BarChartRodData rod,
                          int rodIndex,
                        ) {
                          final String label =
                              rodIndex == 0 ? firstLabel : secondLabel;
                          return BarTooltipItem(
                            '$label\n${CurrencyFormatter.format(rod.toY.round())}',
                            TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary(context),
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: (46.0 * textScale).clamp(46.0, 80.0),
                          getTitlesWidget: (double value, TitleMeta meta) {
                            if (value == 0 || value == meta.max) {
                              return const SizedBox.shrink();
                            }
                            return SideTitleWidget(
                              meta: meta,
                              child: Text(
                                CurrencyFormatter.formatCompact(
                                  value.round(),
                                  localeCode: langCode,
                                ),
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondary(context),
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: (24.0 * textScale).clamp(24.0, 42.0),
                          getTitlesWidget: (double value, TitleMeta meta) {
                            final int idx = value.toInt();
                            if (idx < 0 || idx >= points.length) {
                              return const SizedBox.shrink();
                            }
                            final MonthlyComparisonPoint pt = points[idx];
                            final String mLabel =
                                DateFormatter.shortMonthByIndex(
                              pt.month,
                              localeCode: langCode,
                            );
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                mLabel,
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary(context),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List<BarChartGroupData>.generate(
                      points.length,
                      (int idx) {
                        final MonthlyComparisonPoint p = points[idx];
                        final double v1 = (isIncomeMode
                                ? p.totalIncome
                                : p.pureExpense)
                            .toDouble();
                        final double v2 = (isIncomeMode
                                ? p.pureExpense
                                : p.receivableLent)
                            .toDouble();
                        return BarChartGroupData(
                          x: idx,
                          barsSpace: 4,
                          barRods: <BarChartRodData>[
                            BarChartRodData(
                              toY: v1,
                              width: 10,
                              color: firstColor,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                            BarChartRodData(
                              toY: v2,
                              width: 10,
                              color: secondColor.withValues(alpha: 0.32),
                              borderSide: BorderSide(
                                color: secondColor,
                                width: 1.5,
                              ),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatRangeSubtitle(
    MonthlyComparisonPoint first,
    MonthlyComparisonPoint last,
    String langCode,
  ) {
    final String startMonth =
        DateFormatter.shortMonthByIndex(first.month, localeCode: langCode);
    final String endMonth =
        DateFormatter.shortMonthByIndex(last.month, localeCode: langCode);
    if (first.year == last.year) {
      return '$startMonth – $endMonth ${last.year}';
    }
    return '$startMonth ${first.year} – $endMonth ${last.year}';
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

