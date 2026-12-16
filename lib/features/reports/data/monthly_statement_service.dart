import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/export_file_helper.dart';
import '../../settings/data/backup_restore_service.dart';
import '../../transactions/data/transaction_query_repository.dart';
import '../../transactions/models/transaction_model.dart';
import '../models/monthly_statement_model.dart';
import '../models/report_models.dart';
import 'monthly_statement_pdf_builder.dart';

/// Layanan pembangun & pengekspor e-Statement Bulanan (PDF Rekening Koran & CSV Bulanan).
class MonthlyStatementService {
  const MonthlyStatementService(
    this._dbHelper,
    this._transactionQueryRepository,
  );

  final DatabaseHelper _dbHelper;
  final TransactionQueryRepository _transactionQueryRepository;

  /// Mengumpulkan seluruh data e-Statement bulan tertentu (saldo awal/akhir,
  /// ringkasan arus kas, rincian kategori, dan mutasi kronologis dengan saldo berjalan).
  Future<MonthlyStatementData> buildStatementData({
    required int year,
    required int month,
    int? walletId,
    required String languageCode,
  }) {
    return buildStatementDataForRange(
      periodType: StatementPeriodType.monthly,
      startDate: DateTime(year, month, 1),
      endDateInclusive: DateTime(year, month + 1, 0),
      walletId: walletId,
      languageCode: languageCode,
    );
  }

