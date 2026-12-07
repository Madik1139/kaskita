import 'dart:math' as math;
import 'package:sqflite/sqflite.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_formatter.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/data/transaction_rollback_helper.dart';

/// Helper SQLite untuk operasi Auto-Netting dan Rollback Pembatalan Cicilan.
class DebtSettlementHelper {
  DebtSettlementHelper._();

  static Future<int?> resolveExpenseCategoryId(
    Transaction txn,
    int? preferredCategoryId,
  ) async {
    if (preferredCategoryId != null) {
      final List<Map<String, Object?>> validCat = await txn.query(
        'categories',
        columns: <String>['id'],
        where: "id = ? AND type = 'EXPENSE'",
        whereArgs: <Object>[preferredCategoryId],
        limit: 1,
      );
      if (validCat.isNotEmpty) {
        return preferredCategoryId;
      }
    }
    final List<Map<String, Object?>> fallbackCats = await txn.query(
      'categories',
      columns: <String>['id'],
      where: "type = 'EXPENSE'",
      orderBy: 'is_default DESC, id ASC',
      limit: 1,
    );
    return fallbackCats.isNotEmpty ? fallbackCats.first['id'] as int? : null;
  }

  static Future<int?> insertSettlementTransactionInTxn({
    required Transaction txn,
    required String debtType,
    required int amount,
    required String settlementMethod,
    required String isoDate,
    required String cleanNote,
    int? walletId,
    required bool recordTreatAsPersonalExpense,
    int? treatExpenseCategoryId,
  }) async {
    if (settlementMethod == 'CASH' && walletId != null) {
      final int currentBalance = await TransactionRollbackHelper.getWalletBalance(
        txn,
        walletId,
        requireActive: true,
      );
      if (debtType == 'PAYABLE' && currentBalance < amount) {
        throw const AppException(AppErrorCode.insufficientWalletBalance);
      }
      final int nextBalance = debtType == 'RECEIVABLE'
          ? currentBalance + amount
          : currentBalance - amount;
      await TransactionRollbackHelper.updateWalletBalance(
        txn,
        walletId,
        nextBalance,
      );
      return txn.insert('transactions', <String, Object?>{
        'wallet_id': walletId,
        'target_wallet_id': null,
        'category_id': null,
        'trx_type':
            debtType == 'RECEIVABLE' ? 'RECEIVABLE_SETTLE' : 'PAYABLE_SETTLE',
        'total_wallet_amount': amount,
        'pure_consumption_amount': 0,
        'note': cleanNote,
        'trx_date': isoDate,
      });
    }
    if (settlementMethod == 'ITEM_TREAT' && recordTreatAsPersonalExpense) {
      final int? resolvedCategoryId =
          await resolveExpenseCategoryId(txn, treatExpenseCategoryId);
      return txn.insert('transactions', <String, Object?>{
        'wallet_id': null,
        'target_wallet_id': null,
        'category_id': resolvedCategoryId,
        'trx_type': 'EXPENSE',
        'total_wallet_amount': 0,
        'pure_consumption_amount': amount,
        'note': cleanNote,
        'trx_date': isoDate,
      });
    }
    if (settlementMethod == 'ITEM_TREAT') {
      return txn.insert('transactions', <String, Object?>{
        'wallet_id': null,
        'target_wallet_id': null,
        'category_id': null,
        'trx_type':
            debtType == 'RECEIVABLE' ? 'RECEIVABLE_SETTLE' : 'PAYABLE_SETTLE',
        'total_wallet_amount': 0,
        'pure_consumption_amount': 0,
        'note': cleanNote,
        'trx_date': isoDate,
      });
    }
    return null;
  }

