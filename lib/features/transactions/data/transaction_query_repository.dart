import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/transaction_model.dart';

/// Repository khusus query & pengelompokan transaksi periode Harian, Kalender,
/// dan Bulanan bergaya Money Manager (Realbyte).
class TransactionQueryRepository {
  const TransactionQueryRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  static const String _joinedSelectSql = '''
    SELECT 
      t.id,
      t.wallet_id,
      t.target_wallet_id,
      t.category_id,
      t.trx_type,
      t.total_wallet_amount,
      t.pure_consumption_amount,
      t.note,
      t.description,
      t.receipt_image_path,
      t.trx_date,
      w.name AS wallet_name,
      tw.name AS target_wallet_name,
      c.name AS category_name,
      c.icon_name AS category_icon,
      c.color_hex AS category_color,
      d.id AS debt_id,
      d.contact_id AS contact_id,
      ct.name AS contact_name,
      d.principal_amount AS debt_principal,
      d.remaining_amount AS debt_remaining,
      d.due_date AS due_date,
      COALESCE(dp_debt.installment_count, 0) AS installment_count,
      COALESCE(dp_pay.payment_count, 0) AS payment_count,
      COALESCE(dp_pay.payment_amount_total, 0) AS payment_amount_total,
      dp_pay.payment_contact_name AS payment_contact_name
    FROM transactions t
    LEFT JOIN wallets w ON t.wallet_id = w.id
    LEFT JOIN wallets tw ON t.target_wallet_id = tw.id
    LEFT JOIN categories c ON t.category_id = c.id
    LEFT JOIN debts d ON d.source_transaction_id = t.id
    LEFT JOIN contacts ct ON d.contact_id = ct.id
    LEFT JOIN (
      SELECT debt_id, COUNT(*) AS installment_count
      FROM debt_payments
      GROUP BY debt_id
    ) dp_debt ON dp_debt.debt_id = d.id
    LEFT JOIN (
      SELECT
        dp.payment_transaction_id,
        COUNT(*) AS payment_count,
        COALESCE(SUM(dp.amount_paid), 0) AS payment_amount_total,
        MIN(ct2.name) AS payment_contact_name
      FROM debt_payments dp
      INNER JOIN debts d3 ON dp.debt_id = d3.id
      INNER JOIN contacts ct2 ON d3.contact_id = ct2.id
      WHERE dp.payment_transaction_id IS NOT NULL
      GROUP BY dp.payment_transaction_id
    ) dp_pay ON dp_pay.payment_transaction_id = t.id
  ''';

  Future<List<TransactionItemModel>> getTransactionsByMonth({
    required int year,
    required int month,
    int? selectedWalletId,
  }) async {
    final Database db = await _dbHelper.database;
    final String startIso = DateFormatter.toIsoDate(DateTime(year, month, 1));
    final String endExclusiveIso =
        DateFormatter.toIsoDate(DateTime(year, month + 1, 1));

    final String walletClause = selectedWalletId != null
        ? 'AND (t.wallet_id = ? OR t.target_wallet_id = ?)'
        : '';
    final List<Object> args = <Object>[
      startIso,
      endExclusiveIso,
      if (selectedWalletId != null) ...<Object>[
        selectedWalletId,
        selectedWalletId,
      ],
    ];

    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      $_joinedSelectSql
      WHERE t.trx_date >= ? AND t.trx_date < ? $walletClause
      ORDER BY t.trx_date DESC, t.id DESC
      ''',
      args,
    );

    return rows.map(TransactionItemModel.fromJoinedMap).toList();
  }

  static String _normalizeIsoDate(String rawDate) {
    final String trimmed = rawDate.trim();
    final DateTime? parsed = DateTime.tryParse(trimmed);
    if (parsed != null) {
      return DateFormatter.toIsoDate(parsed);
    }
    if (trimmed.length >= 10) {
      final String prefix = trimmed.substring(0, 10);
      final DateTime? prefixParsed = DateTime.tryParse(prefix);
      if (prefixParsed != null) {
        return DateFormatter.toIsoDate(prefixParsed);
      }
      return prefix;
    }
    return trimmed;
  }

  static List<DailyTransactionGroupModel> groupTransactionsByDay(
    List<TransactionItemModel> transactions,
  ) {
    final Map<String, List<TransactionItemModel>> grouped =
        <String, List<TransactionItemModel>>{};
    for (final TransactionItemModel item in transactions) {
      final String normalizedIso = _normalizeIsoDate(item.trxDate);
      grouped
          .putIfAbsent(normalizedIso, () => <TransactionItemModel>[])
          .add(item);
    }

    final List<String> sortedDates = grouped.keys.toList()
      ..sort((String a, String b) => b.compareTo(a));

    return sortedDates.map((String isoDate) {
      final List<TransactionItemModel> dayItems = grouped[isoDate]!;
      int income = 0;
      int pureExpense = 0;
      for (final TransactionItemModel item in dayItems) {
        if (item.trxType == 'INCOME') {
          income += item.pureConsumptionAmount;
        } else if (item.trxType == 'EXPENSE') {
          pureExpense += item.pureConsumptionAmount;
        }
      }
      final DateTime parsedRaw = DateTime.tryParse(isoDate) ?? DateTime.now();
      final DateTime parsedDate =
          DateTime(parsedRaw.year, parsedRaw.month, parsedRaw.day);
      return DailyTransactionGroupModel(
        date: parsedDate,
        isoDate: isoDate,
        totalIncome: income,
        totalPureExpense: pureExpense,
        items: dayItems,
      );
    }).toList();
  }

  Future<List<MonthlySummaryModel>> getYearlyMonthlySummaries({
    required int year,
    int? selectedWalletId,
  }) async {
    final Database db = await _dbHelper.database;
    final String yearPrefix = year.toString().padLeft(4, '0');
    final String nextYearPrefix = (year + 1).toString().padLeft(4, '0');
    final String walletClause = selectedWalletId != null
        ? 'AND (t.wallet_id = ? OR t.target_wallet_id = ?)'
        : '';
    final List<Object> args = <Object>[
      '$yearPrefix-01-01',
      '$nextYearPrefix-01-01',
      if (selectedWalletId != null) ...<Object>[
        selectedWalletId,
        selectedWalletId,
      ],
    ];

    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT
        CAST(substr(t.trx_date, 6, 2) AS INTEGER) AS month_num,
        ((CAST(substr(t.trx_date, 9, 2) AS INTEGER) - 1) / 7) + 1 AS week_num,
        t.trx_type,
        COALESCE(SUM(t.pure_consumption_amount), 0) AS total_pure
      FROM transactions t
      WHERE t.trx_date >= ? AND t.trx_date < ?
        AND t.trx_type IN ('INCOME', 'EXPENSE')
        $walletClause
      GROUP BY month_num, week_num, t.trx_type
      ''',
      args,
    );