  /// Mengumpulkan data e-Statement untuk periode Bulanan, Tahunan, atau Rentang Kustom.
  Future<MonthlyStatementData> buildStatementDataForRange({
    required StatementPeriodType periodType,
    required DateTime startDate,
    required DateTime endDateInclusive,
    int? walletId,
    required String languageCode,
  }) async {
    final DateTime normalizedStart =
        DateTime(startDate.year, startDate.month, startDate.day);
    final DateTime normalizedEnd = DateTime(
      endDateInclusive.year,
      endDateInclusive.month,
      endDateInclusive.day,
    );
    final DateTime effectiveStart =
        normalizedStart.isAfter(normalizedEnd) ? normalizedEnd : normalizedStart;
    final DateTime effectiveEnd =
        normalizedStart.isAfter(normalizedEnd) ? normalizedStart : normalizedEnd;

    final bool isEn = languageCode.toLowerCase().startsWith('en');
    final Database db = await _dbHelper.database;

    final List<Map<String, Object?>> walletRows = await db.query(
      'wallets',
      where: walletId != null ? 'id = ?' : 'is_archived = 0',
      whereArgs: walletId != null ? <Object>[walletId] : null,
    );
    final Set<int> scopeWalletIds = <int>{};
    int currentBalance = 0;
    String walletName = isEn ? 'All Wallets' : 'Semua Dompet';
    for (final Map<String, Object?> row in walletRows) {
      final int id = (row['id'] as int?) ?? 0;
      scopeWalletIds.add(id);
      currentBalance += (row['current_balance'] as int?) ?? 0;
      if (walletId != null && id == walletId) {
        final String raw = (row['name'] as String?) ?? walletName;
        walletName = (raw == 'Dompet Tunai' && isEn) ? 'Cash Wallet' : raw;
      }
    }

    final DateTime rangeEndExclusive = DateTime(
      effectiveEnd.year,
      effectiveEnd.month,
      effectiveEnd.day + 1,
    );
    final String endExclusiveIso = DateFormatter.toIsoDate(rangeEndExclusive);

    final int deltaAfterRange = await _computeNetDeltaFromDate(
      db,
      startDateIso: endExclusiveIso,
      walletId: walletId,
      scopeWalletIds: scopeWalletIds,
    );
    final int closingBalance = currentBalance - deltaAfterRange;

    final List<TransactionItemModel> periodTransactions =
        await _transactionQueryRepository.getTransactionsByDateRange(
      startDate: effectiveStart,
      endDateInclusive: effectiveEnd,
      selectedWalletId: walletId,
    );

    // Urutkan kronologis ASC agar saldo berjalan rapi seperti rekening koran bank.
    final List<TransactionItemModel> chronological =
        List<TransactionItemModel>.from(periodTransactions)
          ..sort((TransactionItemModel a, TransactionItemModel b) {
            final int cmp = a.trxDate.compareTo(b.trxDate);
            return cmp != 0 ? cmp : a.id.compareTo(b.id);
          });

    int totalCashIn = 0;
    int totalCashOut = 0;
    int totalIncome = 0;
    int totalPureExpense = 0;
    int totalReceivableLent = 0;
    int periodNetDelta = 0;

    final Map<String, _CategoryAgg> catAggMap = <String, _CategoryAgg>{};
    final List<_MonthAgg> monthAggs = periodType == StatementPeriodType.annual
        ? List<_MonthAgg>.generate(12, (int i) => _MonthAgg(i + 1))
        : const <_MonthAgg>[];

    for (final TransactionItemModel item in chronological) {
      final ({int cashIn, int cashOut}) flow = _resolveCashflowForScope(
        item,
        walletId: walletId,
        scopeWalletIds: scopeWalletIds,
      );
      totalCashIn += flow.cashIn;
      totalCashOut += flow.cashOut;
      periodNetDelta += (flow.cashIn - flow.cashOut);

      _MonthAgg? monthAgg;
      if (monthAggs.isNotEmpty) {
        final DateTime? parsedDate = DateTime.tryParse(item.trxDate);
        if (parsedDate != null &&
            parsedDate.month >= 1 &&
            parsedDate.month <= 12) {
          monthAgg = monthAggs[parsedDate.month - 1];
          monthAgg.cashIn += flow.cashIn;
          monthAgg.cashOut += flow.cashOut;
          monthAgg.count += 1;
        }
      }

      if (item.trxType == 'INCOME') {
        totalIncome += item.pureConsumptionAmount;
        if (monthAgg != null) {
          monthAgg.income += item.pureConsumptionAmount;
        }
      } else if (item.trxType == 'EXPENSE') {
        totalPureExpense += item.pureConsumptionAmount;
        if (monthAgg != null) {
          monthAgg.pureExpense += item.pureConsumptionAmount;
        }
        if (item.totalWalletAmount > item.pureConsumptionAmount) {
          totalReceivableLent +=
              (item.totalWalletAmount - item.pureConsumptionAmount);
        }
        if (item.pureConsumptionAmount > 0) {
          final String catName =
              item.categoryName ?? (isEn ? 'Other' : 'Lainnya');
          final _CategoryAgg agg = catAggMap.putIfAbsent(
            catName,
            () => _CategoryAgg(
              name: catName,
              iconName: item.categoryIcon ?? 'more_horizontal',
              colorHex: item.categoryColor ?? '#686B73',
            ),
          );
          agg.amount += item.pureConsumptionAmount;
          agg.count += 1;
        }
      } else if (item.trxType == 'RECEIVABLE_OUT') {
        totalReceivableLent += item.displayMutationAmount;
      }
    }

    final int openingBalance = closingBalance - periodNetDelta;

    int running = openingBalance;
    final List<StatementEntryItem> entries = <StatementEntryItem>[];
    for (final TransactionItemModel item in chronological) {
      final ({int cashIn, int cashOut}) flow = _resolveCashflowForScope(
        item,
        walletId: walletId,
        scopeWalletIds: scopeWalletIds,
      );
      running += (flow.cashIn - flow.cashOut);

      final String typeLabel = _resolveTypeLabel(item.trxType, isEn: isEn);
      final String categoryLabel = _resolveCategoryLabel(item, isEn: isEn);
      final String walletLabel = _resolveWalletLabel(item, isEn: isEn);
      final String splitDetail = _resolveSplitDetail(item, isEn: isEn);

      entries.add(
        StatementEntryItem(
          id: item.id,
          trxDate: item.trxDate,
          trxType: item.trxType,
          typeLabel: typeLabel,
          categoryLabel: categoryLabel,
          walletLabel: walletLabel,
          note: item.note,
          cashIn: flow.cashIn,
          cashOut: flow.cashOut,
          pureAmount: item.pureConsumptionAmount,
          runningBalance: running,
          isSplitTalangan: item.isSplitTalangan,
          splitDetailLabel: splitDetail,
        ),
      );
    }

    final List<_CategoryAgg> sortedAggs = catAggMap.values.toList()
      ..sort((_CategoryAgg a, _CategoryAgg b) => b.amount.compareTo(a.amount));
    final List<CategoryBreakdownItem> breakdown = sortedAggs
        .map(
          (_CategoryAgg a) => CategoryBreakdownItem(
            categoryName: a.name,
            iconName: a.iconName,
            colorHex: a.colorHex,
            totalAmount: a.amount,
            percentage: totalPureExpense > 0
                ? (a.amount / totalPureExpense) * 100.0
                : 0.0,
            transactionCount: a.count,
          ),
        )
        .toList();

    final List<StatementMonthlySummaryItem> monthlySummary = monthAggs
        .map(
          (_MonthAgg m) => StatementMonthlySummaryItem(
            month: m.month,
            cashIn: m.cashIn,
            cashOut: m.cashOut,
            income: m.income,
            pureExpense: m.pureExpense,
            transactionCount: m.count,
          ),
        )
        .toList();

    return MonthlyStatementData(
      year: effectiveStart.year,
      month: effectiveStart.month,
      walletId: walletId,
      walletName: walletName,
      generatedAt: DateTime.now(),
      openingBalance: openingBalance,
      closingBalance: closingBalance,
      totalCashIn: totalCashIn,
      totalCashOut: totalCashOut,
      totalIncome: totalIncome,
      totalPureExpense: totalPureExpense,
      totalReceivableLent: totalReceivableLent,
      categoryBreakdown: breakdown,
      entries: entries,
      periodType: periodType,
      startDate: effectiveStart,
      endDate: effectiveEnd,
      monthlyBreakdown: monthlySummary,
    );
  }

