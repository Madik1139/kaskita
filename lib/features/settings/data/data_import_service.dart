import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/date_formatter.dart';
import 'spreadsheet_reader.dart';

class ImportedTransactionDraft {
  const ImportedTransactionDraft({
    required this.date,
    required this.trxType, // 'EXPENSE', 'INCOME', 'TRANSFER'
    required this.walletName,
    required this.amount,
    this.targetWalletName,
    this.categoryName,
    this.note = '',
    this.description = '',
  });

  final DateTime date;
  final String trxType;
  final String walletName;
  final String? targetWalletName;
  final String? categoryName;
  final int amount;
  final String note;
  final String description;
}

class ImportPreviewResult {
  const ImportPreviewResult({
    required this.fileName,
    required this.detectedFormat,
    required this.drafts,
    required this.skippedRows,
    required this.newWalletNames,
    required this.newCategoryNames,
  });

  final String fileName;
  final String detectedFormat;
  final List<ImportedTransactionDraft> drafts;
  final int skippedRows;
  final List<String> newWalletNames;
  final List<String> newCategoryNames;
}

/// Layanan Impor Massal Transaksi dari CSV / Excel (`.xlsx` / `.xls` / `.csv`)
/// dengan dukungan otomatis untuk format ekspor **Money Manager (Realbyte)** & **KasKita CSV**.
class DataImportService {
  const DataImportService(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<ImportPreviewResult?> pickAndParseFile() async {
    final PlatformFile? picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: <String>['csv', 'xlsx', 'xls', 'tsv'],
    );
    if (picked == null || picked.path == null) {
      return null;
    }
    final File file = File(picked.path!);
    if (!await file.exists()) {
      return null;
    }
    final Uint8List bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      return null;
    }
    return parseBytes(bytes, fileName: picked.name);
  }

  Future<ImportPreviewResult> parseBytes(
    Uint8List bytes, {
    required String fileName,
  }) async {
    final List<List<String>> rows =
        SpreadsheetReader.readBytes(bytes, fileName: fileName);
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> existingWallets = await db.query(
      'wallets',
      columns: <String>['name'],
      where: 'is_archived = 0',
    );
    final List<Map<String, Object?>> existingCategories = await db.query(
      'categories',
      columns: <String>['name'],
    );
    return parseMatrix(
      rows,
      fileName: fileName,
      existingWalletNames: existingWallets
          .map((Map<String, Object?> r) => (r['name'] as String?) ?? '')
          .where((String s) => s.isNotEmpty)
          .toList(),
      existingCategoryNames: existingCategories
          .map((Map<String, Object?> r) => (r['name'] as String?) ?? '')
          .where((String s) => s.isNotEmpty)
          .toList(),
    );
  }

  static ImportPreviewResult parseMatrix(
    List<List<String>> rows, {
    required String fileName,
    List<String> existingWalletNames = const <String>[],
    List<String> existingCategoryNames = const <String>[],
  }) {
    if (rows.length < 2) {
      return ImportPreviewResult(
        fileName: fileName,
        detectedFormat: 'Unknown',
        drafts: const <ImportedTransactionDraft>[],
        skippedRows: 0,
        newWalletNames: const <String>[],
        newCategoryNames: const <String>[],
      );
    }

    // Cari baris header (kadang file e-Statement punya beberapa baris metadata di atas)
    int headerRowIdx = -1;
    for (int i = 0; i < rows.length && i < 15; i++) {
      final List<String> lower =
          rows[i].map((String c) => c.trim().toLowerCase()).toList();
      final bool hasDate = lower.any(
        (String h) => h == 'date' || h == 'tanggal' || h == 'period',
      );
      final bool hasAmountOrType = lower.any(
        (String h) =>
            h.contains('amount') ||
            h.contains('jumlah') ||
            h.contains('idr') ||
            h.contains('cashflow') ||
            h.contains('dompet') ||
            h.contains('income/expense') ||
            h.contains('pendapatan/pengeluaran'),
      );
      if (hasDate && hasAmountOrType) {
        headerRowIdx = i;
        break;
      }
    }

    if (headerRowIdx < 0) {
      return ImportPreviewResult(
        fileName: fileName,
        detectedFormat: 'Unknown',
        drafts: const <ImportedTransactionDraft>[],
        skippedRows: rows.length,
        newWalletNames: const <String>[],
        newCategoryNames: const <String>[],
      );
    }

    final List<String> headers =
        rows[headerRowIdx].map((String c) => c.trim().toLowerCase()).toList();
    final bool isKasKitaCsv = headers.any(
      (String h) =>
          h == 'tipe transaksi' ||
          h == 'transaction type' ||
          h == 'dompet asal' ||
          h == 'source wallet',
    );
    final String detectedFormat =
        isKasKitaCsv ? 'KasKita CSV' : 'Money Manager';

    final int idxDate = _findCol(headers, <String>['date', 'tanggal']);
    final int idxType = _findCol(headers, <String>[
      'tipe transaksi',
      'transaction type',
      'income/expense',
      'pendapatan/pengeluaran',
      'type',
      'jenis',
    ]);
    final int idxWallet = _findCol(headers, <String>[
      'dompet asal',
      'source wallet',
      'account',
      'aset',
      'akun',
      'wallet',
      'dompet',
    ]);
    final int idxTargetWallet = _findCol(headers, <String>[
      'dompet tujuan',
      'target wallet',
    ]);
    final int idxCategory = _findCol(headers, <String>[
      'kategori',
      'category',
    ]);
    final int idxAmount = _findCol(headers, <String>[
      'keluar/masuk dompet (rp)',
      'wallet cashflow (rp)',
      'idr',
      'amount',
      'jumlah',
      'total',
      'nominal',
    ]);
    final int idxNote = _findCol(headers, <String>[
      'catatan',
      'note',
    ]);
    final int idxDesc = _findCol(headers, <String>[
      'deskripsi',
      'description',
      'memo',
    ]);

    final List<ImportedTransactionDraft> drafts = <ImportedTransactionDraft>[];
    int skipped = 0;

    for (int i = headerRowIdx + 1; i < rows.length; i++) {
      final List<String> r = rows[i];
      String cell(int idx) => (idx >= 0 && idx < r.length) ? r[idx].trim() : '';

      final DateTime? date = _parseDate(cell(idxDate));
      final int amount = _parseAmount(cell(idxAmount));
      if (date == null || amount <= 0) {
        skipped++;
        continue;
      }

      final String rawType = cell(idxType).toLowerCase();
      String? trxType;
      String? targetWallet =
          idxTargetWallet >= 0 ? cell(idxTargetWallet) : null;
      String? category = idxCategory >= 0 ? cell(idxCategory) : null;

      if (rawType == 'expense' ||
          rawType == 'pengeluaran' ||
          rawType == 'exp.') {
        trxType = 'EXPENSE';
      } else if (rawType == 'income' ||
          rawType == 'pendapatan' ||
          rawType == 'pemasukan' ||
          rawType == 'inc.') {
        trxType = 'INCOME';
      } else if (rawType == 'transfer' ||
          rawType == 'transfer-out' ||
          rawType == 'transfer keluar') {
        trxType = 'TRANSFER';
        // Pada ekspor Money Manager, akun tujuan transfer disimpan di kolom Category
        if (!isKasKitaCsv && (targetWallet == null || targetWallet.isEmpty)) {
          targetWallet = category;
          category = null;
        }
      } else {
        skipped++;
        continue;
      }

      final String walletName =
          cell(idxWallet).isNotEmpty ? cell(idxWallet) : 'Dompet Tunai';
      if (trxType == 'TRANSFER' &&
          (targetWallet == null ||
              targetWallet.isEmpty ||
              targetWallet.toLowerCase() == walletName.toLowerCase())) {
        skipped++;
        continue;
      }

      final String note = cell(idxNote);
      final String desc = cell(idxDesc);
      drafts.add(
        ImportedTransactionDraft(
          date: date,
          trxType: trxType,
          walletName: walletName,
          targetWalletName: targetWallet?.isEmpty ?? true ? null : targetWallet,
          categoryName:
              (trxType == 'TRANSFER' || (category?.isEmpty ?? true))
                  ? null
                  : category,
          amount: amount,
          note: note.isNotEmpty ? note : (category ?? trxType),
          description: desc,
        ),
      );
    }

    final Set<String> existingWalletLower =
        existingWalletNames.map((String e) => e.toLowerCase()).toSet();
    final Set<String> existingCatLower =
        existingCategoryNames.map((String e) => e.toLowerCase()).toSet();
    final Set<String> newWallets = <String>{};
    final Set<String> newCategories = <String>{};

    for (final ImportedTransactionDraft d in drafts) {
      if (!existingWalletLower.contains(d.walletName.toLowerCase())) {
        newWallets.add(d.walletName);
      }
      if (d.targetWalletName != null &&
          !existingWalletLower.contains(d.targetWalletName!.toLowerCase())) {
        newWallets.add(d.targetWalletName!);
      }
      if (d.categoryName != null &&
          !existingCatLower.contains(d.categoryName!.toLowerCase())) {
        newCategories.add(d.categoryName!);
      }
    }

    return ImportPreviewResult(
      fileName: fileName,
      detectedFormat: detectedFormat,
      drafts: drafts,
      skippedRows: skipped,
      newWalletNames: newWallets.toList(),
      newCategoryNames: newCategories.toList(),
    );
  }

  /// Menyimpan seluruh hasil impor secara atomik ke SQLite (`db.transaction`)
  /// beserta pembuatan dompet/kategori baru dan pembaruan saldo dompet.
  Future<int> commitImport(List<ImportedTransactionDraft> drafts) async {
    if (drafts.isEmpty) return 0;
    final Database db = await _dbHelper.database;

    return db.transaction<int>((Transaction txn) async {
      final List<Map<String, Object?>> walletRows = await txn.query(
        'wallets',
        where: 'is_archived = 0',
      );
      final Map<String, int> walletIdByName = <String, int>{};
      final Map<int, int> walletBalanceById = <int, int>{};
      for (final Map<String, Object?> r in walletRows) {
        final int id = r['id']! as int;
        final String name = (r['name'] as String?) ?? '';
        walletIdByName[name.toLowerCase()] = id;
        walletBalanceById[id] = (r['current_balance'] as int?) ?? 0;
      }

      final List<Map<String, Object?>> catRows = await txn.query('categories');
      final Map<String, int> catIdByKey = <String, int>{};
      for (final Map<String, Object?> r in catRows) {
        final int id = r['id']! as int;
        final String name = (r['name'] as String?) ?? '';
        final String type = (r['type'] as String?) ?? 'EXPENSE';
        catIdByKey['$type:${name.toLowerCase()}'] = id;
      }

      Future<int> ensureWallet(String name) async {
        final String key = name.trim().toLowerCase();
        if (walletIdByName.containsKey(key)) {
          return walletIdByName[key]!;
        }
        final int id = await txn.insert('wallets', <String, Object?>{
          'name': name.trim(),
          'type': _inferWalletType(name),
          'initial_balance': 0,
          'current_balance': 0,
          'is_archived': 0,
          'exclude_from_total': 0,
        });
        walletIdByName[key] = id;
        walletBalanceById[id] = 0;
        return id;
      }

      Future<int?> ensureCategory(String? name, String trxType) async {
        if (trxType != 'EXPENSE' && trxType != 'INCOME') return null;
        final String clean =
            (name == null || name.trim().isEmpty) ? 'Lainnya' : name.trim();
        final String key = '$trxType:${clean.toLowerCase()}';
        if (catIdByKey.containsKey(key)) {
          return catIdByKey[key];
        }
        final int id = await txn.insert('categories', <String, Object?>{
          'name': clean,
          'type': trxType,
          'icon_name': trxType == 'INCOME' ? 'wallet' : 'shopping_bag',
          'color_hex': trxType == 'INCOME' ? '#0D7A5F' : '#0F5247',
          'is_default': 0,
          'sort_order': catIdByKey.length + 1,
        });
        catIdByKey[key] = id;
        return id;
      }

      int insertedCount = 0;
      for (final ImportedTransactionDraft d in drafts) {
        final int walletId = await ensureWallet(d.walletName);
        int? targetWalletId;
        if (d.trxType == 'TRANSFER' && d.targetWalletName != null) {
          targetWalletId = await ensureWallet(d.targetWalletName!);
        }
        final int? categoryId = await ensureCategory(d.categoryName, d.trxType);

        final int pureAmount = d.trxType == 'TRANSFER' ? 0 : d.amount;
        await txn.insert('transactions', <String, Object?>{
          'wallet_id': walletId,
          'target_wallet_id': targetWalletId,
          'category_id': categoryId,
          'trx_type': d.trxType,
          'total_wallet_amount': d.amount,
          'pure_consumption_amount': pureAmount,
          'note': d.note,
          'description': d.description.isEmpty ? null : d.description,
          'trx_date': (d.date.hour != 0 || d.date.minute != 0)
              ? DateFormatter.toIsoDateTime(d.date)
              : DateFormatter.toIsoDate(d.date),
        });

        if (d.trxType == 'EXPENSE') {
          walletBalanceById[walletId] =
              (walletBalanceById[walletId] ?? 0) - d.amount;
        } else if (d.trxType == 'INCOME') {
          walletBalanceById[walletId] =
              (walletBalanceById[walletId] ?? 0) + d.amount;
        } else if (d.trxType == 'TRANSFER' && targetWalletId != null) {
          walletBalanceById[walletId] =
              (walletBalanceById[walletId] ?? 0) - d.amount;
          walletBalanceById[targetWalletId] =
              (walletBalanceById[targetWalletId] ?? 0) + d.amount;
        }
        insertedCount++;
      }

      for (final MapEntry<int, int> entry in walletBalanceById.entries) {
        await txn.update(
          'wallets',
          <String, Object?>{'current_balance': entry.value},
          where: 'id = ?',
          whereArgs: <Object>[entry.key],
        );
      }

      return insertedCount;
    });
  }

  static int _findCol(List<String> headers, List<String> candidates) {
    for (final String c in candidates) {
      final int exact = headers.indexOf(c);
      if (exact >= 0) return exact;
    }
    for (final String c in candidates) {
      final int partial = headers.indexWhere((String h) => h.contains(c));
      if (partial >= 0) return partial;
    }
    return -1;
  }

  static String _inferWalletType(String name) {
    final String lower = name.toLowerCase();
    if (lower.contains('bank') ||
        lower.contains('bca') ||
        lower.contains('mandiri') ||
        lower.contains('bri') ||
        lower.contains('bni') ||
        lower.contains('cimb') ||
        lower.contains('bsi') ||
        lower.contains('jago') ||
        lower.contains('seabank')) {
      return 'BANK';
    }
    if (lower.contains('gopay') ||
        lower.contains('ovo') ||
        lower.contains('dana') ||
        lower.contains('shopee') ||
        lower.contains('linkaja') ||
        lower.contains('ewallet')) {
      return 'EWALLET';
    }
    return 'CASH';
  }

  static DateTime? _parseDate(String raw) {
    final String s = raw.trim();
    if (s.isEmpty) return null;

    // Excel serial date (misal 46020 atau 46020.4861)
    final double? serial = double.tryParse(s);
    if (serial != null && serial > 20000 && serial < 90000) {
      final int days = serial.floor();
      final int seconds = ((serial - days) * 86400).round();
      return DateTime(1899, 12, 30)
          .add(Duration(days: days, seconds: seconds));
    }

    final DateTime? iso = DateTime.tryParse(s);
    if (iso != null) return iso;

    // DD/MM/YYYY, DD/MM/YY, DD.MM.YYYY, DD-MM-YYYY (dengan opsional HH:mm)
    final RegExp dmy = RegExp(
      r'^(\d{1,2})[./-](\d{1,2})[./-](\d{2,4})(?:\s+(\d{1,2}):(\d{2}))?',
    );
    final RegExpMatch? m = dmy.firstMatch(s);
    if (m != null) {
      int a = int.parse(m.group(1)!);
      int b = int.parse(m.group(2)!);
      int year = int.parse(m.group(3)!);
      if (year < 100) year += 2000;
      final int hour = m.group(4) != null ? int.parse(m.group(4)!) : 0;
      final int minute = m.group(5) != null ? int.parse(m.group(5)!) : 0;
      // Jika b > 12 (format MM/DD/YYYY dari Money Manager EN), tukar bulan & hari
      if (b > 12 && a <= 12) {
        final int tmp = a;
        a = b;
        b = tmp;
      }
      if (b >= 1 && b <= 12 && a >= 1 && a <= 31) {
        return DateTime(year, b, a, hour, minute);
      }
    }
    return null;
  }

  static int _parseAmount(String raw) {
    String s = raw.trim().replaceAll(RegExp(r'[^0-9,.-]'), '');
    if (s.isEmpty) return 0;
    s = s.replaceAll('-', '');

    // Deteksi pemisah desimal di akhir (`,00` atau `.00`)
    if (RegExp(r',\d{1,2}$').hasMatch(s)) {
      s = s.substring(0, s.lastIndexOf(','));
    } else if (RegExp(r'\.\d{1,2}$').hasMatch(s)) {
      s = s.substring(0, s.lastIndexOf('.'));
    }
    final String digits = s.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }
}
