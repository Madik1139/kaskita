import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../transactions/data/transaction_query_repository.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../data/monthly_statement_service.dart';
import '../data/report_repository.dart';
import '../models/report_models.dart';

final Provider<ReportRepository> reportRepositoryProvider =
    Provider<ReportRepository>(
  (Ref ref) => ReportRepository(DatabaseHelper.instance),
);

final Provider<MonthlyStatementService> monthlyStatementServiceProvider =
    Provider<MonthlyStatementService>(
  (Ref ref) => MonthlyStatementService(
    DatabaseHelper.instance,
    TransactionQueryRepository(DatabaseHelper.instance),
  ),
);

final StateProvider<ReportCategoryType> reportCategoryTypeProvider =
    StateProvider<ReportCategoryType>((Ref ref) => ReportCategoryType.expense);

final StateProvider<ReportPeriodGranularity> reportGranularityProvider =
    StateProvider<ReportPeriodGranularity>(
  (Ref ref) => ReportPeriodGranularity.monthly,
);

final StateProvider<DateTime> reportAnchorDateProvider =
    StateProvider<DateTime>((Ref ref) {
  final DateTime now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

(DateTime start, DateTime end) resolveReportRange(
  DateTime anchor,
  ReportPeriodGranularity granularity,
) {
  final DateTime day = DateTime(anchor.year, anchor.month, anchor.day);
  switch (granularity) {
    case ReportPeriodGranularity.daily:
      return (day, day);
    case ReportPeriodGranularity.weekly:
      final DateTime monday = day.subtract(Duration(days: day.weekday - 1));
      final DateTime sunday = monday.add(const Duration(days: 6));
      return (monday, sunday);
    case ReportPeriodGranularity.monthly:
      return (
        DateTime(day.year, day.month, 1),
        DateTime(day.year, day.month + 1, 0),
      );
    case ReportPeriodGranularity.yearly:
      return (DateTime(day.year, 1, 1), DateTime(day.year, 12, 31));
  }
}

final FutureProvider<ReportSummaryState> reportsProvider =
    FutureProvider<ReportSummaryState>((Ref ref) async {
  final ReportCategoryType catType = ref.watch(reportCategoryTypeProvider);
  final ReportPeriodGranularity granularity =
      ref.watch(reportGranularityProvider);
  final DateTime anchor = ref.watch(reportAnchorDateProvider);
  final DateTime period = DateTime(anchor.year, anchor.month, 1);
  // Otomatis refresh setiap daftar transaksi atau dompet berubah
  ref.watch(transactionsProvider);

  final (DateTime rangeStart, DateTime rangeEnd) =
      resolveReportRange(anchor, granularity);
  final String sqlTrxType =
      catType == ReportCategoryType.income ? 'INCOME' : 'EXPENSE';

  final ReportRepository repo = ref.read(reportRepositoryProvider);
  final List<MonthlyComparisonPoint> trend =
      await repo.getSixMonthComparison(endPeriod: period);
  final List<CategoryBreakdownItem> categories =
      await repo.getCategoryBreakdownByRange(
    startDate: rangeStart,
    endDate: rangeEnd,
    trxType: sqlTrxType,
  );
  final ({int totalIncome, int totalPureExpense}) cashflow =
      await repo.getRangeCashflow(
    startDate: rangeStart,
    endDate: rangeEnd,
  );

  int totalAmount = 0;
  for (final CategoryBreakdownItem item in categories) {
    totalAmount += item.totalAmount;
  }

  return ReportSummaryState(
    activePeriod: period,
    sixMonthTrend: trend,
    categoryBreakdown: categories,
    totalPureExpenseInMonth: totalAmount,
    categoryRangeStart: rangeStart,
    categoryRangeEnd: rangeEnd,
    categoryGranularity: granularity,
    categoryType: catType,
    rangeTotalIncome: cashflow.totalIncome,
    rangeTotalExpense: cashflow.totalPureExpense,
  );
});

final FutureProvider<List<BudgetStatusItem>> monthlyBudgetsProvider =
    FutureProvider<List<BudgetStatusItem>>((Ref ref) async {
  final DateTime anchor = ref.watch(reportAnchorDateProvider);
  ref.watch(transactionsProvider);
  return ref.read(reportRepositoryProvider).getMonthlyBudgetStatuses(
        year: anchor.year,
        month: anchor.month,
      );
});

