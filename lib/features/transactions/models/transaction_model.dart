import 'package:equatable/equatable.dart';
import 'tag_model.dart';

/// Satu entitas porsi talangan teman pada transaksi Split Expense.
class SplitShareItemModel extends Equatable {
  const SplitShareItemModel({
    this.debtId,
    this.contactId,
    this.contactName = '',
    this.amount = 0,
    this.remainingAmount = 0,
    this.hasInstallments = false,
  });

  factory SplitShareItemModel.fromMap(Map<String, Object?> map) {
    final int principal = (map['principal_amount'] as int?) ?? 0;
    final int remaining = (map['remaining_amount'] as int?) ?? 0;
    final int paymentCount = (map['payment_count'] as int?) ?? 0;
    return SplitShareItemModel(
      debtId: map['debt_id'] as int?,
      contactId: map['contact_id'] as int?,
      contactName: (map['contact_name'] as String?) ?? '',
      amount: principal,
      remainingAmount: remaining,
      hasInstallments: paymentCount > 0 || (principal > 0 && remaining < principal),
    );
  }

  final int? debtId;
  final int? contactId;
  final String contactName;
  final int amount;
  final int remainingAmount;
  final bool hasInstallments;

  SplitShareItemModel copyWith({
    int? debtId,
    int? contactId,
    String? contactName,
    int? amount,
    int? remainingAmount,
    bool? hasInstallments,
  }) =>
      SplitShareItemModel(
        debtId: debtId ?? this.debtId,
        contactId: contactId ?? this.contactId,
        contactName: contactName ?? this.contactName,
        amount: amount ?? this.amount,
        remainingAmount: remainingAmount ?? this.remainingAmount,
        hasInstallments: hasInstallments ?? this.hasInstallments,
      );

  @override
  List<Object?> get props => <Object?>[
        debtId,
        contactId,
        contactName,
        amount,
        remainingAmount,
        hasInstallments,
      ];
}

/// Entitas transaksi lengkap beserta relasi Dompet, Kategori, dan Sub-ledger Hutang.
class TransactionItemModel extends Equatable {
  const TransactionItemModel({
    required this.id,
    required this.trxType,
    required this.totalWalletAmount,
    required this.pureConsumptionAmount,
    required this.note,
    required this.trxDate,
    this.description,
    this.receiptImagePath,
    this.walletId,
    this.walletName,
    this.targetWalletId,
    this.targetWalletName,
    this.categoryId,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
    this.contactId,
    this.contactName,
    this.linkedDebtId,
    this.linkedDebtPrincipal = 0,
    this.linkedDebtRemaining = 0,
    this.dueDate,
    this.hasInstallments = false,
    this.isPaymentTransaction = false,
    this.paymentAmountTotal = 0,
    this.splitShares = const <SplitShareItemModel>[],
    this.tags = const <TagModel>[],
  });

  factory TransactionItemModel.fromJoinedMap(Map<String, Object?> map) {
    final int installmentCount = (map['installment_count'] as int?) ?? 0;
    final int paymentCount = (map['payment_count'] as int?) ?? 0;
    final int principal = (map['debt_principal'] as int?) ?? 0;
    final int remaining = (map['debt_remaining'] as int?) ?? 0;
    final String? resolvedContactName = (map['contact_name'] as String?) ??
        (map['payment_contact_name'] as String?);
    return TransactionItemModel(
      id: (map['id'] as int?) ?? 0,
      walletId: map['wallet_id'] as int?,
      walletName: map['wallet_name'] as String?,
      targetWalletId: map['target_wallet_id'] as int?,
      targetWalletName: map['target_wallet_name'] as String?,
      categoryId: map['category_id'] as int?,
      categoryName: map['category_name'] as String?,
      categoryIcon: map['category_icon'] as String?,
      categoryColor: map['category_color'] as String?,
      trxType: (map['trx_type'] as String?) ?? 'EXPENSE',
      totalWalletAmount: (map['total_wallet_amount'] as int?) ?? 0,
      pureConsumptionAmount: (map['pure_consumption_amount'] as int?) ?? 0,
      note: (map['note'] as String?) ?? '',
      description: map['description'] as String?,
      receiptImagePath: map['receipt_image_path'] as String?,
      trxDate: (map['trx_date'] as String?) ?? '',
      contactId: map['contact_id'] as int?,
      contactName: resolvedContactName,
      linkedDebtId: map['debt_id'] as int?,
      linkedDebtPrincipal: principal,
      linkedDebtRemaining: remaining,
      dueDate: map['due_date'] as String?,
      hasInstallments: installmentCount > 0 ||
          paymentCount > 0 ||
          (principal > 0 && remaining < principal),
      isPaymentTransaction: paymentCount > 0,
      paymentAmountTotal: (map['payment_amount_total'] as int?) ?? 0,
    );
  }

