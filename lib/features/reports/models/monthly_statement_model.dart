import 'package:equatable/equatable.dart';
import 'report_models.dart';

/// Format ekspor e-Statement Bulanan.
enum StatementExportFormat {
  pdf,
  csv,
}

/// Satu baris mutasi kronologis pada dokumen e-Statement Bulanan.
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

/// Data lengkap e-Statement Bulanan (Rekening Koran & Ringkasan Arus Kas).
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
      ];
}
