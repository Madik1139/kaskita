import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../providers/transaction_provider.dart';

/// Baris pilihan Sub-Tab tampilan catatan (`Harian` | `Kalender` | `Bulanan`).
class PeriodSubTabBar extends ConsumerWidget {
  const PeriodSubTabBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final LedgerViewSubTab activeSubTab =
        ref.watch(selectedLedgerSubTabProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _SubTabButton(
              label: l10n.subTabDaily,
              selected: activeSubTab == LedgerViewSubTab.daily,
              onTap: () => ref
                  .read(selectedLedgerSubTabProvider.notifier)
                  .state = LedgerViewSubTab.daily,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _SubTabButton(
              label: l10n.subTabCalendar,
              selected: activeSubTab == LedgerViewSubTab.calendar,
              onTap: () => ref
                  .read(selectedLedgerSubTabProvider.notifier)
                  .state = LedgerViewSubTab.calendar,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _SubTabButton(
              label: l10n.subTabMonthly,
              selected: activeSubTab == LedgerViewSubTab.monthly,
              onTap: () => ref
                  .read(selectedLedgerSubTabProvider.notifier)
                  .state = LedgerViewSubTab.monthly,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bar Ringkasan 3 Kolom (Pemasukan, Konsumsi Murni, Selisih Bersih)
/// bergaya Money Manager (Realbyte) untuk disatukan dengan daftar catatan.
class PeriodSummaryMetricsBar extends StatelessWidget {
  const PeriodSummaryMetricsBar({
    required this.totalIncome,
    required this.totalPureExpense,
    super.key,
  });

  final int totalIncome;
  final int totalPureExpense;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final int netDiff = totalIncome - totalPureExpense;

    return IntrinsicHeight(
      child: Row(
        children: <Widget>[
          Expanded(
            child: _SummaryColumn(
              label: l10n.summaryIncomeLabel,
              amount: totalIncome,
              semanticType: CurrencySemanticType.positive,
            ),
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(
            child: _SummaryColumn(
              label: l10n.summaryPureExpenseLabel,
              amount: totalPureExpense,
              semanticType: CurrencySemanticType.negative,
            ),
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(
            child: _SummaryColumn(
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
    );
  }
}

class _SubTabButton extends StatelessWidget {
  const _SubTabButton({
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
    final BorderRadius radius = BorderRadius.circular(6);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.14)
                : AppColors.surfaceSecondary(context),
            borderRadius: radius,
            border: Border.all(
              color: selected ? accent : AppColors.inputBorder(context),
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 38),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected
                          ? accent
                          : AppColors.textPrimary(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  const _SummaryColumn({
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: TabularCurrencyText(
              amount: amount,
              fontSize: 13,
              semanticType: semanticType,
              showPlusSign: showPlusSign,
            ),
          ),
        ],
      ),
    );
  }
}
