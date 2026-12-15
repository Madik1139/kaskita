import 'package:sqflite/sqflite.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/transaction_model.dart';

/// Helper internal SQLite untuk rollback transaksi, validasi saldo dompet,
/// serta resolusi/rekalkulasi saldo bersih kontak saat edit atau hapus.
class TransactionRollbackHelper {
  TransactionRollbackHelper._();

  static List<SplitShareItemModel> resolveEffectiveSplitShares({
    required bool isSplitTalangan,
    required List<SplitShareItemModel> splitShares,
    required int friendShareAmount,
    required int? contactId,
    required String? newContactName,
  }) {
    if (!isSplitTalangan) {
      return const <SplitShareItemModel>[];
    }
    if (splitShares.isNotEmpty) {
      for (final SplitShareItemModel s in splitShares) {
        if (s.amount <= 0) {
          throw const AppException(AppErrorCode.amountMustBePositive);
        }
        if (s.contactId == null && s.contactName.trim().isEmpty) {
          throw const AppException(AppErrorCode.contactRequired);
        }
      }
      return splitShares;
    }
    if (contactId == null && (newContactName == null || newContactName.trim().isEmpty)) {
      throw const AppException(AppErrorCode.contactRequired);
    }
    return <SplitShareItemModel>[
      SplitShareItemModel(
        contactId: contactId,
        contactName: newContactName?.trim() ?? '',
        amount: friendShareAmount,
      ),
    ];
  }

  static int computePureConsumption({
    required String trxType,
    required int totalWalletAmount,
    required bool isSplitTalangan,
    required int friendShareAmount,
  }) {
    if (trxType == 'EXPENSE') {
      if (isSplitTalangan) {
        if (friendShareAmount <= 0) {
          throw const AppException(AppErrorCode.amountMustBePositive);
        }
        if (friendShareAmount > totalWalletAmount) {
          throw const AppException(AppErrorCode.splitAmountExceedsTotal);
        }
        return totalWalletAmount - friendShareAmount;
      }
      return totalWalletAmount;
    }
    if (trxType == 'INCOME') {
      return totalWalletAmount;
    }
    return 0;
  }

  static Future<String?> rollbackAndDeleteInTxn(
    Transaction txn,
    int transactionId,
  ) async {
    final List<Map<String, Object?>> trxRows = await txn.query(
      'transactions',
      where: 'id = ?',
      whereArgs: <Object>[transactionId],
      limit: 1,
    );
    if (trxRows.isEmpty) {
      return null;
    }

    final Map<String, Object?> trx = trxRows.first;
    final String? deletedReceiptPath = trx['receipt_image_path'] as String?;
    final String trxType = (trx['trx_type'] as String?) ?? 'EXPENSE';
    final int? walletId = trx['wallet_id'] as int?;
    final int? targetWalletId = trx['target_wallet_id'] as int?;
    final int amount = (trx['total_wallet_amount'] as int?) ?? 0;

    final List<Map<String, Object?>> linkedDebts = await txn.query(
      'debts',
      where: 'source_transaction_id = ?',
      whereArgs: <Object>[transactionId],
    );

    final Set<int> affectedContactIds = <int>{};
    for (final Map<String, Object?> debt in linkedDebts) {
      final int debtId = (debt['id'] as int?) ?? 0;
      final int principal = (debt['principal_amount'] as int?) ?? 0;
      final int remaining = (debt['remaining_amount'] as int?) ?? 0;
      final int? cId = debt['contact_id'] as int?;
      if (cId != null) {
        affectedContactIds.add(cId);
      }

      final List<Map<String, Object?>> payments = await txn.query(
        'debt_payments',
        where: 'debt_id = ?',
        whereArgs: <Object>[debtId],
        limit: 1,
      );
      if (payments.isNotEmpty || remaining < principal) {
        throw const AppException(
          AppErrorCode.transactionLockedHasInstallments,
        );
      }
    }

    final List<Map<String, Object?>> asPayment = await txn.query(
      'debt_payments',
      where: 'payment_transaction_id = ?',
      whereArgs: <Object>[transactionId],
      limit: 1,
    );
    if (asPayment.isNotEmpty) {
      throw const AppException(AppErrorCode.transactionLockedHasInstallments);
    }

    if (walletId != null && amount > 0) {
      final int currentBal = await getWalletBalance(
        txn,
        walletId,
        requireActive: true,
        archivedErrorCode: AppErrorCode.walletArchivedLocked,
      );
      if (trxType == 'EXPENSE' ||
          trxType == 'RECEIVABLE_OUT' ||
          trxType == 'PAYABLE_SETTLE') {
        await updateWalletBalance(txn, walletId, currentBal + amount);
      } else if (trxType == 'INCOME' ||
          trxType == 'DEBT_IN' ||
          trxType == 'RECEIVABLE_SETTLE') {
        await updateWalletBalance(txn, walletId, currentBal - amount);
      } else if (trxType == 'TRANSFER' && targetWalletId != null) {
        final int targetBal = await getWalletBalance(
          txn,
          targetWalletId,
          requireActive: true,
          archivedErrorCode: AppErrorCode.walletArchivedLocked,
        );
        await updateWalletBalance(txn, walletId, currentBal + amount);
        await updateWalletBalance(txn, targetWalletId, targetBal - amount);
      }
    }

    await txn.delete(
      'debts',
      where: 'source_transaction_id = ?',
      whereArgs: <Object>[transactionId],
    );
    await txn.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: <Object>[transactionId],
    );

