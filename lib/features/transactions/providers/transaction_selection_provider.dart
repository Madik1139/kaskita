import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/transaction_model.dart';

/// Mengelola state mode pilih banyak (multi-select) untuk catatan transaksi
/// di Beranda (sub-tab Harian dan Kalender).
final NotifierProvider<TransactionSelectionNotifier, Set<int>>
    transactionSelectionProvider =
    NotifierProvider<TransactionSelectionNotifier, Set<int>>(
  TransactionSelectionNotifier.new,
);

class TransactionSelectionNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() => <int>{};

  static bool isSelectable(TransactionItemModel item) =>
      !item.isPaymentTransaction && !item.hasInstallments;

  static bool isBulkEditable(TransactionItemModel item) {
    if (item.isPaymentTransaction || item.hasInstallments) {
      return false;
    }
    final bool isNonCashAutoNetting = item.walletId == null &&
        (item.trxType == 'RECEIVABLE_OUT' || item.trxType == 'DEBT_IN');
    if (isNonCashAutoNetting) {
      return false;
    }
    return item.trxType == 'EXPENSE' ||
        item.trxType == 'INCOME' ||
        item.trxType == 'RECEIVABLE_OUT' ||
        item.trxType == 'DEBT_IN';
  }

  void enterWith(int transactionId) {
    state = <int>{...state, transactionId};
  }

  void toggle(int transactionId) {
    final Set<int> next = <int>{...state};
    if (!next.remove(transactionId)) {
      next.add(transactionId);
    }
    state = next;
  }

  void selectAll(Iterable<int> transactionIds) {
    state = transactionIds.toSet();
  }

  void clear() {
    if (state.isNotEmpty) {
      state = <int>{};
    }
  }
}