  /// Menghasilkan dokumen `.pdf` e-Statement Bulanan sebagai `Uint8List`.
  Future<Uint8List> buildMonthlyPdfBytes({
    required int year,
    required int month,
    int? walletId,
    required String languageCode,
  }) async {
    final MonthlyStatementData data = await buildStatementData(
      year: year,
      month: month,
      walletId: walletId,
      languageCode: languageCode,
    );
    return MonthlyStatementPdfBuilder.build(data, languageCode: languageCode);
  }

  /// Menghasilkan string `.csv` e-Statement lengkap dengan header ringkasan & saldo berjalan.
  String buildMonthlyCsv(
    MonthlyStatementData data, {
    required String languageCode,
  }) {
    final bool isEn = languageCode.toLowerCase().startsWith('en');
    final String periodTag = _resolvePeriodTag(data);
    final String docTitle = _resolveCsvHeaderTitle(data.periodType, isEn: isEn);

    final List<List<dynamic>> rows = <List<dynamic>>[
      <dynamic>[
        docTitle,
        periodTag,
        BackupRestoreService.sanitizeCsvCell(data.walletName),
      ],
      <dynamic>[
        isEn ? 'Opening Balance (Rp)' : 'Saldo Awal (Rp)',
        data.openingBalance,
        isEn ? 'Closing Balance (Rp)' : 'Saldo Akhir (Rp)',
        data.closingBalance,
      ],
      <dynamic>[
        isEn ? 'Pure Income (Rp)' : 'Pemasukan Murni (Rp)',
        data.totalIncome,
        isEn ? 'Pure Expense (Rp)' : 'Konsumsi Murni (Rp)',
        data.totalPureExpense,
        isEn ? 'Receivables / Split (Rp)' : 'Piutang / Talangan (Rp)',
        data.totalReceivableLent,
      ],
      const <dynamic>[],
      if (isEn)
        <dynamic>[
          'Date',
          'Type',
          'Category',
          'Wallet',
          'Note',
          'Split Detail',
          'Cash In (Rp)',
          'Cash Out (Rp)',
          'Pure Expense/Income (Rp)',
          'Running Balance (Rp)',
        ]
      else
        <dynamic>[
          'Tanggal',
          'Tipe',
          'Kategori',
          'Dompet',
          'Catatan',
          'Rincian Talangan',
          'Masuk Dompet (Rp)',
          'Keluar Dompet (Rp)',
          'Konsumsi/Pemasukan Murni (Rp)',
          'Saldo Berjalan (Rp)',
        ],
      ...data.entries.map(
        (StatementEntryItem e) => <dynamic>[
          BackupRestoreService.sanitizeCsvCell(e.trxDate),
          BackupRestoreService.sanitizeCsvCell(e.typeLabel),
          BackupRestoreService.sanitizeCsvCell(e.categoryLabel),
          BackupRestoreService.sanitizeCsvCell(e.walletLabel),
          BackupRestoreService.sanitizeCsvCell(e.note),
          BackupRestoreService.sanitizeCsvCell(e.splitDetailLabel),
          e.cashIn,
          e.cashOut,
          e.pureAmount,
          e.runningBalance,
        ],
      ),
    ];

    return csv.encode(rows);
  }

