import 'package:equatable/equatable.dart';

/// Titik data perbandingan bulanan untuk grafik batang (`fl_chart`):
/// Membandingkan Konsumsi Murni (`pureExpense`) vs Uang Tertahan di Teman (`receivableLent`).
class MonthlyComparisonPoint extends Equatable {
  const MonthlyComparisonPoint({
    required this.year,
    required this.month,
    required this.pureExpense,
    required this.receivableLent,
    required this.totalIncome,
  });

  final int year;
  final int month;
  final int pureExpense;
  final int receivableLent;
  final int totalIncome;

  @override
  List<Object?> get props => <Object?>[
        year,
        month,
        pureExpense,
        receivableLent,
        totalIncome,
      ];
}

/// Rincian pengeluaran konsumsi murni per kategori pada bulan terpilih.
class CategoryBreakdownItem extends Equatable {
  const CategoryBreakdownItem({
    required this.categoryName,
    required this.iconName,
    required this.colorHex,
    required this.totalAmount,
    required this.percentage,
    this.transactionCount = 0,
  });

  final String categoryName;
  final String iconName;
  final String colorHex;
  final int totalAmount;
  final double percentage;
  final int transactionCount;

  @override
  List<Object?> get props => <Object?>[
        categoryName,
        iconName,
        colorHex,
        totalAmount,
        percentage,
        transactionCount,
      ];
}

enum ReportPeriodGranularity {
  daily,
  weekly,
  monthly,
  yearly,
}

enum ReportCategoryType {
  expense,
  income,
}

class ReportSummaryState extends Equatable {
  const ReportSummaryState({
    required this.activePeriod,
    required this.sixMonthTrend,
    required this.categoryBreakdown,
    required this.totalPureExpenseInMonth,
    required this.categoryRangeStart,
    required this.categoryRangeEnd,
    required this.categoryGranularity,
    required this.categoryType,
    this.rangeTotalIncome = 0,
    this.rangeTotalExpense = 0,
  });

  final DateTime activePeriod;
  final List<MonthlyComparisonPoint> sixMonthTrend;
  final List<CategoryBreakdownItem> categoryBreakdown;
  final int totalPureExpenseInMonth;
  final DateTime categoryRangeStart;
  final DateTime categoryRangeEnd;
  final ReportPeriodGranularity categoryGranularity;
  final ReportCategoryType categoryType;
  final int rangeTotalIncome;
  final int rangeTotalExpense;

  @override
  List<Object?> get props => <Object?>[
        activePeriod,
        sixMonthTrend,
        categoryBreakdown,
        totalPureExpenseInMonth,
        categoryRangeStart,
        categoryRangeEnd,
        categoryGranularity,
        categoryType,
        rangeTotalIncome,
        rangeTotalExpense,
      ];
}

/// Status pemakaian Anggaran Bulanan per kategori pengeluaran (berbasis konsumsi murni).
class BudgetStatusItem extends Equatable {
  const BudgetStatusItem({
    required this.categoryId,
    required this.categoryName,
    required this.iconName,
    required this.colorHex,
    required this.monthlyLimit,
    required this.spentAmount,
  });

  final int categoryId;
  final String categoryName;
  final String iconName;
  final String colorHex;
  final int monthlyLimit;
  final int spentAmount;

  double get ratio =>
      monthlyLimit <= 0 ? 0.0 : (spentAmount / monthlyLimit).clamp(0.0, 2.0);
  int get percentInt =>
      monthlyLimit <= 0 ? 0 : ((spentAmount / monthlyLimit) * 100).round();
  bool get isWarning => ratio >= 0.8 && ratio < 1.0;
  bool get isExceeded => ratio >= 1.0;

  @override
  List<Object?> get props => <Object?>[
        categoryId,
        categoryName,
        iconName,
        colorHex,
        monthlyLimit,
        spentAmount,
      ];
}