  static Future<void> executeAutoNettingInTxn({
    required Transaction txn,
    required int contactId,
    required String newDebtType,
    required int amount,
    required DateTime date,
    int? walletId,
    String? note,
    DateTime? dueDate,
  }) async {
    if (amount <= 0) {
      throw const AppException(AppErrorCode.amountMustBePositive);
    }
    final String oppositeDebtType =
        newDebtType == 'RECEIVABLE' ? 'PAYABLE' : 'RECEIVABLE';
    final String isoDate = DateFormatter.toIsoDate(date);
    final String cleanNote = (note != null && note.trim().isNotEmpty)
        ? note.trim()
        : 'Potong Saldo Silang (Auto-Netting)';

    if (walletId != null) {
      final int currentWalletBalance =
          await TransactionRollbackHelper.getWalletBalance(
        txn,
        walletId,
        requireActive: true,
      );
      final bool isOutflow = newDebtType == 'RECEIVABLE';
      if (isOutflow && currentWalletBalance < amount) {
        throw const AppException(AppErrorCode.insufficientWalletBalance);
      }
      final int nextWalletBalance = isOutflow
          ? currentWalletBalance - amount
          : currentWalletBalance + amount;
      await TransactionRollbackHelper.updateWalletBalance(
        txn,
        walletId,
        nextWalletBalance,
      );
    }

    final List<Map<String, Object?>> oppositeDebts = await txn.query(
      'debts',
      where: "contact_id = ? AND debt_type = ? AND status != 'PAID'",
      whereArgs: <Object>[contactId, oppositeDebtType],
      orderBy: 'created_at ASC, id ASC',
    );

    int totalOppositeAvailable = 0;
    for (final Map<String, Object?> row in oppositeDebts) {
      totalOppositeAvailable += (row['remaining_amount'] as int?) ?? 0;
    }
    final int offsetTotal = math.min(amount, totalOppositeAvailable);

    int? settleTrxId;
    if (offsetTotal > 0) {
      settleTrxId = await txn.insert('transactions', <String, Object?>{
        'wallet_id': walletId,
        'target_wallet_id': null,
        'category_id': null,
        'trx_type': newDebtType == 'RECEIVABLE'
            ? 'PAYABLE_SETTLE'
            : 'RECEIVABLE_SETTLE',
        'total_wallet_amount': walletId != null ? offsetTotal : 0,
        'pure_consumption_amount': 0,
        'note': cleanNote,
        'trx_date': isoDate,
      });
    }

    int remainingToOffset = amount;
    int newLateIncidents = 0;
    for (final Map<String, Object?> row in oppositeDebts) {
      if (remainingToOffset <= 0) {
        break;
      }
      final int debtId = (row['id'] as int?) ?? 0;
      final int currentRem = (row['remaining_amount'] as int?) ?? 0;
      final int offsetAmount = math.min(remainingToOffset, currentRem);
      if (offsetAmount <= 0) {
        continue;
      }
      final int nextRem = currentRem - offsetAmount;
      final String nextStatus = nextRem == 0 ? 'PAID' : 'PARTIAL';

      await txn.update(
        'debts',
        <String, Object?>{
          'remaining_amount': nextRem,
          'status': nextStatus,
        },
        where: 'id = ?',
        whereArgs: <Object>[debtId],
      );

      await txn.insert('debt_payments', <String, Object?>{
        'debt_id': debtId,
        'payment_transaction_id': settleTrxId,
        'settlement_method': 'AUTO_NETTING',
        'amount_paid': offsetAmount,
        'payment_date': isoDate,
        'note': cleanNote,
      });

      final String? dueStr = row['due_date'] as String?;
      if (oppositeDebtType == 'RECEIVABLE' &&
          nextStatus == 'PAID' &&
          dueStr != null &&
          dueStr.isNotEmpty &&
          isoDate.compareTo(dueStr) > 0) {
        newLateIncidents++;
      }

      remainingToOffset -= offsetAmount;
    }

    if (newLateIncidents > 0) {
      await txn.rawUpdate(
        'UPDATE contacts SET late_count = late_count + ? WHERE id = ?',
        <Object>[newLateIncidents, contactId],
      );
    }

    if (remainingToOffset > 0) {
      final int excessTrxId = await txn.insert('transactions', <String, Object?>{
        'wallet_id': walletId,
        'target_wallet_id': null,
        'category_id': null,
        'trx_type': newDebtType == 'RECEIVABLE'
            ? 'RECEIVABLE_OUT'
            : 'DEBT_IN',
        'total_wallet_amount': walletId != null ? remainingToOffset : 0,
        'pure_consumption_amount': 0,
        'note': cleanNote,
        'trx_date': isoDate,
      });

      await txn.insert('debts', <String, Object?>{
        'contact_id': contactId,
        'source_transaction_id': excessTrxId,
        'debt_type': newDebtType,
        'principal_amount': remainingToOffset,
        'remaining_amount': remainingToOffset,
        'status': 'UNPAID',
        'due_date': dueDate != null ? DateFormatter.toIsoDate(dueDate) : null,
        'note': cleanNote,
      });
    }

    await TransactionRepository.recalculateContactBalance(txn, contactId);
  }

