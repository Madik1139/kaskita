import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/transaction_model.dart';
import 'receipt_storage_service.dart';
import 'tag_repository.dart';
import 'transaction_rollback_helper.dart';

/// Repository SQLite untuk pencatatan transaksi cepat (< 5 detik),
/// Talangan Teman (Split Expense), dan Rollback Edit/Hapus.
class TransactionRepository {
  const TransactionRepository(
    this._dbHelper, {
    this.receiptStorage = const ReceiptStorageService(),
  });

  final DatabaseHelper _dbHelper;
  final ReceiptStorageService receiptStorage;

  Future<List<ContactOptionModel>> getContacts() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT
        c.id,
        c.name,
        c.net_balance,
        c.trust_badge,
        c.late_count,
        (SELECT MIN(d.due_date)
         FROM debts d
         WHERE d.contact_id = c.id
           AND d.status != 'PAID'
           AND d.debt_type = 'RECEIVABLE'
           AND d.due_date IS NOT NULL
           AND d.due_date != '') AS earliest_due_date
      FROM contacts c
      ORDER BY c.name COLLATE NOCASE ASC
    ''');
    return rows.map(ContactOptionModel.fromMap).toList();
  }

  /// Menyimpan transaksi baru (EXPENSE, Split Talangan, INCOME, RECEIVABLE_OUT, DEBT_IN)
  /// secara atomik di dalam satu transaksi database.
  Future<int> recordTransaction({
    required String trxType,
    required int walletId,
    required int totalWalletAmount,
    required DateTime trxDate,
    bool includeTime = true,
    int? categoryId,
    String? note,
    String? description,
    String? receiptImagePath,
    bool isSplitTalangan = false,
    int friendShareAmount = 0,
    List<SplitShareItemModel> splitShares = const <SplitShareItemModel>[],
    int? contactId,
    String? newContactName,
    DateTime? dueDate,
    List<int> tagIds = const <int>[],
  }) async {
    if (totalWalletAmount <= 0) {
      throw const AppException(AppErrorCode.amountMustBePositive);
    }
    if ((trxType == 'EXPENSE' || trxType == 'INCOME') && categoryId == null) {
      throw const AppException(AppErrorCode.categoryRequired);
    }

    final bool effectiveSplit = trxType == 'EXPENSE' && isSplitTalangan;
    final List<SplitShareItemModel> resolvedShares =
        TransactionRollbackHelper.resolveEffectiveSplitShares(
      isSplitTalangan: effectiveSplit,
      splitShares: splitShares,
      friendShareAmount: friendShareAmount,
      contactId: contactId,
      newContactName: newContactName,
    );
    final int effectiveFriendShare = effectiveSplit
        ? resolvedShares.fold<int>(
            0,
            (int sum, SplitShareItemModel s) => sum + s.amount,
          )
        : 0;

    final int pureConsumption =
        TransactionRollbackHelper.computePureConsumption(
      trxType: trxType,
      totalWalletAmount: totalWalletAmount,
      isSplitTalangan: effectiveSplit,
      friendShareAmount: effectiveFriendShare,
    );

    final bool requiresContact =
        trxType == 'RECEIVABLE_OUT' || trxType == 'DEBT_IN';
    if (requiresContact &&
        contactId == null &&
        (newContactName == null || newContactName.trim().isEmpty)) {
      throw const AppException(AppErrorCode.contactRequired);
    }

    final Database db = await _dbHelper.database;
    return db.transaction<int>((Transaction txn) async {
      final int trxId =
          await TransactionRollbackHelper.writeTransactionAndDebtInTxn(
        txn,
        trxType: trxType,
        walletId: walletId,
        totalWalletAmount: totalWalletAmount,
        pureConsumption: pureConsumption,
        trxDate: trxDate,
        includeTime: includeTime,
        categoryId: categoryId,
        note: note,
        description: description,
        receiptImagePath: ReceiptStorageService.sanitizeFileName(
          receiptImagePath,
        ),
        isSplitTalangan: effectiveSplit,
        friendShareAmount: effectiveFriendShare,
        splitShares: resolvedShares,
        contactId: contactId,
        newContactName: newContactName,
        dueDate: dueDate,
      );
      if (tagIds.isNotEmpty) {
        await TagRepository.setTagsForTransactionInTxn(txn, trxId, tagIds);
      }
      return trxId;
    });
  }

  /// Menghapus transaksi beserta rollback otomatis saldo dompet & hutang.
  /// Ditolak jika transaksi talangan/hutang sudah memiliki cicilan masuk.
  Future<void> deleteTransaction(int transactionId) async {
    final Database db = await _dbHelper.database;
    final String? deletedReceipt = await db.transaction<String?>(
      (Transaction txn) => TransactionRollbackHelper.rollbackAndDeleteInTxn(
        txn,
        transactionId,
      ),
    );
    if (deletedReceipt != null && deletedReceipt.isNotEmpty) {
      await receiptStorage.deleteReceiptImage(deletedReceipt);
    }
  }

  /// Menghapus banyak transaksi sekaligus secara atomik di dalam satu transaksi DB.
  /// Jika salah satu transaksi terkunci (mis. sudah punya cicilan / dompet diarsipkan),
  /// seluruh penghapusan dibatalkan agar saldo tetap konsisten.
  Future<void> bulkDeleteTransactions(List<int> transactionIds) async {
    if (transactionIds.isEmpty) {
      return;
    }
    final Database db = await _dbHelper.database;
    final List<String> deletedReceipts = await db.transaction<List<String>>(
      (Transaction txn) async {
        final List<String> receipts = <String>[];
        for (final int id in transactionIds.toSet()) {
          final String? receiptPath =
              await TransactionRollbackHelper.rollbackAndDeleteInTxn(txn, id);
          if (receiptPath != null && receiptPath.isNotEmpty) {
            receipts.add(receiptPath);
          }
        }
        return receipts;
      },
    );
    for (final String path in deletedReceipts) {
      await receiptStorage.deleteReceiptImage(path);
    }
  }

  /// Memperbarui tanggal, dompet, dan/atau kategori secara massal pada banyak transaksi
  /// di dalam satu transaksi database atomik.
  Future<void> bulkUpdateTransactions({
    required List<int> transactionIds,
    DateTime? newDate,
    int? newWalletId,
    int? newCategoryId,
  }) async {
    if (transactionIds.isEmpty) {
      return;
    }
    if (newDate == null && newWalletId == null && newCategoryId == null) {
      return;
    }

    final Database db = await _dbHelper.database;
    await db.transaction((Transaction txn) async {
      if (newWalletId != null) {
        await TransactionRollbackHelper.getWalletBalance(
          txn,
          newWalletId,
          requireActive: true,
        );
      }

      for (final int id in transactionIds.toSet()) {
        final List<Map<String, Object?>> rows = await txn.query(
          'transactions',
          where: 'id = ?',
          whereArgs: <Object>[id],
          limit: 1,
        );
        if (rows.isEmpty) {
          continue;
        }
        final Map<String, Object?> row = rows.first;
        final String trxType = (row['trx_type'] as String?) ?? 'EXPENSE';
        if (!_editableTrxTypes.contains(trxType)) {
          throw const AppException(AppErrorCode.transactionLockedHasInstallments);
        }
        final int? oldWalletId = row['wallet_id'] as int?;
        if (oldWalletId == null &&
            (trxType == 'RECEIVABLE_OUT' || trxType == 'DEBT_IN')) {
          throw const AppException(AppErrorCode.nonCashAutoNettingNotEditable);
        }

        final List<Map<String, Object?>> asPayment = await txn.query(
          'debt_payments',
          where: 'payment_transaction_id = ?',
          whereArgs: <Object>[id],
          limit: 1,
        );
        if (asPayment.isNotEmpty) {
          throw const AppException(
            AppErrorCode.transactionLockedHasInstallments,
          );
        }

        final Map<String, Object?> updates = <String, Object?>{};

        if (newDate != null) {
          final String existingDateStr = (row['trx_date'] as String?) ?? '';
          if (DateFormatter.hasExplicitTime(existingDateStr)) {
            final DateTime? parsedOld = DateTime.tryParse(existingDateStr);
            final DateTime combined = parsedOld != null
                ? DateFormatter.combineDateAndTime(
                    newDate,
                    parsedOld.hour,
                    parsedOld.minute,
                  )
                : newDate;
            updates['trx_date'] = DateFormatter.toIsoDateTime(combined);
          } else {
            updates['trx_date'] = DateFormatter.toIsoDate(newDate);
          }
        }

        if (newWalletId != null && oldWalletId != newWalletId) {
          final int amount = (row['total_wallet_amount'] as int?) ?? 0;
          final bool isOutflow =
              trxType == 'EXPENSE' || trxType == 'RECEIVABLE_OUT';
          if (oldWalletId != null && amount > 0) {
            final int oldBalance =
                await TransactionRollbackHelper.getWalletBalance(
              txn,
              oldWalletId,
              requireActive: true,
              archivedErrorCode: AppErrorCode.walletArchivedLocked,
            );
            await TransactionRollbackHelper.updateWalletBalance(
              txn,
              oldWalletId,
              isOutflow ? oldBalance + amount : oldBalance - amount,
            );
          }
          if (amount > 0) {
            final int targetBalance =
                await TransactionRollbackHelper.getWalletBalance(
              txn,
              newWalletId,
              requireActive: true,
            );
            await TransactionRollbackHelper.updateWalletBalance(
              txn,
              newWalletId,
              isOutflow ? targetBalance - amount : targetBalance + amount,
            );
          }
          updates['wallet_id'] = newWalletId;
        }

        if (newCategoryId != null &&
            (trxType == 'EXPENSE' || trxType == 'INCOME')) {
          updates['category_id'] = newCategoryId;
        }

        if (updates.isNotEmpty) {
          await txn.update(
            'transactions',
            updates,
            where: 'id = ?',
            whereArgs: <Object>[id],
          );
        }
      }
    });
  }

  static const Set<String> _editableTrxTypes = <String>{
    'EXPENSE',
    'INCOME',
    'RECEIVABLE_OUT',
    'DEBT_IN',
  };

  /// Memperbarui transaksi (Edit) dengan melakukan rollback transaksi lama
  /// lalu menyimpan nilai baru secara atomik.
  Future<void> updateTransaction({
    required int transactionId,
    String? trxType,
    required int walletId,
    required int totalWalletAmount,
    required DateTime trxDate,
    bool includeTime = true,
    int? categoryId,
    String? note,
    String? description,
    String? receiptImagePath,
    bool keepExistingReceipt = true,
    bool isSplitTalangan = false,
    int friendShareAmount = 0,
    List<SplitShareItemModel> splitShares = const <SplitShareItemModel>[],
    int? contactId,
    String? newContactName,
    DateTime? dueDate,
    List<int>? tagIds,
  }) async {
    if (totalWalletAmount <= 0) {
      throw const AppException(AppErrorCode.amountMustBePositive);
    }

    final Database db = await _dbHelper.database;
    String? receiptToDeleteAfterCommit;
    await db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> existingRows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: <Object>[transactionId],
        limit: 1,
      );
      if (existingRows.isEmpty) {
        return;
      }
      final String? existingReceiptPath =
          existingRows.first['receipt_image_path'] as String?;
      final String? nextReceiptPath = keepExistingReceipt
          ? (ReceiptStorageService.sanitizeFileName(receiptImagePath) ??
              existingReceiptPath)
          : ReceiptStorageService.sanitizeFileName(receiptImagePath);
      final String existingTrxType =
          (existingRows.first['trx_type'] as String?) ?? 'EXPENSE';
      if (!_editableTrxTypes.contains(existingTrxType)) {
        throw const AppException(AppErrorCode.transactionLockedHasInstallments);
      }
      final int? existingWalletId = existingRows.first['wallet_id'] as int?;
      if (existingWalletId == null &&
          (existingTrxType == 'RECEIVABLE_OUT' ||
              existingTrxType == 'DEBT_IN')) {
        throw const AppException(AppErrorCode.nonCashAutoNettingNotEditable);
      }
      final String nextTrxType = trxType ?? existingTrxType;
      if (!_editableTrxTypes.contains(nextTrxType)) {
        throw const AppException(AppErrorCode.transactionLockedHasInstallments);
      }
      if ((nextTrxType == 'EXPENSE' || nextTrxType == 'INCOME') &&
          categoryId == null) {
        throw const AppException(AppErrorCode.categoryRequired);
      }
      final bool effectiveSplit = nextTrxType == 'EXPENSE' && isSplitTalangan;
      final List<SplitShareItemModel> resolvedShares =
          TransactionRollbackHelper.resolveEffectiveSplitShares(
        isSplitTalangan: effectiveSplit,
        splitShares: splitShares,
        friendShareAmount: friendShareAmount,
        contactId: contactId,
        newContactName: newContactName,
      );
      final int effectiveFriendShare = effectiveSplit
          ? resolvedShares.fold<int>(
              0,
              (int sum, SplitShareItemModel s) => sum + s.amount,
            )
          : 0;
      final bool requiresContact =
          nextTrxType == 'RECEIVABLE_OUT' || nextTrxType == 'DEBT_IN';
      if (requiresContact &&
          contactId == null &&
          (newContactName == null || newContactName.trim().isEmpty)) {
        throw const AppException(AppErrorCode.contactRequired);
      }

      final String? existingCreatedAt =
          existingRows.first['created_at'] as String?;
      final List<Map<String, Object?>> existingDebts = await txn.query(
        'debts',
        columns: <String>['id', 'created_at'],
        where: 'source_transaction_id = ?',
        whereArgs: <Object>[transactionId],
        orderBy: 'id ASC',
        limit: 1,
      );
      final List<int> preservedTagIds = tagIds ??
          (await txn.query(
            'transaction_tags',
            columns: <String>['tag_id'],
            where: 'transaction_id = ?',
            whereArgs: <Object>[transactionId],
          ))
              .map((Map<String, Object?> r) => r['tag_id'] as int)
              .toList();
      final int? existingDebtId = existingDebts.isNotEmpty
          ? existingDebts.first['id'] as int?
          : null;
      final String? existingDebtCreatedAt = existingDebts.isNotEmpty
          ? existingDebts.first['created_at'] as String?
          : null;

      await TransactionRollbackHelper.rollbackAndDeleteInTxn(
        txn,
        transactionId,
      );

      final int pureConsumption =
          TransactionRollbackHelper.computePureConsumption(
        trxType: nextTrxType,
        totalWalletAmount: totalWalletAmount,
        isSplitTalangan: effectiveSplit,
        friendShareAmount: effectiveFriendShare,
      );

      await TransactionRollbackHelper.writeTransactionAndDebtInTxn(
        txn,
        fixedTransactionId: transactionId,
        fixedCreatedAt: existingCreatedAt,
        fixedDebtId: existingDebtId,
        fixedDebtCreatedAt: existingDebtCreatedAt,
        trxType: nextTrxType,
        walletId: walletId,
        totalWalletAmount: totalWalletAmount,
        pureConsumption: pureConsumption,
        trxDate: trxDate,
        includeTime: includeTime,
        categoryId: (nextTrxType == 'EXPENSE' || nextTrxType == 'INCOME')
            ? categoryId
            : null,
        note: note,
        description: description,
        receiptImagePath: nextReceiptPath,
        isSplitTalangan: effectiveSplit,
        friendShareAmount: effectiveFriendShare,
        splitShares: resolvedShares,
        contactId: contactId,
        newContactName: newContactName,
        dueDate: dueDate,
      );

      if (preservedTagIds.isNotEmpty || tagIds != null) {
        await TagRepository.setTagsForTransactionInTxn(
          txn,
          transactionId,
          preservedTagIds,
        );
      }

      if (existingReceiptPath != null &&
          existingReceiptPath.isNotEmpty &&
          existingReceiptPath != nextReceiptPath) {
        receiptToDeleteAfterCommit = existingReceiptPath;
      }
    });
    if (receiptToDeleteAfterCommit != null) {
      await receiptStorage.deleteReceiptImage(receiptToDeleteAfterCommit);
    }
  }

  static Future<void> recalculateContactBalance(
    DatabaseExecutor txn,
    int contactId,
  ) =>
      TransactionRollbackHelper.recalculateContactBalance(txn, contactId);
}