    for (final int cId in affectedContactIds) {
      await recalculateContactBalance(txn, cId);
    }
    return deletedReceiptPath;
  }

  static Future<int> getWalletBalance(
    Transaction txn,
    int walletId, {
    bool requireActive = false,
    AppErrorCode archivedErrorCode = AppErrorCode.walletRequired,
  }) async {
    final List<Map<String, Object?>> rows = await txn.query(
      'wallets',
      columns: <String>['current_balance', 'is_archived'],
      where: 'id = ?',
      whereArgs: <Object>[walletId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppException(AppErrorCode.walletRequired);
    }
    final bool isArchived = ((rows.first['is_archived'] as int?) ?? 0) != 0;
    if (requireActive && isArchived) {
      throw AppException(archivedErrorCode);
    }
    return (rows.first['current_balance'] as int?) ?? 0;
  }

  static Future<void> updateWalletBalance(
    Transaction txn,
    int walletId,
    int nextBalance,
  ) async {
    await txn.update(
      'wallets',
      <String, Object?>{'current_balance': nextBalance},
      where: 'id = ?',
      whereArgs: <Object>[walletId],
    );
  }

  static Future<int> resolveOrCreateContact(
    Transaction txn, {
    int? contactId,
    String? newContactName,
  }) async {
    if (contactId != null) {
      return contactId;
    }
    final String trimmed = (newContactName ?? '').trim();
    if (trimmed.isEmpty) {
      throw const AppException(AppErrorCode.contactRequired);
    }

    final List<Map<String, Object?>> existing = await txn.query(
      'contacts',
      where: 'LOWER(name) = ?',
      whereArgs: <Object>[trimmed.toLowerCase()],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return (existing.first['id'] as int?) ?? 1;
    }

    return txn.insert('contacts', <String, Object?>{
      'name': trimmed,
      'phone_note': '',
      'net_balance': 0,
      'trust_badge': 'GOOD',
      'late_count': 0,
    });
  }

  static Future<void> recalculateContactBalance(
    DatabaseExecutor txn,
    int contactId,
  ) async {
    final List<Map<String, Object?>> openDebts = await txn.query(
      'debts',
      where: "contact_id = ? AND status != 'PAID'",
      whereArgs: <Object>[contactId],
    );

    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    int receivable = 0;
    int payable = 0;
    int maxOverdueDays = 0;
    for (final Map<String, Object?> row in openDebts) {
      final int rem = (row['remaining_amount'] as int?) ?? 0;
      if (row['debt_type'] == 'RECEIVABLE') {
        receivable += rem;
        final String? dueStr = row['due_date'] as String?;
        if (dueStr != null && dueStr.isNotEmpty) {
          final DateTime? due = DateTime.tryParse(dueStr);
          if (due != null) {
            final int diff =
                today.difference(DateTime(due.year, due.month, due.day)).inDays;
            if (diff > maxOverdueDays) {
              maxOverdueDays = diff;
            }
          }
        }
      } else {
        payable += rem;
      }
    }

    // Hitung ulang late_count secara deterministik dari riwayat pelunasan
    // piutang PAID yang tanggal pembayaran terakhirnya melewati jatuh tempo.
    final List<Map<String, Object?>> lateRows = await txn.rawQuery(
      '''
      SELECT COUNT(*) AS late_cnt
      FROM debts d
      WHERE d.contact_id = ?
        AND d.debt_type = 'RECEIVABLE'
        AND d.status = 'PAID'
        AND d.due_date IS NOT NULL
        AND d.due_date != ''
        AND (
          SELECT substr(MAX(dp.payment_date), 1, 10)
          FROM debt_payments dp
          WHERE dp.debt_id = d.id
        ) > substr(d.due_date, 1, 10)
      ''',
      <Object>[contactId],
    );
    final int lateCount = lateRows.isNotEmpty
        ? ((lateRows.first['late_cnt'] as int?) ?? 0)
        : 0;
    final String trustBadge = (maxOverdueDays > 7 || lateCount > 2)
        ? 'WARNING'
        : (maxOverdueDays >= 1 ? 'LATE' : 'GOOD');

    await txn.update(
      'contacts',
      <String, Object?>{
        'net_balance': receivable - payable,
        'late_count': lateCount,
        'trust_badge': trustBadge,
        'updated_at': now.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: <Object>[contactId],
    );
  }

  static String resolveDefaultNote({
    required String? rawNote,
    required String trxType,
    required bool isSplitTalangan,
    required String? newContactName,
  }) {
    final String trimmed = (rawNote ?? '').trim();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
    final String contactSuffix =
        (newContactName != null && newContactName.trim().isNotEmpty)
            ? ' (${newContactName.trim()})'
            : '';
    if (isSplitTalangan) {
      return 'Pengeluaran + Talangan$contactSuffix';
    }
    switch (trxType) {
      case 'INCOME':
        return 'Pemasukan Kas';
      case 'RECEIVABLE_OUT':
        return 'Pinjamkan ke Teman$contactSuffix';
      case 'DEBT_IN':
        return 'Pinjam dari Teman$contactSuffix';
      default:
        return 'Pengeluaran Kas';
    }
  }

  static Future<int> writeTransactionAndDebtInTxn(
    Transaction txn, {
    int? fixedTransactionId,
    String? fixedCreatedAt,
    int? fixedDebtId,
    String? fixedDebtCreatedAt,
    required String trxType,
    required int walletId,
    required int totalWalletAmount,
    required int pureConsumption,
    required DateTime trxDate,
    bool includeTime = true,
    int? categoryId,
    String? note,
    String? description,
    String? receiptImagePath,
    required bool isSplitTalangan,
    required int friendShareAmount,
    List<SplitShareItemModel> splitShares = const <SplitShareItemModel>[],
    int? contactId,
    String? newContactName,
    DateTime? dueDate,
  }) async {
    final int currentWalletBalance = await getWalletBalance(
      txn,
      walletId,
      requireActive: true,
    );
    final bool isOutflow =
        trxType == 'EXPENSE' || trxType == 'RECEIVABLE_OUT';

    final int nextWalletBalance = isOutflow
        ? currentWalletBalance - totalWalletAmount
        : currentWalletBalance + totalWalletAmount;
    await updateWalletBalance(txn, walletId, nextWalletBalance);

    final String cleanNote = resolveDefaultNote(
      rawNote: note,
      trxType: trxType,
      isSplitTalangan: isSplitTalangan,
      newContactName: newContactName,
    );

    final String? trimmedDescription = description?.trim();
    final String? cleanDescription =
        (trimmedDescription != null && trimmedDescription.isNotEmpty)
            ? trimmedDescription
            : null;

    final Map<String, Object?> payload = <String, Object?>{
      'id': ?fixedTransactionId,
      'wallet_id': walletId,
      'target_wallet_id': null,
      'category_id':
          (trxType == 'EXPENSE' || trxType == 'INCOME') ? categoryId : null,
      'trx_type': trxType,
      'total_wallet_amount': totalWalletAmount,
      'pure_consumption_amount': pureConsumption,
      'note': cleanNote,
      'description': cleanDescription,
      'receipt_image_path': receiptImagePath,
      'trx_date': includeTime
          ? DateFormatter.toIsoDateTime(trxDate)
          : DateFormatter.toIsoDate(trxDate),
      'created_at': ?fixedCreatedAt,
    };
    final int trxId = await txn.insert('transactions', payload);

    if (isSplitTalangan) {
      final List<SplitShareItemModel> shares = resolveEffectiveSplitShares(
        isSplitTalangan: true,
        splitShares: splitShares,
        friendShareAmount: friendShareAmount,
        contactId: contactId,
        newContactName: newContactName,
      );
      final Map<int, int> mergedByContact = <int, int>{};
      for (final SplitShareItemModel share in shares) {
        final int resolvedContactId = await resolveOrCreateContact(
          txn,
          contactId: share.contactId,
          newContactName: share.contactName,
        );
        mergedByContact[resolvedContactId] =
            (mergedByContact[resolvedContactId] ?? 0) + share.amount;
      }
      final bool singleDebt = mergedByContact.length == 1;
      for (final MapEntry<int, int> entry in mergedByContact.entries) {
        await txn.insert('debts', <String, Object?>{
          if (singleDebt) 'id': ?fixedDebtId,
          'contact_id': entry.key,
          'source_transaction_id': trxId,
          'debt_type': 'RECEIVABLE',
          'principal_amount': entry.value,
          'remaining_amount': entry.value,
          'status': 'UNPAID',
          'due_date': dueDate != null ? DateFormatter.toIsoDate(dueDate) : null,
          'note': cleanNote,
          if (singleDebt) 'created_at': ?fixedDebtCreatedAt,
        });
        await recalculateContactBalance(txn, entry.key);
      }
    } else if (trxType == 'RECEIVABLE_OUT' || trxType == 'DEBT_IN') {
      final int resolvedContactId = await resolveOrCreateContact(
        txn,
        contactId: contactId,
        newContactName: newContactName,
      );
      final String debtType = trxType == 'DEBT_IN' ? 'PAYABLE' : 'RECEIVABLE';

      await txn.insert('debts', <String, Object?>{
        'id': ?fixedDebtId,
        'contact_id': resolvedContactId,
        'source_transaction_id': trxId,
        'debt_type': debtType,
        'principal_amount': totalWalletAmount,
        'remaining_amount': totalWalletAmount,
        'status': 'UNPAID',
        'due_date':
            dueDate != null ? DateFormatter.toIsoDate(dueDate) : null,
        'note': cleanNote,
        'created_at': ?fixedDebtCreatedAt,
      });

      await recalculateContactBalance(txn, resolvedContactId);
    }
    return trxId;
  }
}
