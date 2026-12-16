import 'package:equatable/equatable.dart';
import 'report_models.dart';

/// Format ekspor e-Statement.
enum StatementExportFormat {
  pdf,
  csv,
}

/// Jenis rentang periode e-Statement.
enum StatementPeriodType {
  monthly,
  annual,
  custom,
}

/// Rekapitulasi per bulan untuk dokumen e-Statement Tahunan.
class StatementMonthlySummaryItem extends Equatable {
  const StatementMonthlySummaryItem({
    required this.month,
    required this.cashIn,
    required this.cashOut,
    required this.income,
    required this.pureExpense,
    required this.transactionCount,
  });

  final int month;
  final int cashIn;
  final int cashOut;
  final int income;
  final int pureExpense;
  final int transactionCount;

  int get netDifference => income - pureExpense;

  @override
  List<Object?> get props => <Object?>[
        month,
        cashIn,
        cashOut,
        income,
        pureExpense,
        transactionCount,
      ];
}

/// Satu baris mutasi kronologis pada dokumen e-Statement.
class StatementEntryItem extends Equatable {
  const StatementEntryItem({
    required this.id,
    required this.trxDate,
    required this.trxType,
    required this.typeLabel,
    required this.categoryLabel,
    required this.walletLabel,
    required this.note,
    required this.cashIn,
    required this.cashOut,
    required this.pureAmount,
    required this.runningBalance,
    this.isSplitTalangan = false,
    this.splitDetailLabel = '',
  });

  final int id;
  final String trxDate;
  final String trxType;
  final String typeLabel;
  final String categoryLabel;
  final String walletLabel;
  final String note;
  final int cashIn;
  final int cashOut;
  final int pureAmount;
  final int runningBalance;
  final bool isSplitTalangan;
  final String splitDetailLabel;

  @override
  List<Object?> get props => <Object?>[
        id,
        trxDate,
        trxType,
        typeLabel,
        categoryLabel,
        walletLabel,
        note,
        cashIn,
        cashOut,
        pureAmount,
        runningBalance,
        isSplitTalangan,
        splitDetailLabel,
      ];
}

/// Data lengkap e-Statement (Bulanan, Tahunan, atau Rentang Tanggal Kustom).
class MonthlyStatementData extends Equatable {
  const MonthlyStatementData({
    required this.year,
    required this.month,
    required this.walletName,
    required this.generatedAt,
    required this.openingBalance,
    required this.closingBalance,
    required this.totalCashIn,
    required this.totalCashOut,
    required this.totalIncome,
    required this.totalPureExpense,
    required this.totalReceivableLent,
    required this.categoryBreakdown,
    required this.entries,
    this.walletId,
    this.periodType = StatementPeriodType.monthly,
    this.startDate,
    this.endDate,
    this.monthlyBreakdown = const <StatementMonthlySummaryItem>[],
  });

  final int year;
  final int month;
  final int? walletId;
  final String walletName;
  final DateTime generatedAt;
  final int openingBalance;
  final int closingBalance;
  final int totalCashIn;
  final int totalCashOut;
  final int totalIncome;
  final int totalPureExpense;
  final int totalReceivableLent;
  final List<CategoryBreakdownItem> categoryBreakdown;
  final List<StatementEntryItem> entries;
  final StatementPeriodType periodType;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<StatementMonthlySummaryItem> monthlyBreakdown;

  DateTime get effectiveStartDate => startDate ?? DateTime(year, month, 1);

  DateTime get effectiveEndDate => endDate ?? DateTime(year, month + 1, 0);

  int get netDifference => totalIncome - totalPureExpense;

  @override
  List<Object?> get props => <Object?>[
        year,
        month,
        walletId,
        walletName,
        generatedAt,
        openingBalance,
        closingBalance,
        totalCashIn,
        totalCashOut,
        totalIncome,
        totalPureExpense,
        totalReceivableLent,
        categoryBreakdown,
        entries,
        periodType,
        startDate,
        endDate,
        monthlyBreakdown,
      ];
}