  final int id;
  final int? walletId;
  final String? walletName;
  final int? targetWalletId;
  final String? targetWalletName;
  final int? categoryId;
  final String? categoryName;
  final String? categoryIcon;
  final String? categoryColor;
  final String trxType;
  final int totalWalletAmount;
  final int pureConsumptionAmount;
  final String note;
  final String? description;
  final String? receiptImagePath;
  final String trxDate;
  final int? contactId;
  final String? contactName;
  final int? linkedDebtId;
  final int linkedDebtPrincipal;
  final int linkedDebtRemaining;
  final String? dueDate;
  final bool hasInstallments;
  final bool isPaymentTransaction;
  final int paymentAmountTotal;
  final List<SplitShareItemModel> splitShares;
  final List<TagModel> tags;

  /// Nominal mutasi untuk ditampilkan di Beranda (mendukung pelunasan non-tunai
  /// di mana `totalWalletAmount == 0` namun nilai cicilan tercatat di `debt_payments`).
  int get displayMutationAmount {
    if (totalWalletAmount > 0) {
      return totalWalletAmount;
    }
    if (paymentAmountTotal > 0) {
      return paymentAmountTotal;
    }
    return linkedDebtPrincipal;
  }

  /// Apakah transaksi memiliki deskripsi tambahan opsional.
  bool get hasDescription =>
      description != null && description!.trim().isNotEmpty;

  /// Apakah transaksi memiliki lampiran foto struk yang tersimpan lokal.
  bool get hasReceiptImage =>
      receiptImagePath != null && receiptImagePath!.trim().isNotEmpty;

  /// Apakah transaksi berupa pengeluaran sekaligus menalangi teman (Split Expense).
  bool get isSplitTalangan =>
      trxType == 'EXPENSE' &&
      (linkedDebtId != null || splitShares.isNotEmpty) &&
      totalWalletAmount > pureConsumptionAmount;

  /// Apakah transaksi berupa talangan penuh (100% porsi teman, konsumsi pribadi Rp 0).
  bool get isFullTalangan => isSplitTalangan && pureConsumptionAmount == 0;

  /// Ringkasan nama teman untuk transaksi talangan (mendukung 1 maupun multi-teman).
  String get splitContactsSummary {
    if (splitShares.isNotEmpty) {
      final List<String> names = splitShares
          .map((SplitShareItemModel s) => s.contactName.trim())
          .where((String n) => n.isNotEmpty)
          .toList();
      if (names.isNotEmpty) {
        return names.join(', ');
      }
    }
    return contactName?.trim() ?? '';
  }

  TransactionItemModel copyWith({
    List<SplitShareItemModel>? splitShares,
    List<TagModel>? tags,
  }) =>
      TransactionItemModel(
        id: id,
        trxType: trxType,
        totalWalletAmount: totalWalletAmount,
        pureConsumptionAmount: pureConsumptionAmount,
        note: note,
        trxDate: trxDate,
        description: description,
        receiptImagePath: receiptImagePath,
        walletId: walletId,
        walletName: walletName,
        targetWalletId: targetWalletId,
        targetWalletName: targetWalletName,
        categoryId: categoryId,
        categoryName: categoryName,
        categoryIcon: categoryIcon,
        categoryColor: categoryColor,
        contactId: contactId,
        contactName: contactName,
        linkedDebtId: linkedDebtId,
        linkedDebtPrincipal: linkedDebtPrincipal,
        linkedDebtRemaining: linkedDebtRemaining,
        dueDate: dueDate,
        hasInstallments: hasInstallments,
        isPaymentTransaction: isPaymentTransaction,
        paymentAmountTotal: paymentAmountTotal,
        splitShares: splitShares ?? this.splitShares,
        tags: tags ?? this.tags,
      );

  @override
  List<Object?> get props => <Object?>[
        id,
        walletId,
        walletName,
        targetWalletId,
        targetWalletName,
        categoryId,
        categoryName,
        categoryIcon,
        categoryColor,
        trxType,
        totalWalletAmount,
        pureConsumptionAmount,
        note,
        description,
        receiptImagePath,
        trxDate,
        contactId,
        contactName,
        linkedDebtId,
        linkedDebtPrincipal,
        linkedDebtRemaining,
        dueDate,
        hasInstallments,
        isPaymentTransaction,
        paymentAmountTotal,
        splitShares,
        tags,
      ];
}

