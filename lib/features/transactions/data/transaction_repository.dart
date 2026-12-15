import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/errors/app_exception.dart';
import '../models/transaction_model.dart';
import 'receipt_storage_service.dart';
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
    int? contactId,
    String? newContactName,
    DateTime? dueDate,
  }) async {
    if (totalWalletAmount <= 0) {
      throw const AppException(AppErrorCode.amountMustBePositive);
    }
    if ((trxType == 'EXPENSE' || trxType == 'INCOME') && categoryId == null) {
      throw const AppException(AppErrorCode.categoryRequired);
    }

    final int pureConsumption =
        TransactionRollbackHelper.computePureConsumption(
      trxType: trxType,
      totalWalletAmount: totalWalletAmount,
      isSplitTalangan: isSplitTalangan,
      friendShareAmount: friendShareAmount,
    );

    final bool requiresContact = isSplitTalangan ||
        trxType == 'RECEIVABLE_OUT' ||
        trxType == 'DEBT_IN';
    if (requiresContact &&
        contactId == null &&
        (newContactName == null || newContactName.trim().isEmpty)) {
      throw const AppException(AppErrorCode.contactRequired);
    }

    final Database db = await _dbHelper.database;
    return db.transaction<int>((Transaction txn) {
      return TransactionRollbackHelper.writeTransactionAndDebtInTxn(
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
        isSplitTalangan: isSplitTalangan,
        friendShareAmount: friendShareAmount,
        contactId: contactId,
        newContactName: newContactName,
        dueDate: dueDate,
      );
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
    int? contactId,
    String? newContactName,
    DateTime? dueDate,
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
      final bool requiresContact = effectiveSplit ||
          nextTrxType == 'RECEIVABLE_OUT' ||
          nextTrxType == 'DEBT_IN';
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
        friendShareAmount: friendShareAmount,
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
        friendShareAmount: friendShareAmount,
        contactId: contactId,
        newContactName: newContactName,
        dueDate: dueDate,
      );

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
