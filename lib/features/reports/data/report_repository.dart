import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/report_models.dart';

/// Repository SQLite untuk analitik Grafik Bulanan & Rincian Pengeluaran per Kategori.
class ReportRepository {
  const ReportRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  /// Mengambil tren 6 bulan terakhir (berakhir pada `endPeriod`) yang membandingkan:
  /// - Konsumsi Murni (`EXPENSE.pure_consumption_amount`)
  /// - Uang Tertahan / Dipinjamkan ke Teman (`RECEIVABLE_OUT` + porsi talangan `EXPENSE`)
  /// - Pemasukan (`INCOME.pure_consumption_amount`)
  Future<List<MonthlyComparisonPoint>> getSixMonthComparison({
    required DateTime endPeriod,
  }) async {
    final Database db = await _dbHelper.database;
    final List<DateTime> months = <DateTime>[];
    for (int offset = 5; offset >= 0; offset--) {
      months.add(DateTime(endPeriod.year, endPeriod.month - offset, 1));
    }

    final DateTime start = months.first;
    final DateTime endExclusive = DateTime(endPeriod.year, endPeriod.month + 1, 1);
    final String startIso = DateFormatter.toIsoDate(start);
    final String endExclusiveIso = DateFormatter.toIsoDate(endExclusive);

    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT
        substr(t.trx_date, 1, 7) AS ym,
        COALESCE(SUM(CASE WHEN t.trx_type = 'EXPENSE' THEN t.pure_consumption_amount ELSE 0 END), 0) AS pure_exp,
        COALESCE(SUM(
          CASE
            WHEN t.trx_type = 'EXPENSE' AND t.total_wallet_amount > t.pure_consumption_amount
              THEN t.total_wallet_amount - t.pure_consumption_amount
            WHEN t.trx_type = 'RECEIVABLE_OUT'
              THEN CASE WHEN t.total_wallet_amount > 0 THEN t.total_wallet_amount ELSE COALESCE(d.debt_principal, 0) END
            ELSE 0
          END
        ), 0) AS rec_lent,
        COALESCE(SUM(CASE WHEN t.trx_type = 'INCOME' THEN t.pure_consumption_amount ELSE 0 END), 0) AS total_inc
      FROM transactions t
      LEFT JOIN (
        SELECT source_transaction_id, SUM(principal_amount) AS debt_principal
        FROM debts
        WHERE source_transaction_id IS NOT NULL
        GROUP BY source_transaction_id
      ) d ON d.source_transaction_id = t.id
      WHERE t.trx_date >= ? AND t.trx_date < ?
        AND t.trx_type IN ('EXPENSE', 'RECEIVABLE_OUT', 'INCOME')
      GROUP BY ym
      ''',
      <Object>[startIso, endExclusiveIso],
    );

    final Map<String, Map<String, Object?>> byMonth =
        <String, Map<String, Object?>>{
      for (final Map<String, Object?> r in rows)
        if (r['ym'] is String) r['ym']! as String: r,
    };

    return months.map((DateTime m) {
      final String prefix =
          '${m.year.toString().padLeft(4, '0')}-${m.month.toString().padLeft(2, '0')}';
      final Map<String, Object?>? row = byMonth[prefix];
      return MonthlyComparisonPoint(
        year: m.year,
        month: m.month,
        pureExpense: (row?['pure_exp'] as int?) ?? 0,
        receivableLent: (row?['rec_lent'] as int?) ?? 0,
        totalIncome: (row?['total_inc'] as int?) ?? 0,
      );
    }).toList();
  }

  /// Mengambil rincian persentase & nominal pengeluaran konsumsi murni per kategori (bulanan).
  Future<List<CategoryBreakdownItem>> getCategoryBreakdown({
    required int year,
    required int month,
  }) =>
      getCategoryBreakdownByRange(
        startDate: DateTime(year, month, 1),
        endDate: DateTime(year, month + 1, 0),
        trxType: 'EXPENSE',
      );

  /// Mengambil rincian persentase & nominal pengeluaran (`EXPENSE`) atau pemasukan (`INCOME`)
  /// per kategori pada rentang tanggal bebas (Harian / Mingguan / Bulanan / Tahunan).
  Future<List<CategoryBreakdownItem>> getCategoryBreakdownByRange({
    required DateTime startDate,
    required DateTime endDate,
    required String trxType,
  }) async {
    final Database db = await _dbHelper.database;
    final String startIso = DateFormatter.toIsoDate(startDate);
    final String endExclusiveIso = DateFormatter.toIsoDate(
      DateTime(endDate.year, endDate.month, endDate.day + 1),
    );

    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT 
        COALESCE(c.name, 'Lainnya') AS category_name,
        COALESCE(c.icon_name, 'more_horizontal') AS icon_name,
        COALESCE(c.color_hex, '#686B73') AS color_hex,
        SUM(t.pure_consumption_amount) AS total_amount,
        COUNT(*) AS trx_count
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE t.trx_type = ?
        AND t.pure_consumption_amount > 0
        AND t.trx_date >= ? AND t.trx_date < ?
      GROUP BY
        COALESCE(c.name, 'Lainnya'),
        COALESCE(c.icon_name, 'more_horizontal'),
        COALESCE(c.color_hex, '#686B73')
      ORDER BY total_amount DESC
      ''',
      <Object>[trxType, startIso, endExclusiveIso],
    );