    final Map<int, Map<int, List<int>>> monthWeekMap =
        <int, Map<int, List<int>>>{};
    for (final Map<String, Object?> r in rows) {
      final int m = (r['month_num'] as int?) ?? 0;
      final int w = ((r['week_num'] as int?) ?? 1).clamp(1, 5);
      final String trxType = (r['trx_type'] as String?) ?? '';
      final int total = (r['total_pure'] as int?) ?? 0;
      if (m < 1 || m > 12) continue;
      final Map<int, List<int>> weeks =
          monthWeekMap.putIfAbsent(m, () => <int, List<int>>{});
      final List<int> pair = weeks.putIfAbsent(w, () => <int>[0, 0]);
      if (trxType == 'INCOME') {
        pair[0] += total;
      } else if (trxType == 'EXPENSE') {
        pair[1] += total;
      }
    }

    final List<MonthlySummaryModel> summaries = <MonthlySummaryModel>[];
    for (int month = 12; month >= 1; month--) {
      final Map<int, List<int>>? weekTotals = monthWeekMap[month];
      int mIncome = 0;
      int mExpense = 0;
      final int lastDayOfMonth = DateTime(year, month + 1, 0).day;
      final List<WeeklyBreakdownModel> weeks = <WeeklyBreakdownModel>[];
      for (int w = 1; w <= 5; w++) {
        final int startDay = ((w - 1) * 7) + 1;
        if (startDay > lastDayOfMonth) {
          break;
        }
        final int endDay =
            (w * 7) > lastDayOfMonth ? lastDayOfMonth : (w * 7);
        final int wInc = weekTotals?[w]?[0] ?? 0;
        final int wExp = weekTotals?[w]?[1] ?? 0;
        mIncome += wInc;
        mExpense += wExp;
        if (wInc > 0 || wExp > 0) {
          weeks.add(
            WeeklyBreakdownModel(
              weekNumber: w,
              startDay: startDay,
              endDay: endDay,
              totalIncome: wInc,
              totalPureExpense: wExp,
            ),
          );
        }
      }

      summaries.add(
        MonthlySummaryModel(
          year: year,
          month: month,
          totalIncome: mIncome,
          totalPureExpense: mExpense,
          weeks: weeks,
        ),
      );
    }

    return summaries;
  }

  static const List<String> _ignoredDefaultNotes = <String>[
    'pengeluaran kas',
    'pemasukan kas',
    'transfer antar dompet',
    'pinjamkan ke teman',
    'pinjam dari teman',
    'pengeluaran + talangan',
    'cash expense',
    'cash income',
    'wallet transfer',
    'lent to friend',
    'borrowed from friend',
    'expense + split',
  ];

  /// Mengambil rekomendasi teks catatan dari transaksi yang sudah tersimpan
  /// dalam satu query terprioritas (kategori terpilih -> tipe sama -> lainnya).
  Future<List<String>> getNoteSuggestions({
    required String trxType,
    int? categoryId,
    int limit = 50,
  }) async {
    final Database db = await _dbHelper.database;
    final String excludedPlaceholders =
        List<String>.filled(_ignoredDefaultNotes.length, '?').join(', ');

    final List<Object> args = <Object>[
      ?categoryId,
      trxType,
      ..._ignoredDefaultNotes,
      limit,
    ];
    final String priorityExpr = categoryId != null
        ? 'MIN(CASE WHEN category_id = ? THEN 1 WHEN trx_type = ? THEN 2 ELSE 3 END)'
        : 'MIN(CASE WHEN trx_type = ? THEN 2 ELSE 3 END)';

    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT
        TRIM(note) AS clean_note,
        $priorityExpr AS priority_rank,
        COUNT(*) AS usage_count,
        MAX(id) AS latest_id
      FROM transactions
      WHERE note IS NOT NULL
        AND TRIM(note) != ''
        AND LOWER(TRIM(note)) NOT IN ($excludedPlaceholders)
      GROUP BY LOWER(TRIM(note))
      ORDER BY priority_rank ASC, usage_count DESC, latest_id DESC
      LIMIT ?
      ''',
      args,
    );

    return rows
        .map((Map<String, Object?> r) => (r['clean_note'] as String?) ?? '')
        .where((String s) => s.isNotEmpty)
        .toList();
  }
}

