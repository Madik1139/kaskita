import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/category_icon_mapper.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/report_models.dart';

/// Grafik donat (*Doughnut Chart*) untuk proporsi pengeluaran/pemasukan per kategori.
/// Menampilkan seluruh kategori dan mendukung interaksi ketuk untuk menyorot segmen.
class CategoryDoughnutChart extends StatelessWidget {
  const CategoryDoughnutChart({
    required this.items,
    required this.totalAmount,
    required this.isIncome,
    required this.selectedIndex,
    required this.onSelectedChanged,
    super.key,
  });

  final List<CategoryBreakdownItem> items;
  final int totalAmount;
  final bool isIncome;
  final int? selectedIndex;
  final ValueChanged<int?> onSelectedChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool hasSelection =
        selectedIndex != null && selectedIndex! >= 0 && selectedIndex! < items.length;
    final CategoryBreakdownItem? activeItem =
        hasSelection ? items[selectedIndex!] : null;

    final String centerLabel = activeItem != null
        ? LocalizationHelper.localizeCategoryName(activeItem.categoryName, l10n)
        : (isIncome ? l10n.modeIncome : l10n.modeExpense);
    final int centerAmount = activeItem?.totalAmount ?? totalAmount;
    final String centerPercent = activeItem != null
        ? '${activeItem.percentage.toStringAsFixed(1)}%'
        : '100%';
    final Color centerPercentColor = activeItem != null
        ? CategoryIconMapper.resolveAdaptiveColor(context, activeItem.colorHex)
        : AppColors.textSecondary(context);

    return SizedBox(
      height: 196,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          ExcludeSemantics(
            child: PieChart(
              PieChartData(
                startDegreeOffset: -90,
                sectionsSpace: items.length > 1 ? 2 : 0,
                centerSpaceRadius: 56,
                pieTouchData: PieTouchData(
                  enabled: true,
                  touchCallback:
                      (FlTouchEvent event, PieTouchResponse? response) {
                    if (event is! FlTapUpEvent) {
                      return;
                    }
                    final int? touched =
                        response?.touchedSection?.touchedSectionIndex;
                    if (touched == null ||
                        touched < 0 ||
                        touched >= items.length) {
                      onSelectedChanged(null);
                      return;
                    }
                    onSelectedChanged(touched == selectedIndex ? null : touched);
                  },
                ),
                sections: List<PieChartSectionData>.generate(
                  items.length,
                  (int index) {
                    final CategoryBreakdownItem item = items[index];
                    final bool isSelected = index == selectedIndex;
                    final Color baseColor =
                        CategoryIconMapper.resolveAdaptiveColor(
                      context,
                      item.colorHex,
                    );
                    final Color displayColor = hasSelection && !isSelected
                        ? baseColor.withValues(alpha: 0.32)
                        : baseColor;

                    return PieChartSectionData(
                      value: item.totalAmount.toDouble(),
                      color: displayColor,
                      radius: isSelected ? 32 : 26,
                      showTitle: false,
                    );
                  },
                ),
              ),
              duration: AppMotion.durationOf(
                context,
                const Duration(milliseconds: 220),
              ),
              curve: Curves.easeOutCubic,
            ),
          ),
          IgnorePointer(
            child: Semantics(
              container: true,
              liveRegion: true,
              child: MergeSemantics(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 98, maxHeight: 98),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 100,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            centerLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary(context),
                                    ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: TabularCurrencyText(
                              amount: centerAmount,
                              fontSize: 14,
                              compact: centerAmount.abs() >= 100000000,
                              semanticType: activeItem != null
                                  ? CurrencySemanticType.neutral
                                  : (isIncome
                                      ? CurrencySemanticType.positive
                                      : CurrencySemanticType.negative),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            centerPercent,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: centerPercentColor,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