    int grandTotal = 0;
    for (final Map<String, Object?> r in rows) {
      grandTotal += (r['total_amount'] as int?) ?? 0;
    }
    if (grandTotal <= 0) {
      return <CategoryBreakdownItem>[];
    }

    return rows.map((Map<String, Object?> r) {
      final int amt = (r['total_amount'] as int?) ?? 0;
      return CategoryBreakdownItem(
        categoryName: (r['category_name'] as String?) ?? 'Lainnya',
        iconName: (r['icon_name'] as String?) ?? 'more_horizontal',
        colorHex: (r['color_hex'] as String?) ?? '#686B73',
        totalAmount: amt,
        percentage: (amt / grandTotal) * 100.0,
        transactionCount: (r['trx_count'] as int?) ?? 0,
      );
    }).toList();
  }

  /// Mengambil total Pemasukan & Konsumsi Murni dalam rentang tanggal laporan.
  Future<({int totalIncome, int totalPureExpense})> getRangeCashflow({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final Database db = await _dbHelper.database;
    final String startIso = DateFormatter.toIsoDate(startDate);
    final String endExclusiveIso = DateFormatter.toIsoDate(
      DateTime(endDate.year, endDate.month, endDate.day + 1),
    );
    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN trx_type = 'INCOME' THEN pure_consumption_amount ELSE 0 END), 0) AS total_inc,
        COALESCE(SUM(CASE WHEN trx_type = 'EXPENSE' THEN pure_consumption_amount ELSE 0 END), 0) AS total_exp
      FROM transactions
      WHERE trx_date >= ? AND trx_date < ?
        AND trx_type IN ('INCOME', 'EXPENSE')
      ''',
      <Object>[startIso, endExclusiveIso],
    );
    if (rows.isEmpty) {
      return (totalIncome: 0, totalPureExpense: 0);
    }
    return (
      totalIncome: (rows.first['total_inc'] as int?) ?? 0,
      totalPureExpense: (rows.first['total_exp'] as int?) ?? 0,
    );
  }

  /// Mengambil rincian pengeluaran konsumsi murni berdasarkan tipe dompet (CASH / BANK / EWALLET).
  Future<List<WalletTypeExpenseItem>> getWalletTypeExpenseBreakdown({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final Database db = await _dbHelper.database;
    final String startIso = DateFormatter.toIsoDate(startDate);
    final String endExclusiveIso = DateFormatter.toIsoDate(
      DateTime(endDate.year, endDate.month, endDate.day + 1),
    );
    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(w.type, 'CASH') AS wallet_type,
        COALESCE(SUM(t.pure_consumption_amount), 0) AS total_amount
      FROM transactions t
      LEFT JOIN wallets w ON t.wallet_id = w.id
      WHERE t.trx_type = 'EXPENSE'
        AND t.pure_consumption_amount > 0
        AND t.trx_date >= ? AND t.trx_date < ?
      GROUP BY COALESCE(w.type, 'CASH')
      ORDER BY total_amount DESC
      ''',
      <Object>[startIso, endExclusiveIso],
    );
    int total = 0;
    for (final Map<String, Object?> r in rows) {
      total += (r['total_amount'] as int?) ?? 0;
    }
    if (total <= 0) {
      return const <WalletTypeExpenseItem>[];
    }
    return rows.map((Map<String, Object?> r) {
      final int amt = (r['total_amount'] as int?) ?? 0;
      return WalletTypeExpenseItem(
        walletType: (r['wallet_type'] as String?) ?? 'CASH',
        totalAmount: amt,
        percentage: (amt / total) * 100.0,
      );
    }).toList();
  }

  /// Mengambil daftar anggaran bulanan kategori beserta realisasi konsumsi murni bulan terpilih.
  Future<List<BudgetStatusItem>> getMonthlyBudgetStatuses({
    required int year,
    required int month,
    int monthlyStartDay = 1,
  }) async {
    final Database db = await _dbHelper.database;
    final (DateTime startDate, DateTime endInclusive) =
        DateFormatter.cycleRangeForMonth(
      year,
      month,
      startDay: monthlyStartDay,
    );
    final String startIso = DateFormatter.toIsoDate(startDate);
    final String endExclusiveIso = DateFormatter.toIsoDate(
      DateTime(endInclusive.year, endInclusive.month, endInclusive.day + 1),
    );
    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT
        b.category_id,
        b.monthly_limit,
        c.name AS category_name,
        c.icon_name,
        c.color_hex,
        COALESCE((
          SELECT SUM(t.pure_consumption_amount)
          FROM transactions t
          WHERE t.category_id = b.category_id
            AND t.trx_type = 'EXPENSE'
            AND t.trx_date >= ? AND t.trx_date < ?
        ), 0) AS spent_amount
      FROM category_budgets b
      INNER JOIN categories c ON b.category_id = c.id
      ORDER BY (CAST(spent_amount AS REAL) / b.monthly_limit) DESC, c.name COLLATE NOCASE ASC
      ''',
      <Object>[startIso, endExclusiveIso],
    );
    return rows.map((Map<String, Object?> r) {
      return BudgetStatusItem(
        categoryId: (r['category_id'] as int?) ?? 0,
        categoryName: (r['category_name'] as String?) ?? 'Lainnya',
        iconName: (r['icon_name'] as String?) ?? 'more_horizontal',
        colorHex: (r['color_hex'] as String?) ?? '#686B73',
        monthlyLimit: (r['monthly_limit'] as int?) ?? 0,
        spentAmount: (r['spent_amount'] as int?) ?? 0,
      );
    }).toList();
  }

  Future<void> upsertCategoryBudget({
    required int categoryId,
    required int monthlyLimit,
  }) async {
    if (monthlyLimit <= 0) {
      await deleteCategoryBudget(categoryId);
      return;
    }
    final Database db = await _dbHelper.database;
    await db.insert(
      'category_budgets',
      <String, Object?>{
        'category_id': categoryId,
        'monthly_limit': monthlyLimit,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCategoryBudget(int categoryId) async {
    final Database db = await _dbHelper.database;
    await db.delete(
      'category_budgets',
      where: 'category_id = ?',
      whereArgs: <Object>[categoryId],
    );
  }
}