  Future<({String fileName, Uint8List bytes, String mimeType, String shareText})>
      _prepareStatementPayload({
    required StatementPeriodType periodType,
    required DateTime startDate,
    required DateTime endDateInclusive,
    int? walletId,
    required StatementExportFormat format,
    required String languageCode,
  }) async {
    final bool isEn = languageCode.toLowerCase().startsWith('en');
    final MonthlyStatementData data = await buildStatementDataForRange(
      periodType: periodType,
      startDate: startDate,
      endDateInclusive: endDateInclusive,
      walletId: walletId,
      languageCode: languageCode,
    );

    final String periodTag = _resolvePeriodTag(data);
    final String walletSlug = walletId != null
        ? '_${data.walletName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '')}'
        : '';
    final bool isPdf = format == StatementExportFormat.pdf;
    final String ext = isPdf ? 'pdf' : 'csv';
    final String fileName = 'kaskita_estatement_$periodTag$walletSlug.$ext';
    final String mimeType = isPdf ? 'application/pdf' : 'text/csv';

    final Uint8List bytes;
    if (isPdf) {
      bytes = await MonthlyStatementPdfBuilder.build(
        data,
        languageCode: languageCode,
      );
    } else {
      final String csvText = buildMonthlyCsv(data, languageCode: languageCode);
      bytes = Uint8List.fromList(utf8.encode(csvText));
    }

    final String sharePrefix =
        _resolveCsvHeaderTitle(data.periodType, isEn: isEn);
    final String shareText = '$sharePrefix $periodTag (${data.walletName})';

    return (
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
      shareText: shareText,
    );
  }

  /// Membuat file `.pdf` atau `.csv` e-Statement di folder sementara lalu membagikannya.
  Future<void> exportAndShareStatement({
    required int year,
    required int month,
    StatementPeriodType periodType = StatementPeriodType.monthly,
    DateTime? startDate,
    DateTime? endDateInclusive,
    int? walletId,
    required StatementExportFormat format,
    required String languageCode,
  }) async {
    final ({DateTime start, DateTime end}) range = _resolveEffectiveRange(
      periodType: periodType,
      year: year,
      month: month,
      startDate: startDate,
      endDateInclusive: endDateInclusive,
    );
    final ({String fileName, Uint8List bytes, String mimeType, String shareText})
        payload = await _prepareStatementPayload(
      periodType: periodType,
      startDate: range.start,
      endDateInclusive: range.end,
      walletId: walletId,
      format: format,
      languageCode: languageCode,
    );
    await ExportFileHelper.shareBytes(
      fileName: payload.fileName,
      bytes: payload.bytes,
      text: payload.shareText,
    );
  }

  /// Membuat file `.pdf` atau `.csv` e-Statement lalu menyimpannya langsung ke perangkat.
  /// Mengembalikan `true` jika berhasil disimpan, atau `false` jika dibatalkan pengguna.
  Future<bool> saveStatementToDevice({
    required int year,
    required int month,
    StatementPeriodType periodType = StatementPeriodType.monthly,
    DateTime? startDate,
    DateTime? endDateInclusive,
    int? walletId,
    required StatementExportFormat format,
    required String languageCode,
  }) async {
    final ({DateTime start, DateTime end}) range = _resolveEffectiveRange(
      periodType: periodType,
      year: year,
      month: month,
      startDate: startDate,
      endDateInclusive: endDateInclusive,
    );
    final ({String fileName, Uint8List bytes, String mimeType, String shareText})
        payload = await _prepareStatementPayload(
      periodType: periodType,
      startDate: range.start,
      endDateInclusive: range.end,
      walletId: walletId,
      format: format,
      languageCode: languageCode,
    );
    return ExportFileHelper.saveBytesToDevice(
      fileName: payload.fileName,
      bytes: payload.bytes,
      mimeType: payload.mimeType,
      dialogTitle: payload.shareText,
    );
  }