  static Future<void> cancelPaymentInTxn(
    Transaction txn,
    int paymentId,
  ) async {
    final List<Map<String, Object?>> payRows = await txn.query(
      'debt_payments',
      where: 'id = ?',
      whereArgs: <Object>[paymentId],
      limit: 1,
    );
    if (payRows.isEmpty) {
      return;
    }

    final Map<String, Object?> pay = payRows.first;
    final int debtId = (pay['debt_id'] as int?) ?? 0;
    final int amountPaid = (pay['amount_paid'] as int?) ?? 0;
    final int? payTrxId = pay['payment_transaction_id'] as int?;
    final String paymentDate = (pay['payment_date'] as String?) ?? '';

    final List<Map<String, Object?>> debtRows = await txn.query(
      'debts',
      where: 'id = ?',
      whereArgs: <Object>[debtId],
      limit: 1,
    );
    if (debtRows.isEmpty) {
      return;
    }
    final Map<String, Object?> debt = debtRows.first;
    final int contactId = (debt['contact_id'] as int?) ?? 0;
    final String debtType = (debt['debt_type'] as String?) ?? 'RECEIVABLE';
    final String prevStatus = (debt['status'] as String?) ?? 'UNPAID';
    final String? dueStr = debt['due_date'] as String?;
    final int principal = (debt['principal_amount'] as int?) ?? 0;
    final int currentRem = (debt['remaining_amount'] as int?) ?? 0;
    final int restoredRem = math.min(principal, currentRem + amountPaid);

    if (payTrxId != null) {
      final List<Map<String, Object?>> trxRows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: <Object>[payTrxId],
        limit: 1,
      );
      if (trxRows.isNotEmpty) {
        final Map<String, Object?> trx = trxRows.first;
        final int? walletId = trx['wallet_id'] as int?;
        final String trxType = (trx['trx_type'] as String?) ?? '';
        final int currentTrxAmt = (trx['total_wallet_amount'] as int?) ?? 0;
        final int currentPureAmt =
            (trx['pure_consumption_amount'] as int?) ?? 0;

        if (walletId != null && amountPaid > 0) {
          final List<Map<String, Object?>> wRows = await txn.query(
            'wallets',
            where: 'id = ?',
            whereArgs: <Object>[walletId],
            limit: 1,
          );
          if (wRows.isNotEmpty) {
            final int wBal = (wRows.first['current_balance'] as int?) ?? 0;
            if (trxType == 'RECEIVABLE_SETTLE' && wBal < amountPaid) {
              throw const AppException(AppErrorCode.insufficientWalletBalance);
            }
            final int nextWBal = trxType == 'RECEIVABLE_SETTLE'
                ? wBal - amountPaid
                : wBal + amountPaid;
            await txn.update(
              'wallets',
              <String, Object?>{'current_balance': nextWBal},
              where: 'id = ?',
              whereArgs: <Object>[walletId],
            );
          }
        }

        final List<Map<String, Object?>> otherUses = await txn.query(
          'debt_payments',
          where: 'payment_transaction_id = ? AND id != ?',
          whereArgs: <Object>[payTrxId, paymentId],
          limit: 1,
        );

        if (otherUses.isEmpty) {
          await txn.delete(
            'transactions',
            where: 'id = ?',
            whereArgs: <Object>[payTrxId],
          );
        } else {
          final Map<String, Object?> updates = <String, Object?>{
            'total_wallet_amount': math.max(0, currentTrxAmt - amountPaid),
          };
          if (trxType == 'EXPENSE' && currentPureAmt > 0) {
            updates['pure_consumption_amount'] =
                math.max(0, currentPureAmt - amountPaid);
          }
          await txn.update(
            'transactions',
            updates,
            where: 'id = ?',
            whereArgs: <Object>[payTrxId],
          );
        }
      }
    }

    await txn.update(
      'debts',
      <String, Object?>{
        'remaining_amount': restoredRem,
        'status': restoredRem == principal ? 'UNPAID' : 'PARTIAL',
      },
      where: 'id = ?',
      whereArgs: <Object>[debtId],
    );

    await txn.delete(
      'debt_payments',
      where: 'id = ?',
      whereArgs: <Object>[paymentId],
    );

    if (debtType == 'RECEIVABLE' &&
        prevStatus == 'PAID' &&
        dueStr != null &&
        dueStr.isNotEmpty &&
        paymentDate.isNotEmpty &&
        paymentDate.compareTo(dueStr) > 0) {
      await txn.rawUpdate(
        'UPDATE contacts SET late_count = MAX(0, late_count - 1) WHERE id = ?',
        <Object>[contactId],
      );
    }

    await TransactionRepository.recalculateContactBalance(txn, contactId);
  }
}

