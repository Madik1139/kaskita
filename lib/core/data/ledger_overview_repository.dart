import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../errors/app_exception.dart';
import '../models/ledger_summary_model.dart';

/// Repository yang menangani pembacaan ringkasan buku kas dan aksi Demo Data
/// sehingga lapisan UI bebas 100% dari pemanggilan SQLite langsung.
class LedgerOverviewRepository {
  const LedgerOverviewRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<LedgerOverviewState> fetchOverview({int? selectedWalletId}) async {
    try {
      final Database db = await _dbHelper.database;

      final List<Map<String, Object?>> wallets = await db.query(
        'wallets',
        columns: <String>['id', 'current_balance', 'exclude_from_total'],
        where: 'is_archived = 0',
      );
      final int categoryCount = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM categories'),
          ) ??
          0;
      final int contactCount = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM contacts'),
          ) ??
          0;
      final List<Map<String, Object?>> debtAgg = await db.rawQuery('''
        SELECT debt_type, COALESCE(SUM(remaining_amount), 0) AS total_rem
        FROM debts
        WHERE status != 'PAID'
        GROUP BY debt_type
      ''');

      int totalAllWallets = 0;
      int displayedWallet = 0;
      for (final Map<String, Object?> w in wallets) {
        final int bal = (w['current_balance'] as int?) ?? 0;
        final bool excluded = ((w['exclude_from_total'] as int?) ?? 0) == 1;
        if (!excluded) {
          totalAllWallets += bal;
        }
        if (selectedWalletId != null && w['id'] == selectedWalletId) {
          displayedWallet = bal;
        }
      }
      final int activeBalance =
          selectedWalletId != null ? displayedWallet : totalAllWallets;

      int activeReceivables = 0;
      int activePayables = 0;
      for (final Map<String, Object?> d in debtAgg) {
        final int rem = (d['total_rem'] as int?) ?? 0;
        if (d['debt_type'] == 'RECEIVABLE') {
          activeReceivables = rem;
        } else if (d['debt_type'] == 'PAYABLE') {
          activePayables = rem;
        }
      }

      return LedgerOverviewState(
        walletBalance: activeBalance,
        safeToSpend: totalAllWallets - activePayables,
        netWorth: totalAllWallets + activeReceivables - activePayables,
        walletCount: wallets.length,
        categoryCount: categoryCount,
        contactCount: contactCount,
        recentTransactions: const <LedgerPreviewItem>[],
      );
    } catch (e) {
      throw AppException(
        AppErrorCode.databaseOperation,
        technicalDetails: e.toString(),
      );
    }
  }

  Future<void> seedDemoData() async {
    try {
      await _dbHelper.seedDemoData();
    } catch (e) {
      throw AppException(
        AppErrorCode.databaseOperation,
        technicalDetails: e.toString(),
      );
    }
  }

  Future<void> resetAllData() async {
    try {
      await _dbHelper.resetAllData();
    } catch (e) {
      throw AppException(
        AppErrorCode.databaseOperation,
        technicalDetails: e.toString(),
      );
    }
  }
}
