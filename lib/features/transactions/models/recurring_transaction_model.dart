import 'package:equatable/equatable.dart';

/// Entitas Transaksi Berulang / Tagihan Rutin bulanan (`recurring_transactions`).
class RecurringTransactionModel extends Equatable {
  const RecurringTransactionModel({
    required this.id,
    required this.title,
    required this.trxType,
    required this.walletId,
    required this.amount,
    required this.dayOfMonth,
    this.categoryId,
    this.walletName,
    this.categoryName,
    this.isActive = true,
    this.lastRecordedYm,
  });

  factory RecurringTransactionModel.fromJoinedMap(Map<String, Object?> map) {
    return RecurringTransactionModel(
      id: (map['id'] as int?) ?? 0,
      title: (map['title'] as String?) ?? '',
      trxType: (map['trx_type'] as String?) ?? 'EXPENSE',
      walletId: (map['wallet_id'] as int?) ?? 0,
      categoryId: map['category_id'] as int?,
      walletName: map['wallet_name'] as String?,
      categoryName: map['category_name'] as String?,
      amount: (map['amount'] as int?) ?? 0,
      dayOfMonth: (map['day_of_month'] as int?) ?? 1,
      isActive: ((map['is_active'] as int?) ?? 1) == 1,
      lastRecordedYm: map['last_recorded_ym'] as String?,
    );
  }

  final int id;
  final String title;
  final String trxType;
  final int walletId;
  final int? categoryId;
  final String? walletName;
  final String? categoryName;
  final int amount;
  final int dayOfMonth;
  final bool isActive;
  final String? lastRecordedYm;

  static String formatYm(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

  bool isRecordedInMonth(DateTime now) => lastRecordedYm == formatYm(now);

  bool isDueThisMonth(DateTime now) {
    if (!isActive || isRecordedInMonth(now)) {
      return false;
    }
    return now.day >= dayOfMonth;
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        title,
        trxType,
        walletId,
        categoryId,
        walletName,
        categoryName,
        amount,
        dayOfMonth,
        isActive,
        lastRecordedYm,
      ];
}