  static ({DateTime start, DateTime end}) _resolveEffectiveRange({
    required StatementPeriodType periodType,
    required int year,
    required int month,
    DateTime? startDate,
    DateTime? endDateInclusive,
  }) {
    if (periodType == StatementPeriodType.annual) {
      return (start: DateTime(year, 1, 1), end: DateTime(year, 12, 31));
    }
    if (periodType == StatementPeriodType.custom &&
        startDate != null &&
        endDateInclusive != null) {
      return (start: startDate, end: endDateInclusive);
    }
    return (start: DateTime(year, month, 1), end: DateTime(year, month + 1, 0));
  }

  static String _resolvePeriodTag(MonthlyStatementData data) {
    switch (data.periodType) {
      case StatementPeriodType.annual:
        return data.year.toString().padLeft(4, '0');
      case StatementPeriodType.custom:
        return '${DateFormatter.toIsoDate(data.effectiveStartDate)}_${DateFormatter.toIsoDate(data.effectiveEndDate)}';
      case StatementPeriodType.monthly:
        return '${data.year.toString().padLeft(4, '0')}-${data.month.toString().padLeft(2, '0')}';
    }
  }

  static String _resolveCsvHeaderTitle(
    StatementPeriodType type, {
    required bool isEn,
  }) {
    switch (type) {
      case StatementPeriodType.annual:
        return isEn
            ? 'KasKita Annual e-Statement'
            : 'KasKita e-Statement Tahunan';
      case StatementPeriodType.custom:
        return isEn
            ? 'KasKita Custom e-Statement'
            : 'KasKita e-Statement Periode Kustom';
      case StatementPeriodType.monthly:
        return isEn
            ? 'KasKita Monthly e-Statement'
            : 'KasKita e-Statement Bulanan';
    }
  }

