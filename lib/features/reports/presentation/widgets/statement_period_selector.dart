import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../core/widgets/tactile_filter_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/monthly_statement_model.dart';

/// Pemilih jenis periode (Bulanan, Tahunan, Rentang Kustom) & rentang tanggal e-Statement.
class StatementPeriodSelector extends StatelessWidget {
  const StatementPeriodSelector({
    required this.periodType,
    required this.selectedMonthPeriod,
    required this.selectedYear,
    required this.customRange,
    required this.isDisabled,
    required this.onSelectType,
    required this.onShiftMonth,
    required this.onPickMonthYear,
    required this.onShiftYear,
    required this.onPickCustomRange,
    super.key,
  });

  final StatementPeriodType periodType;
  final DateTime selectedMonthPeriod;
  final int selectedYear;
  final DateTimeRange customRange;
  final bool isDisabled;
  final ValueChanged<StatementPeriodType> onSelectType;
  final ValueChanged<int> onShiftMonth;
  final VoidCallback onPickMonthYear;
  final ValueChanged<int> onShiftYear;
  final VoidCallback onPickCustomRange;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          l10n.statementTypeLabel.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: TactileFilterChip(
                key: const Key('statement_period_monthly'),
                label: l10n.statementTypeMonthly,
                selected: periodType == StatementPeriodType.monthly,
                onTap: isDisabled
                    ? () {}
                    : () => onSelectType(StatementPeriodType.monthly),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: TactileFilterChip(
                key: const Key('statement_period_annual'),
                label: l10n.statementTypeAnnual,
                selected: periodType == StatementPeriodType.annual,
                onTap: isDisabled
                    ? () {}
                    : () => onSelectType(StatementPeriodType.annual),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: TactileFilterChip(
                key: const Key('statement_period_custom'),
                label: l10n.statementTypeCustom,
                selected: periodType == StatementPeriodType.custom,
                onTap: isDisabled
                    ? () {}
                    : () => onSelectType(StatementPeriodType.custom),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          _sectionLabel(l10n).toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: 6),
        _buildPickerCard(context, l10n: l10n, langCode: langCode),
      ],
    );
  }

  String _sectionLabel(AppLocalizations l10n) {
    switch (periodType) {
      case StatementPeriodType.monthly:
        return l10n.statementPeriodLabel;
      case StatementPeriodType.annual:
        return l10n.statementYearLabel;
      case StatementPeriodType.custom:
        return l10n.statementDateRangeLabel;
    }
  }

  Widget _buildPickerCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required String langCode,
  }) {
    if (periodType == StatementPeriodType.custom) {
      final String startStr = DateFormatter.mediumDate(
        customRange.start,
        localeCode: langCode,
      );
      final String endStr = DateFormatter.mediumDate(
        customRange.end,
        localeCode: langCode,
      );
      return TactileCard(
        key: const Key('statement_custom_range_btn'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        backgroundColor: AppColors.surfaceSecondary(context),
        onTap: isDisabled ? null : onPickCustomRange,
        child: Row(
          children: <Widget>[
            Icon(
              LucideIcons.calendarRange,
              size: 17,
              color: AppColors.accent(context),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '$startStr - $endStr',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    l10n.statementPickDateRangeHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: AppColors.textSecondary(context),
            ),
          ],
        ),
      );
    }

    final bool isAnnual = periodType == StatementPeriodType.annual;
    final String label = isAnnual
        ? '$selectedYear'
        : DateFormatter.fullMonthYear(
            selectedMonthPeriod,
            localeCode: langCode,
          );

    return TactileCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      backgroundColor: AppColors.surfaceSecondary(context),
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: l10n.previousPeriodTooltip,
            onPressed: isDisabled
                ? null
                : () => isAnnual ? onShiftYear(-1) : onShiftMonth(-1),
            icon: const Icon(LucideIcons.chevronLeft, size: 18),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: (isDisabled || isAnnual) ? null : onPickMonthYear,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      label,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (!isAnnual) ...<Widget>[
                      const SizedBox(width: 6),
                      Icon(
                        LucideIcons.calendar,
                        size: 14,
                        color: AppColors.accent(context),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.nextPeriodTooltip,
            onPressed: isDisabled
                ? null
                : () => isAnnual ? onShiftYear(1) : onShiftMonth(1),
            icon: const Icon(LucideIcons.chevronRight, size: 18),
          ),
        ],
      ),
    );
  }
}
