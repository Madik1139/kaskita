import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/localization_helper.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/tactile_card.dart';
import '../../../l10n/app_localizations.dart';
import '../models/report_models.dart';
import '../providers/report_provider.dart';
import 'widgets/budget_overview_card.dart';
import 'widgets/category_breakdown_card.dart';
import 'widgets/monthly_comparison_chart_card.dart';
import 'widgets/report_cashflow_summary_card.dart';

/// Tampilan Tab 3 (Laporan):
/// Menampilkan Grafik Perbandingan 6 Bulan (`fl_chart`) & Rincian Pengeluaran per Kategori.
class ReportsTabView extends ConsumerWidget {
  const ReportsTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<ReportSummaryState> reportsAsync =
        ref.watch(reportsProvider);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(reportsProvider.future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              l10n.reportSectionTitle,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          const SizedBox(height: 8),
          reportsAsync.when(
            loading: () => TactileCard(
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: l10n.loadingDataSemantics,
                ),
              ),
            ),
            error: (Object err, StackTrace _) => EmptyStateView(
              icon: LucideIcons.triangleAlert,
              title: l10n.errUnexpectedUiTitle,
              subtitle: AppException.resolveError(err, l10n),
              actionLabel: l10n.tryAgainBtn,
              onActionTap: () => ref.invalidate(reportsProvider),
            ),
            data: (ReportSummaryState report) => Column(
              children: <Widget>[
                ReportCashflowSummaryCard(report: report),
                const SizedBox(height: 12),
                const BudgetOverviewCard(),
                const SizedBox(height: 12),
                MonthlyComparisonChartCard(points: report.sixMonthTrend),
                const SizedBox(height: 12),
                CategoryBreakdownCard(report: report),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