  Future<int> _computeNetDeltaFromDate(
    Database db, {
    required String startDateIso,
    required int? walletId,
    required Set<int> scopeWalletIds,
  }) async {
    final String walletClause = walletId != null
        ? 'AND (wallet_id = ? OR target_wallet_id = ?)'
        : '';
    final List<Object> args = <Object>[
      startDateIso,
      if (walletId != null) ...<Object>[walletId, walletId],
    ];
    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT trx_type, wallet_id, target_wallet_id, total_wallet_amount
      FROM transactions
      WHERE trx_date >= ? $walletClause
      ''',
      args,
    );
    int delta = 0;
    for (final Map<String, Object?> r in rows) {
      final String trxType = (r['trx_type'] as String?) ?? '';
      final int? wId = r['wallet_id'] as int?;
      final int? twId = r['target_wallet_id'] as int?;
      final int amt = (r['total_wallet_amount'] as int?) ?? 0;
      if (amt <= 0) continue;

      final ({int cashIn, int cashOut}) flow = _computeFlow(
        trxType: trxType,
        srcWalletId: wId,
        targetWalletId: twId,
        amount: amt,
        selectedWalletId: walletId,
        scopeWalletIds: scopeWalletIds,
      );
      delta += (flow.cashIn - flow.cashOut);
    }
    return delta;
  }

  static ({int cashIn, int cashOut}) _resolveCashflowForScope(
    TransactionItemModel item, {
    required int? walletId,
    required Set<int> scopeWalletIds,
  }) =>
      _computeFlow(
        trxType: item.trxType,
        srcWalletId: item.walletId,
        targetWalletId: item.targetWalletId,
        amount: item.totalWalletAmount,
        selectedWalletId: walletId,
        scopeWalletIds: scopeWalletIds,
      );

  static ({int cashIn, int cashOut}) _computeFlow({
    required String trxType,
    required int? srcWalletId,
    required int? targetWalletId,
    required int amount,
    required int? selectedWalletId,
    required Set<int> scopeWalletIds,
  }) {
    if (amount <= 0) {
      return (cashIn: 0, cashOut: 0);
    }
    bool inScope(int? id) {
      if (id == null) return false;
      if (selectedWalletId != null) return id == selectedWalletId;
      return scopeWalletIds.contains(id);
    }

    if (trxType == 'TRANSFER') {
      final bool srcIn = inScope(srcWalletId);
      final bool dstIn = inScope(targetWalletId);
      if (srcIn && !dstIn) {
        return (cashIn: 0, cashOut: amount);
      }
      if (!srcIn && dstIn) {
        return (cashIn: amount, cashOut: 0);
      }
      return (cashIn: 0, cashOut: 0);
    }

    if (!inScope(srcWalletId)) {
      return (cashIn: 0, cashOut: 0);
    }

    if (trxType == 'INCOME' ||
        trxType == 'DEBT_IN' ||
        trxType == 'RECEIVABLE_SETTLE') {
      return (cashIn: amount, cashOut: 0);
    }
    if (trxType == 'EXPENSE' ||
        trxType == 'RECEIVABLE_OUT' ||
        trxType == 'PAYABLE_SETTLE') {
      return (cashIn: 0, cashOut: amount);
    }
    return (cashIn: 0, cashOut: 0);
  }

  static String _resolveTypeLabel(String trxType, {required bool isEn}) {
    switch (trxType) {
      case 'EXPENSE':
        return isEn ? 'Expense' : 'Pengeluaran';
      case 'INCOME':
        return isEn ? 'Income' : 'Pemasukan';
      case 'TRANSFER':
        return 'Transfer';
      case 'RECEIVABLE_OUT':
        return isEn ? 'Lent Out' : 'Piutang Keluar';
      case 'DEBT_IN':
        return isEn ? 'Borrowed' : 'Hutang Masuk';
      case 'RECEIVABLE_SETTLE':
        return isEn ? 'Installment In' : 'Terima Cicilan';
      case 'PAYABLE_SETTLE':
        return isEn ? 'Debt Paid' : 'Bayar Hutang';
      default:
        return trxType;
    }
  }

  static String _resolveCategoryLabel(
    TransactionItemModel item, {
    required bool isEn,
  }) {
    if (item.trxType == 'TRANSFER') {
      return isEn ? 'Cash Transfer' : 'Mutasi Kas';
    }
    if (item.trxType != 'EXPENSE' && item.trxType != 'INCOME') {
      return _resolveTypeLabel(item.trxType, isEn: isEn);
    }
    return item.categoryName ?? (isEn ? 'Other' : 'Lainnya');
  }

  static String _resolveWalletLabel(
    TransactionItemModel item, {
    required bool isEn,
  }) {
    final String w = item.walletName ?? (isEn ? 'Non-Cash' : 'Non-Tunai');
    if (item.trxType == 'TRANSFER' && item.targetWalletName != null) {
      return '$w -> ${item.targetWalletName}';
    }
    return w;
  }

  static String _resolveSplitDetail(
    TransactionItemModel item, {
    required bool isEn,
  }) {
    if (!item.isSplitTalangan) {
      return '';
    }
    final int friendShare = item.totalWalletAmount - item.pureConsumptionAmount;
    final String contacts = item.splitContactsSummary;
    final String pureStr = CurrencyFormatter.format(item.pureConsumptionAmount);
    final String friendStr = CurrencyFormatter.format(friendShare);
    if (isEn) {
      return contacts.isNotEmpty
          ? 'Your expense: $pureStr • Advance ($contacts): $friendStr'
          : 'Your expense: $pureStr • Friend advance: $friendStr';
    }
    return contacts.isNotEmpty
        ? 'Konsumsi Anda: $pureStr • Talangan ($contacts): $friendStr'
        : 'Konsumsi Anda: $pureStr • Talangan Teman: $friendStr';
  }
}

class _CategoryAgg {
  _CategoryAgg({
    required this.name,
    required this.iconName,
    required this.colorHex,
  });

  final String name;
  final String iconName;
  final String colorHex;
  int amount = 0;
  int count = 0;
}

class _MonthAgg {
  _MonthAgg(this.month);

  final int month;
  int cashIn = 0;
  int cashOut = 0;
  int income = 0;
  int pureExpense = 0;
  int count = 0;
}
