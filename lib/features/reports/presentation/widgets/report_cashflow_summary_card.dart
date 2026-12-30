import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/report_models.dart';

/// Kartu Ringkasan Arus Kas & Rasio Tabungan untuk periode laporan aktif.
class ReportCashflowSummaryCard extends StatelessWidget {
  const ReportCashflowSummaryCard({
    required this.report,
    super.key,
  });

  final ReportSummaryState report;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final int income = report.rangeTotalIncome;
    final int expense = report.rangeTotalExpense;
    final int netDiff = income - expense;
    final double? savingsRate =
        income > 0 ? ((netDiff / income) * 100.0) : null;
    final double? momChange = report.expenseChangePercent;

    return TactileCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                LucideIcons.activity,
                size: 16,
                color: AppColors.accent(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.reportCashflowTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (savingsRate != null)
                StatusBadge(
                  label: l10n.savingsRateBadge(
                    savingsRate.toStringAsFixed(0),
                  ),
                  variant: savingsRate >= 0
                      ? BadgeVariant.positive
                      : BadgeVariant.negative,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _CashflowColumn(
                    label: l10n.summaryIncomeLabel,
                    amount: income,
                    semanticType: CurrencySemanticType.positive,
                    showPlusSign: true,
                  ),
                ),
                VerticalDivider(
                  width: 16,
                  thickness: 1,
                  color: AppColors.border(context),
                ),
                Expanded(
                  child: _CashflowColumn(
                    label: l10n.summaryPureExpenseLabel,
                    amount: -expense,
                    semanticType: CurrencySemanticType.negative,
                  ),
                ),
                VerticalDivider(
                  width: 16,
                  thickness: 1,
                  color: AppColors.border(context),
                ),
                Expanded(
                  child: _CashflowColumn(
                    label: l10n.summaryNetDifferenceLabel,
                    amount: netDiff,
                    semanticType: netDiff >= 0
                        ? CurrencySemanticType.positive
                        : CurrencySemanticType.negative,
                    showPlusSign: netDiff > 0,
                  ),
                ),
              ],
            ),
          ),
          if (momChange != null) ...<Widget>[
            const SizedBox(height: 10),
            _MomComparisonStrip(changePercent: momChange),
          ],
          if (report.walletTypeBreakdown.isNotEmpty) ...<Widget>[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(),
            ),
            Text(
              l10n.expenseByWalletTypeTitle.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                  ),
            ),
            const SizedBox(height: 6),
            for (final WalletTypeExpenseItem wt
                in report.walletTypeBreakdown) ...<Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.5),
                child: Row(
                  children: <Widget>[
                    Icon(
                      switch (wt.walletType) {
                        'BANK' => LucideIcons.landmark,
                        'EWALLET' => LucideIcons.smartphone,
                        _ => LucideIcons.wallet,
                      },
                      size: 14,
                      color: AppColors.textSecondary(context),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        switch (wt.walletType) {
                          'BANK' => l10n.walletTypeBank,
                          'EWALLET' => l10n.walletTypeEwallet,
                          _ => l10n.walletTypeCash,
                        },
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                            ),
                      ),
                    ),
                    Text(
                      '${wt.percentage.toStringAsFixed(0)}%',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                    ),
                    const SizedBox(width: 8),
                    TabularCurrencyText(
                      amount: wt.totalAmount,
                      fontSize: 12.5,
                      semanticType: CurrencySemanticType.neutral,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MomComparisonStrip extends StatelessWidget {
  const _MomComparisonStrip({required this.changePercent});

  final double changePercent;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final int rounded = changePercent.round();
    final bool isIncrease = rounded > 0;
    final bool isDecrease = rounded < 0;
    final Color fg = isIncrease
        ? AppColors.negative(context)
        : (isDecrease
            ? AppColors.positive(context)
            : AppColors.textSecondary(context));
    final Color bg = isIncrease
        ? AppColors.negativeBg(context)
        : (isDecrease
            ? AppColors.positiveBg(context)
            : AppColors.surfaceSecondary(context));
    final IconData icon = isIncrease
        ? LucideIcons.trendingUp
        : (isDecrease ? LucideIcons.trendingDown : LucideIcons.minus);
    final String label = isIncrease
        ? l10n.momExpenseIncrease(rounded.abs().toString())
        : (isDecrease
            ? l10n.momExpenseDecrease(rounded.abs().toString())
            : l10n.momExpenseSame);

    return Container(
      key: const Key('report_mom_comparison_strip'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CashflowColumn extends StatelessWidget {
  const _CashflowColumn({
    required this.label,
    required this.amount,
    required this.semanticType,
    this.showPlusSign = false,
  });

  final String label;
  final int amount;
  final CurrencySemanticType semanticType;
  final bool showPlusSign;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  fontFeatures: AppTheme.tabularFigures,
                ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: TabularCurrencyText(
              amount: amount,
              fontSize: 13.5,
              semanticType: semanticType,
              showPlusSign: showPlusSign,
            ),
          ),
        ],
      ),
    );
  }
}
