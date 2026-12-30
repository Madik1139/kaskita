import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/tag_model.dart';
import '../models/transaction_model.dart';
import 'tag_repository.dart';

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
      d_agg.debt_id AS debt_id,
      d_agg.contact_id AS contact_id,
      d_agg.contact_name AS contact_name,
      d_agg.debt_principal AS debt_principal,
      d_agg.debt_remaining AS debt_remaining,
      d_agg.due_date AS due_date,
      COALESCE(d_agg.installment_count, 0) AS installment_count,
      COALESCE(dp_pay.payment_count, 0) AS payment_count,
      COALESCE(dp_pay.payment_amount_total, 0) AS payment_amount_total,
      dp_pay.payment_contact_name AS payment_contact_name
    FROM transactions t
    LEFT JOIN wallets w ON t.wallet_id = w.id
    LEFT JOIN wallets tw ON t.target_wallet_id = tw.id
    LEFT JOIN categories c ON t.category_id = c.id
    LEFT JOIN (
      SELECT
        d.source_transaction_id,
        MIN(d.id) AS debt_id,
        CASE WHEN COUNT(*) = 1 THEN MIN(d.contact_id) ELSE NULL END AS contact_id,
        GROUP_CONCAT(ct.name, ', ') AS contact_name,
        COALESCE(SUM(d.principal_amount), 0) AS debt_principal,
        COALESCE(SUM(d.remaining_amount), 0) AS debt_remaining,
        MAX(d.due_date) AS due_date,
        COALESCE(SUM(dp_debt.cnt), 0) AS installment_count
      FROM debts d
      LEFT JOIN contacts ct ON d.contact_id = ct.id
      LEFT JOIN (
        SELECT debt_id, COUNT(*) AS cnt
        FROM debt_payments
        GROUP BY debt_id
      ) dp_debt ON dp_debt.debt_id = d.id
      WHERE d.source_transaction_id IS NOT NULL
      GROUP BY d.source_transaction_id
    ) d_agg ON d_agg.source_transaction_id = t.id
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
    int monthlyStartDay = 1,
  }) async {
    final (DateTime startDate, DateTime endDateInclusive) =
        DateFormatter.cycleRangeForMonth(
      year,
      month,
      startDay: monthlyStartDay,
    );
    return getTransactionsByDateRange(
      startDate: startDate,
      endDateInclusive: endDateInclusive,
      selectedWalletId: selectedWalletId,
    );
  }

  /// Mengambil daftar transaksi pada rentang tanggal [startDate]..[endDateInclusive].
  Future<List<TransactionItemModel>> getTransactionsByDateRange({
    required DateTime startDate,
    required DateTime endDateInclusive,
    int? selectedWalletId,
  }) async {
    final Database db = await _dbHelper.database;
    final String startIso = DateFormatter.toIsoDate(
      DateTime(startDate.year, startDate.month, startDate.day),
    );
    final String endExclusiveIso = DateFormatter.toIsoDate(
      DateTime(
        endDateInclusive.year,
        endDateInclusive.month,
        endDateInclusive.day + 1,
      ),
    );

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

    final List<TransactionItemModel> items =
        rows.map(TransactionItemModel.fromJoinedMap).toList();
    return _hydrateSplitShares(db, items);
  }

  /// Pencarian global & filter multi-kriteria catatan transaksi lintas periode.
  Future<List<TransactionItemModel>> searchTransactions({
    String query = '',
    String? trxTypeFilter,
    int? walletId,
    int? categoryId,
    int? tagId,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 200,
  }) async {
    final Database db = await _dbHelper.database;
    final List<String> whereParts = <String>[];
    final List<Object> args = <Object>[];

    final String trimmed = query.trim().toLowerCase();
    if (trimmed.isNotEmpty) {
      final String like = '%$trimmed%';
      final String digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
      if (digitsOnly.isNotEmpty) {
        whereParts.add(
          "(LOWER(COALESCE(t.note, '')) LIKE ? "
          "OR LOWER(COALESCE(t.description, '')) LIKE ? "
          "OR LOWER(COALESCE(c.name, '')) LIKE ? "
          "OR LOWER(COALESCE(d_agg.contact_name, '')) LIKE ? "
          "OR LOWER(COALESCE(dp_pay.payment_contact_name, '')) LIKE ? "
          'OR CAST(t.total_wallet_amount AS TEXT) LIKE ?)',
        );
        args.addAll(<Object>[like, like, like, like, like, '%$digitsOnly%']);
      } else {
        whereParts.add(
          "(LOWER(COALESCE(t.note, '')) LIKE ? "
          "OR LOWER(COALESCE(t.description, '')) LIKE ? "
          "OR LOWER(COALESCE(c.name, '')) LIKE ? "
          "OR LOWER(COALESCE(d_agg.contact_name, '')) LIKE ? "
          "OR LOWER(COALESCE(dp_pay.payment_contact_name, '')) LIKE ?)",
        );
        args.addAll(<Object>[like, like, like, like, like]);
      }
    }

    if (trxTypeFilter != null && trxTypeFilter.isNotEmpty) {
      if (trxTypeFilter == 'SPLIT') {
        whereParts.add(
          "t.trx_type = 'EXPENSE' AND t.total_wallet_amount > t.pure_consumption_amount",
        );
      } else {
        whereParts.add('t.trx_type = ?');
        args.add(trxTypeFilter);
      }
    }

    if (walletId != null) {
      whereParts.add('(t.wallet_id = ? OR t.target_wallet_id = ?)');
      args.addAll(<Object>[walletId, walletId]);
    }

    if (categoryId != null) {
      whereParts.add('t.category_id = ?');
      args.add(categoryId);
    }

    if (tagId != null) {
      whereParts.add(
        'EXISTS (SELECT 1 FROM transaction_tags tt WHERE tt.transaction_id = t.id AND tt.tag_id = ?)',
      );
      args.add(tagId);
    }

    if (startDate != null) {
      whereParts.add('t.trx_date >= ?');
      args.add(DateFormatter.toIsoDate(startDate));
    }
    if (endDate != null) {
      whereParts.add('t.trx_date < ?');
      args.add(
        DateFormatter.toIsoDate(
          DateTime(endDate.year, endDate.month, endDate.day + 1),
        ),
      );
    }

    final String whereClause =
        whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';
    args.add(limit);

    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      $_joinedSelectSql
      $whereClause
      ORDER BY t.trx_date DESC, t.id DESC
      LIMIT ?
      ''',
      args,
    );
    final List<TransactionItemModel> items =
        rows.map(TransactionItemModel.fromJoinedMap).toList();
    return _hydrateSplitShares(db, items);
  }

  /// Mengambil daftar transaksi untuk drill-down kategori pada Tab Laporan.
  Future<List<TransactionItemModel>> getTransactionsByCategoryRange({
    required DateTime startDate,
    required DateTime endDate,
    required String trxType,
    required String categoryName,
  }) async {
    final Database db = await _dbHelper.database;
    final String startIso = DateFormatter.toIsoDate(startDate);
    final String endExclusiveIso = DateFormatter.toIsoDate(
      DateTime(endDate.year, endDate.month, endDate.day + 1),
    );
    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      $_joinedSelectSql
      WHERE t.trx_type = ?
        AND t.pure_consumption_amount > 0
        AND t.trx_date >= ? AND t.trx_date < ?
        AND COALESCE(c.name, 'Lainnya') = ?
      ORDER BY t.trx_date DESC, t.id DESC
      ''',
      <Object>[trxType, startIso, endExclusiveIso, categoryName],
    );
    final List<TransactionItemModel> items =
        rows.map(TransactionItemModel.fromJoinedMap).toList();
    return _hydrateSplitShares(db, items);
  }

  Future<List<TransactionItemModel>> _hydrateSplitShares(
    Database db,
    List<TransactionItemModel> items,
  ) async {
    if (items.isEmpty) {
      return items;
    }

    final List<int> allIds = items.map((TransactionItemModel e) => e.id).toList();
    final Map<int, List<TagModel>> tagsByTrx =
        await TagRepository.getTagsByTransactionIds(db, allIds);

    final List<int> splitTrxIds = items
        .where((TransactionItemModel e) => e.linkedDebtId != null)
        .map((TransactionItemModel e) => e.id)
        .toList();

    final Map<int, List<SplitShareItemModel>> sharesByTrx =
        <int, List<SplitShareItemModel>>{};
    if (splitTrxIds.isNotEmpty) {
      final String placeholders =
          List<String>.filled(splitTrxIds.length, '?').join(', ');
      final List<Map<String, Object?>> splitRows = await db.rawQuery(
        '''
        SELECT
          d.id AS debt_id,
          d.source_transaction_id,
          d.contact_id,
          ct.name AS contact_name,
          d.principal_amount,
          d.remaining_amount,
          (SELECT COUNT(*) FROM debt_payments dp WHERE dp.debt_id = d.id) AS payment_count
        FROM debts d
        INNER JOIN contacts ct ON d.contact_id = ct.id
        WHERE d.source_transaction_id IN ($placeholders)
        ORDER BY d.id ASC
        ''',
        splitTrxIds,
      );
      for (final Map<String, Object?> row in splitRows) {
        final int? trxId = row['source_transaction_id'] as int?;
        if (trxId == null) continue;
        sharesByTrx
            .putIfAbsent(trxId, () => <SplitShareItemModel>[])
            .add(SplitShareItemModel.fromMap(row));
      }
    }

    if (sharesByTrx.isEmpty && tagsByTrx.isEmpty) {
      return items;
    }
    return items
        .map(
          (TransactionItemModel item) =>
              (sharesByTrx.containsKey(item.id) || tagsByTrx.containsKey(item.id))
                  ? item.copyWith(
                      splitShares: sharesByTrx[item.id],
                      tags: tagsByTrx[item.id],
                    )
                  : item,
        )
        .toList();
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
        COALESCE(SUM(CASE WHEN t.trx_type = 'INCOME' THEN t.pure_consumption_amount ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN t.trx_type = 'EXPENSE' THEN t.pure_consumption_amount ELSE 0 END), 0) AS total_pure_expense,
        COALESCE(SUM(CASE WHEN t.trx_type NOT IN ('INCOME', 'EXPENSE') OR (t.trx_type = 'EXPENSE' AND t.pure_consumption_amount = 0) THEN 1 ELSE 0 END), 0) AS mutation_count
      FROM transactions t
      WHERE t.trx_date >= ? AND t.trx_date < ?
        $walletClause
      GROUP BY month_num, week_num
      ''',
      args,
    );

    final Map<int, Map<int, List<int>>> monthWeekMap =
        <int, Map<int, List<int>>>{};
    for (final Map<String, Object?> r in rows) {
      final int m = (r['month_num'] as int?) ?? 0;
      final int w = ((r['week_num'] as int?) ?? 1).clamp(1, 5);
      final int inc = (r['total_income'] as int?) ?? 0;
      final int exp = (r['total_pure_expense'] as int?) ?? 0;
      final int mut = (r['mutation_count'] as int?) ?? 0;
      if (m < 1 || m > 12) continue;
      final Map<int, List<int>> weeks =
          monthWeekMap.putIfAbsent(m, () => <int, List<int>>{});
      final List<int> triple = weeks.putIfAbsent(w, () => <int>[0, 0, 0]);
      triple[0] += inc;
      triple[1] += exp;
      triple[2] += mut;
    }

    final List<MonthlySummaryModel> summaries = <MonthlySummaryModel>[];
    for (int month = 12; month >= 1; month--) {
      final Map<int, List<int>>? weekTotals = monthWeekMap[month];
      int mIncome = 0;
      int mExpense = 0;
      int mMutation = 0;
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
        final int wMut = weekTotals?[w]?[2] ?? 0;
        mIncome += wInc;
        mExpense += wExp;
        mMutation += wMut;
        if (wInc > 0 || wExp > 0 || wMut > 0) {
          weeks.add(
            WeeklyBreakdownModel(
              weekNumber: w,
              startDay: startDay,
              endDay: endDay,
              totalIncome: wInc,
              totalPureExpense: wExp,
              mutationCount: wMut,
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
          mutationCount: mMutation,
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

