import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/recurring_transaction_model.dart';

/// Repository SQLite untuk mengelola Transaksi Berulang / Tagihan Rutin.
class RecurringRepository {
  const RecurringRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<List<RecurringTransactionModel>> getAll() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT
        r.*,
        w.name AS wallet_name,
        c.name AS category_name
      FROM recurring_transactions r
      LEFT JOIN wallets w ON r.wallet_id = w.id
      LEFT JOIN categories c ON r.category_id = c.id
      ORDER BY r.day_of_month ASC, r.id ASC
    ''');
    return rows.map(RecurringTransactionModel.fromJoinedMap).toList();
  }

  Future<int> create({
    required String title,
    required String trxType,
    required int walletId,
    required int amount,
    required int dayOfMonth,
    int? categoryId,
    String? lastRecordedYm,
  }) async {
    final String trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw const AppException(AppErrorCode.categoryNameRequired);
    }
    if (amount <= 0) {
      throw const AppException(AppErrorCode.amountMustBePositive);
    }
    final Database db = await _dbHelper.database;
    return db.insert('recurring_transactions', <String, Object?>{
      'title': trimmed,
      'trx_type': trxType == 'INCOME' ? 'INCOME' : 'EXPENSE',
      'wallet_id': walletId,
      'category_id': categoryId,
      'amount': amount,
      'day_of_month': dayOfMonth.clamp(1, 31),
      'is_active': 1,
      'last_recorded_ym': ?lastRecordedYm,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> delete(int id) async {
    final Database db = await _dbHelper.database;
    await db.delete(
      'recurring_transactions',
      where: 'id = ?',
      whereArgs: <Object>[id],
    );
  }

  /// Mencatat satu jadwal berulang ke buku kas secara atomik (`db.transaction`)
  /// dan menandainya sudah dicatat pada bulan `now`.
  Future<void> recordDueNow(
    RecurringTransactionModel item, {
    DateTime? now,
  }) async {
    final DateTime date = now ?? DateTime.now();
    final String ym = RecurringTransactionModel.formatYm(date);
    final Database db = await _dbHelper.database;
    await db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> walletRows = await txn.query(
        'wallets',
        where: 'id = ? AND is_archived = 0',
        whereArgs: <Object>[item.walletId],
        limit: 1,
      );
      if (walletRows.isEmpty) {
        throw const AppException(AppErrorCode.walletRequired);
      }
      final int currentBal =
          (walletRows.first['current_balance'] as int?) ?? 0;
      final int nextBal = item.trxType == 'INCOME'
          ? currentBal + item.amount
          : currentBal - item.amount;

      await txn.insert('transactions', <String, Object?>{
        'wallet_id': item.walletId,
        'target_wallet_id': null,
        'category_id': item.categoryId,
        'trx_type': item.trxType,
        'total_wallet_amount': item.amount,
        'pure_consumption_amount': item.amount,
        'note': item.title,
        'trx_date': DateFormatter.toIsoDateTime(date),
      });

      await txn.update(
        'wallets',
        <String, Object?>{'current_balance': nextBal},
        where: 'id = ?',
        whereArgs: <Object>[item.walletId],
      );

      await txn.update(
        'recurring_transactions',
        <String, Object?>{'last_recorded_ym': ym},
        where: 'id = ?',
        whereArgs: <Object>[item.id],
      );
    });
  }
}