/// Pengelompokan transaksi per tanggal (Gaya Money Manager Realbyte).
class DailyTransactionGroupModel extends Equatable {
  const DailyTransactionGroupModel({
    required this.date,
    required this.isoDate,
    required this.totalIncome,
    required this.totalPureExpense,
    required this.items,
  });

  final DateTime date;
  final String isoDate;
  final int totalIncome;
  final int totalPureExpense;
  final List<TransactionItemModel> items;

  @override
  List<Object?> get props => <Object?>[
        date,
        isoDate,
        totalIncome,
        totalPureExpense,
        items,
      ];
}

/// Rincian mingguan di dalam satu bulan (Sub-Tab Bulanan).
class WeeklyBreakdownModel extends Equatable {
  const WeeklyBreakdownModel({
    required this.weekNumber,
    required this.startDay,
    required this.endDay,
    required this.totalIncome,
    required this.totalPureExpense,
    this.mutationCount = 0,
  });

  final int weekNumber;
  final int startDay;
  final int endDay;
  final int totalIncome;
  final int totalPureExpense;
  final int mutationCount;

  int get netDifference => totalIncome - totalPureExpense;
  bool get hasMutationOnly =>
      totalIncome == 0 && totalPureExpense == 0 && mutationCount > 0;

  @override
  List<Object?> get props => <Object?>[
        weekNumber,
        startDay,
        endDay,
        totalIncome,
        totalPureExpense,
        mutationCount,
      ];
}

/// Rekapitulasi per bulan dalam satu tahun (Sub-Tab Bulanan).
class MonthlySummaryModel extends Equatable {
  const MonthlySummaryModel({
    required this.year,
    required this.month,
    required this.totalIncome,
    required this.totalPureExpense,
    required this.weeks,
    this.mutationCount = 0,
  });

  final int year;
  final int month;
  final int totalIncome;
  final int totalPureExpense;
  final List<WeeklyBreakdownModel> weeks;
  final int mutationCount;

  int get netDifference => totalIncome - totalPureExpense;
  bool get hasActivity =>
      totalIncome > 0 || totalPureExpense > 0 || mutationCount > 0;
  bool get hasMutationOnly =>
      totalIncome == 0 && totalPureExpense == 0 && mutationCount > 0;

  @override
  List<Object?> get props => <Object?>[
        year,
        month,
        totalIncome,
        totalPureExpense,
        weeks,
        mutationCount,
      ];
}

/// Opsi kontak teman untuk pemilih kontekstual Piutang / Hutang / Talangan.
class ContactOptionModel extends Equatable {
  const ContactOptionModel({
    required this.id,
    required this.name,
    required this.netBalance,
    required this.trustBadge,
  });

  factory ContactOptionModel.fromMap(
    Map<String, Object?> map, {
    DateTime? referenceDate,
  }) {
    String resolvedBadge = (map['trust_badge'] as String?) ?? 'GOOD';
    if (map.containsKey('late_count') || map.containsKey('earliest_due_date')) {
      final int lateCount = (map['late_count'] as int?) ?? 0;
      final String? earliestDue = map['earliest_due_date'] as String?;
      int overdueDays = 0;
      if (earliestDue != null && earliestDue.isNotEmpty) {
        final DateTime? due = DateTime.tryParse(earliestDue);
        if (due != null) {
          final DateTime now = referenceDate ?? DateTime.now();
          final DateTime today = DateTime(now.year, now.month, now.day);
          final DateTime dueDay = DateTime(due.year, due.month, due.day);
          final int diff = today.difference(dueDay).inDays;
          if (diff > 0) {
            overdueDays = diff;
          }
        }
      }
      if (overdueDays > 7 || lateCount > 2) {
        resolvedBadge = 'WARNING';
      } else if (overdueDays >= 1) {
        resolvedBadge = 'LATE';
      } else {
        resolvedBadge = 'GOOD';
      }
    }

    return ContactOptionModel(
      id: (map['id'] as int?) ?? 0,
      name: (map['name'] as String?) ?? '',
      netBalance: (map['net_balance'] as int?) ?? 0,
      trustBadge: resolvedBadge,
    );
  }

  final int id;
  final String name;
  final int netBalance;
  final String trustBadge;

  @override
  List<Object?> get props => <Object?>[id, name, netBalance, trustBadge];
}

