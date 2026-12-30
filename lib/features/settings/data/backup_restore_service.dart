import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/export_file_helper.dart';
import '../../transactions/data/receipt_storage_service.dart';
import 'backup_db_validator.dart';
import 'backup_zip_helper.dart';

/// Layanan Backup & Restore SQLite (`.zip` / `.json` / `.db`) serta Ekspor Laporan (`.csv`).
class BackupRestoreService {
  const BackupRestoreService(
    this._dbHelper, {
    this.receiptStorage = const ReceiptStorageService(),
  });

  final DatabaseHelper _dbHelper;
  final ReceiptStorageService receiptStorage;

  static const List<String> _orderedTables = <String>[
    'wallets',
    'categories',
    'contacts',
    'transactions',
    'debts',
    'debt_payments',
    'app_settings',
  ];

  static const List<String> _optionalTables = <String>[
    'category_budgets',
    'recurring_transactions',
    'transaction_templates',
    'tags',
    'transaction_tags',
  ];

  static const Set<String> _excludedSecuritySettingKeys = <String>{
    'fallback_app_pin',
    AppConstants.keyAppLockEnabled,
    'app_lock_pin',
    'pin_failed_attempts',
    'pin_lockout_until',
  };

  /// Membangun string JSON terstruktur berisi seluruh data 7 tabel SQLite + versi skema
  /// secara atomik di dalam satu transaksi baca (mengecualikan kunci keamanan lokal).
  Future<String> buildJsonBackupString() async {
    final Database db = await _dbHelper.database;
    final Map<String, Object?> tablesData =
        await db.transaction<Map<String, Object?>>((Transaction txn) async {
      final Map<String, Object?> data = <String, Object?>{};
      for (final String table in <String>[..._orderedTables, ..._optionalTables]) {
        if (table == 'app_settings') {
          final List<Map<String, Object?>> rows = await txn.query(table);
          data[table] = rows
              .where(
                (Map<String, Object?> r) => !_excludedSecuritySettingKeys
                    .contains(r['setting_key'] as String?),
              )
              .toList();
        } else {
          data[table] = await txn.query(table);
        }
      }
      return data;
    });

    final Map<String, Object?> payload = <String, Object?>{
      'app': AppConstants.appName,
      'app_version': AppConstants.appVersion,
      'schema_version': AppConstants.dbVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'tables': tablesData,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Memulihkan seluruh database dari string JSON dengan validasi versi skema & atomik.
  Future<void> restoreFromJsonString(String rawJson) async {
    late final Map<String, dynamic> decoded;
    try {
      final dynamic parsed = jsonDecode(rawJson);
      if (parsed is! Map<String, dynamic>) {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }
      decoded = parsed;
    } catch (_) {
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }

    if (decoded['app'] != AppConstants.appName) {
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }
    final int? schemaVersion = decoded['schema_version'] as int?;
    if (schemaVersion == null ||
        schemaVersion < 1 ||
        schemaVersion > AppConstants.dbVersion) {
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }

    final dynamic rawTables = decoded['tables'];
    if (rawTables is! Map<String, dynamic>) {
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }
    for (final String requiredTable in _orderedTables) {
      if (rawTables[requiredTable] is! List<dynamic>) {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }
    }

    final Database db = await _dbHelper.database;
    try {
      await db.transaction((Transaction txn) async {
        // Pertahankan kunci keamanan lokal perangkat (status PIN, fallback, lockout)
        final List<Map<String, Object?>> existingSettings =
            await txn.query('app_settings');
        final List<Map<String, Object?>> preservedSecurityRows =
            existingSettings
                .where(
                  (Map<String, Object?> r) => _excludedSecuritySettingKeys
                      .contains(r['setting_key'] as String?),
                )
                .toList();

        // Hapus urutan terbalik agar mematuhi Foreign Keys
        for (final String table in <String>[
          ..._optionalTables.reversed,
          ..._orderedTables.reversed,
        ]) {
          await txn.delete(table);
        }
        await txn.execute('DELETE FROM sqlite_sequence;');

        // Masukkan kembali data sesuai urutan relasi induk -> anak
        // Gunakan ConflictAlgorithm.abort agar duplikasi ID terdeteksi & di-rollback.
        final List<String> tablesToRestore = <String>[
          ..._orderedTables,
          for (final String opt in _optionalTables)
            if (rawTables[opt] is List<dynamic>) opt,
        ];
        for (final String table in tablesToRestore) {
          final Set<String> allowedCols =
              BackupDbValidator.allowedColumnsByTable[table] ??
                  const <String>{};
          final List<dynamic> rows = rawTables[table] as List<dynamic>;
          for (final dynamic item in rows) {
            if (item is! Map<String, dynamic>) {
              throw const AppException(AppErrorCode.backupRestoreFailed);
            }
            if (item.keys.any((String k) => !allowedCols.contains(k))) {
              throw const AppException(AppErrorCode.backupRestoreFailed);
            }
            if (table == 'app_settings' &&
                _excludedSecuritySettingKeys
                    .contains(item['setting_key'] as String?)) {
              continue;
            }
            await txn.insert(
              table,
              item.map<String, Object?>(
                (String k, dynamic v) => MapEntry<String, Object?>(k, v),
              ),
              conflictAlgorithm: ConflictAlgorithm.abort,
            );
          }
        }

        for (final Map<String, Object?> secRow in preservedSecurityRows) {
          await txn.insert(
            'app_settings',
            secRow,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });
    } catch (_) {
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }
  }

  /// Membangun string laporan transaksi berformat `.csv` dengan dukungan bahasa `id`/`en`.
  Future<String> buildTransactionsCsv({String languageCode = 'id'}) async {
    final bool isEn = languageCode.toLowerCase().startsWith('en');
    final String nonCashLabel = isEn ? 'Non-Cash' : 'Non-Tunai';
    final String debtBookLabel = isEn ? 'Debt Book' : 'Buku Hutang';
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT 
        t.id,
        t.trx_date,
        t.trx_type,
        COALESCE(w.name, ?) AS wallet_name,
        COALESCE(tw.name, '') AS target_wallet_name,
        COALESCE(c.name, ?) AS category_name,
        t.total_wallet_amount,
        t.pure_consumption_amount,
        COALESCE(t.note, '') AS note,
        COALESCE(t.description, '') AS description
      FROM transactions t
      LEFT JOIN wallets w ON t.wallet_id = w.id
      LEFT JOIN wallets tw ON t.target_wallet_id = tw.id
      LEFT JOIN categories c ON t.category_id = c.id
      ORDER BY t.trx_date DESC, t.id DESC
      ''',
      <Object>[nonCashLabel, debtBookLabel],
    );

    final List<List<dynamic>> csvRows = <List<dynamic>>[
      if (isEn)
        <dynamic>[
          'ID',
          'Date',
          'Transaction Type',
          'Source Wallet',
          'Target Wallet',
          'Category',
          'Wallet Cashflow (Rp)',
          'Pure Consumption/Income (Rp)',
          'Note',
          'Description',
        ]
      else
        <dynamic>[
          'ID',
          'Tanggal',
          'Tipe Transaksi',
          'Dompet Asal',
          'Dompet Tujuan',
          'Kategori',
          'Keluar/Masuk Dompet (Rp)',
          'Konsumsi/Pemasukan Murni (Rp)',
          'Catatan',
          'Deskripsi',
        ],
      ...rows.map((Map<String, Object?> r) {
        return <dynamic>[
          r['id'],
          sanitizeCsvCell(r['trx_date']),
          sanitizeCsvCell(r['trx_type']),
          sanitizeCsvCell(r['wallet_name']),
          sanitizeCsvCell(r['target_wallet_name']),
          sanitizeCsvCell(r['category_name']),
          r['total_wallet_amount'],
          r['pure_consumption_amount'],
          sanitizeCsvCell(r['note']),
          sanitizeCsvCell(r['description']),
        ];
      }),
    ];

    return csv.encode(csvRows);
  }

  /// Mencegah CSV Formula Injection (termasuk spasi/newline di awal sel)
  /// saat file dibuka di Excel / Google Sheets.
  static String sanitizeCsvCell(Object? value) {
    final String text = (value ?? '').toString();
    if (text.isEmpty) {
      return text;
    }
    final String normalized = text.trimLeft();
    if (RegExp(r'^[=+\-@\t\r\n]').hasMatch(text) ||
        RegExp(r'^[=+\-@]').hasMatch(normalized)) {
      return "'$text";
    }
    return text;
  }

  /// Membangun paket cadangan `.zip` berisi `backup.json` + seluruh foto struk tersimpan.
  Future<List<int>> buildZipBackupBytes() async {
    final String jsonBackup = await buildJsonBackupString();
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.rawQuery(
      "SELECT receipt_image_path FROM transactions WHERE receipt_image_path IS NOT NULL AND receipt_image_path != ''",
    );
    final Set<String> referenced = <String>{};
    for (final Map<String, Object?> row in rows) {
      final String? safeName = ReceiptStorageService.sanitizeFileName(
        row['receipt_image_path'] as String?,
      );
      if (safeName != null) {
        referenced.add(safeName);
      }
    }
    return BackupZipHelper.buildZipBytes(
      jsonBackup: jsonBackup,
      receiptStorage: receiptStorage,
      referencedReceiptFileNames: referenced,
    );
  }

  /// Memulihkan database dan foto struk dari byte arsip `.zip` secara aman.
  Future<void> restoreFromZipBytes(List<int> zipBytes) async {
    final ({
      String jsonBackup,
      Map<String, List<int>> receiptBytesByName,
    }) extracted = BackupZipHelper.extractZipBytes(zipBytes);

    // Pulihkan SQLite terlebih dahulu secara atomik sebelum menyentuh folder media.
    await restoreFromJsonString(extracted.jsonBackup);

    await receiptStorage.clearAllReceipts();
    for (final MapEntry<String, List<int>> entry
        in extracted.receiptBytesByName.entries) {
      await receiptStorage.writeRestoredReceiptBytes(entry.key, entry.value);
    }
  }

  Future<void> exportAndShareZipBackup() async {
    final List<int> zipBytes = await buildZipBackupBytes();
    final String dateTag = DateFormatter.toIsoDate(DateTime.now());
    await ExportFileHelper.shareBytes(
      fileName: 'kaskita_backup_$dateTag.zip',
      bytes: Uint8List.fromList(zipBytes),
      text: 'KasKita Full Backup + Receipts ($dateTag)',
    );
  }

  Future<bool> saveZipBackupToDevice() async {
    final List<int> zipBytes = await buildZipBackupBytes();
    final String dateTag = DateFormatter.toIsoDate(DateTime.now());
    return ExportFileHelper.saveBytesToDevice(
      fileName: 'kaskita_backup_$dateTag.zip',
      bytes: Uint8List.fromList(zipBytes),
      mimeType: 'application/zip',
      dialogTitle: 'KasKita Full Backup + Receipts ($dateTag)',
    );
  }

  Future<void> exportAndShareJsonBackup() async {
    final String content = await buildJsonBackupString();
    final String dateTag = DateFormatter.toIsoDate(DateTime.now());
    await ExportFileHelper.shareBytes(
      fileName: 'kaskita_backup_$dateTag.json',
      bytes: Uint8List.fromList(utf8.encode(content)),
      text: 'KasKita Local Backup ($dateTag)',
    );
  }

  Future<bool> saveJsonBackupToDevice() async {
    final String content = await buildJsonBackupString();
    final String dateTag = DateFormatter.toIsoDate(DateTime.now());
    return ExportFileHelper.saveBytesToDevice(
      fileName: 'kaskita_backup_$dateTag.json',
      bytes: Uint8List.fromList(utf8.encode(content)),
      mimeType: 'application/json',
      dialogTitle: 'KasKita Local Backup ($dateTag)',
    );
  }

  Future<Uint8List> _buildSanitizedDbBackupBytes(String dateTag) async {
    final Database db = await _dbHelper.database;
    // Flush seluruh WAL frame ke file .db utama sebelum disalin (aman jika mode DELETE).
    try {
      await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE);');
    } catch (_) {}

    final Directory tempDir = await getTemporaryDirectory();
    final File sourceDb = File(db.path);
    if (!await sourceDb.exists()) {
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }
    final File copyFile = File(
      p.join(
        tempDir.path,
        'kaskita_backup_${dateTag}_${DateTime.now().microsecondsSinceEpoch}.db',
      ),
    );
    try {
      await sourceDb.copy(copyFile.path);
      await _stripSecurityKeysFromDbFile(copyFile.path);
      return await copyFile.readAsBytes();
    } finally {
      try {
        if (await copyFile.exists()) {
          await copyFile.delete();
        }
      } catch (_) {}
    }
  }

  Future<void> exportAndShareDbBackup() async {
    final String dateTag = DateFormatter.toIsoDate(DateTime.now());
    final Uint8List bytes = await _buildSanitizedDbBackupBytes(dateTag);
    await ExportFileHelper.shareBytes(
      fileName: 'kaskita_backup_$dateTag.db',
      bytes: bytes,
      text: 'KasKita SQLite Database Backup ($dateTag)',
    );
  }

  Future<bool> saveDbBackupToDevice() async {
    final String dateTag = DateFormatter.toIsoDate(DateTime.now());
    final Uint8List bytes = await _buildSanitizedDbBackupBytes(dateTag);
    return ExportFileHelper.saveBytesToDevice(
      fileName: 'kaskita_backup_$dateTag.db',
      bytes: bytes,
      mimeType: 'application/octet-stream',
      dialogTitle: 'KasKita SQLite Database Backup ($dateTag)',
    );
  }

  /// Menghapus seluruh kunci keamanan lokal dari salinan file `.db` sebelum dibagikan.
  Future<void> _stripSecurityKeysFromDbFile(String dbFilePath) async {
    final Database exportDb = await databaseFactory.openDatabase(
      dbFilePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    try {
      final List<String> keys = _excludedSecuritySettingKeys.toList();
      final String placeholders = List<String>.filled(keys.length, '?').join(',');
      await exportDb.delete(
        'app_settings',
        where: 'setting_key IN ($placeholders)',
        whereArgs: keys,
      );
      await exportDb.execute('VACUUM;');
    } finally {
      await exportDb.close();
    }
  }

  Future<void> exportAndShareCsvReport({String languageCode = 'id'}) async {
    final String csvContent =
        await buildTransactionsCsv(languageCode: languageCode);
    final String dateTag = DateFormatter.toIsoDate(DateTime.now());
    final String shareText = languageCode.toLowerCase().startsWith('en')
        ? 'KasKita Transactions CSV Report ($dateTag)'
        : 'KasKita Laporan Transaksi CSV ($dateTag)';
    await ExportFileHelper.shareBytes(
      fileName: 'kaskita_transaksi_$dateTag.csv',
      bytes: Uint8List.fromList(utf8.encode(csvContent)),
      text: shareText,
    );
  }

  Future<bool> saveCsvReportToDevice({String languageCode = 'id'}) async {
    final String csvContent =
        await buildTransactionsCsv(languageCode: languageCode);
    final String dateTag = DateFormatter.toIsoDate(DateTime.now());
    final String title = languageCode.toLowerCase().startsWith('en')
        ? 'KasKita Transactions CSV Report ($dateTag)'
        : 'KasKita Laporan Transaksi CSV ($dateTag)';
    return ExportFileHelper.saveBytesToDevice(
      fileName: 'kaskita_transaksi_$dateTag.csv',
      bytes: Uint8List.fromList(utf8.encode(csvContent)),
      mimeType: 'text/csv',
      dialogTitle: title,
    );
  }

  /// Membersihkan file sementara backup/ekspor/struk yang sudah melewati [maxAge].
  static Future<int> cleanupStaleTempFiles({
    Duration maxAge = const Duration(minutes: 5),
    Directory? directoryOverride,
  }) =>
      BackupDbValidator.cleanupStaleTempFiles(
        maxAge: maxAge,
        directoryOverride: directoryOverride,
      );

  /// Memilih file cadangan `.zip`, `.json`, atau `.db` lalu memulihkannya.
  /// Mengembalikan `false` jika pengguna membatalkan file picker.
  Future<bool> pickAndRestoreBackupFile() async {
    final PlatformFile? pickedFile = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: <String>['zip', 'json', 'db'],
    );
    if (pickedFile == null) {
      return false;
    }
    try {
      final String? filePath = pickedFile.path;
      if (filePath == null) {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }
      final File file = File(filePath);
      if (!await file.exists()) {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }

      if (filePath.toLowerCase().endsWith('.zip')) {
        final List<int> bytes = await file.readAsBytes();
        await restoreFromZipBytes(bytes);
        return true;
      }

      if (filePath.toLowerCase().endsWith('.json')) {
        final String raw = await file.readAsString();
        await restoreFromJsonString(raw);
        return true;
      }

      if (filePath.toLowerCase().endsWith('.db')) {
        await restoreFromDbFile(file);
        return true;
      }

      throw const AppException(AppErrorCode.backupRestoreFailed);
    } finally {
      try {
        await FilePicker.clearTemporaryFiles();
      } catch (_) {
        // Aman diabaikan pada platform yang tidak mendukung clearTemporaryFiles
      }
    }
  }

  /// Memulihkan database SQLite dari file `.db` secara aman & atomik:
  /// validasi integritas + versi skema + struktur kolom + foreign key + bebas trigger/view,
  /// lalu tukar file memakai `rename()` atomik dengan rollback `.bak`.
  Future<void> restoreFromDbFile(File sourceFile) async {
    if (!await sourceFile.exists()) {
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }
    final Database currentDb = await _dbHelper.database;
    final String targetPath = currentDb.path;

    await BackupDbValidator.validateDbFile(sourceFile);

    // Simpan kunci keamanan perangkat lokal sebelum DB ditutup agar tidak hilang/tertimpa
    final List<Map<String, Object?>> existingSettings =
        await currentDb.query('app_settings');
    final List<Map<String, Object?>> preservedSecurityRows = existingSettings
        .where(
          (Map<String, Object?> r) => _excludedSecuritySettingKeys
              .contains(r['setting_key'] as String?),
        )
        .toList();

    final File targetFile = File(targetPath);
    final File stagedFile = File('$targetPath.new');
    final File backupOld = File('$targetPath.bak');

    await currentDb.close();
    bool movedOldToBackup = false;
    try {
      if (await stagedFile.exists()) {
        await stagedFile.delete();
      }
      if (await backupOld.exists()) {
        await backupOld.delete();
      }
      await sourceFile.copy(stagedFile.path);

      if (await targetFile.exists()) {
        await targetFile.rename(backupOld.path);
        movedOldToBackup = true;
      }
      for (final String suffix in <String>['-wal', '-shm', '-journal']) {
        final File sidecar = File('$targetPath$suffix');
        if (await sidecar.exists()) {
          await sidecar.delete();
        }
      }
      await stagedFile.rename(targetPath);

      // Buka ulang DB hasil restore, bersihkan kunci keamanan bawaan backup,
      // dan kembalikan konfigurasi keamanan perangkat lokal.
      final Database restoredDb = await databaseFactory.openDatabase(
        targetPath,
        options: OpenDatabaseOptions(
          version: AppConstants.dbVersion,
          onConfigure: (Database d) async {
            await d.execute('PRAGMA foreign_keys = ON;');
          },
          onUpgrade: DatabaseHelper.onUpgradeDatabase,
        ),
      );
      try {
        await restoredDb.transaction((Transaction txn) async {
          final List<String> keys = _excludedSecuritySettingKeys.toList();
          final String placeholders =
              List<String>.filled(keys.length, '?').join(',');
          await txn.delete(
            'app_settings',
            where: 'setting_key IN ($placeholders)',
            whereArgs: keys,
          );
          for (final Map<String, Object?> secRow in preservedSecurityRows) {
            await txn.insert(
              'app_settings',
              secRow,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        });
      } finally {
        await restoredDb.close();
      }

      // Verifikasi pembukaan ulang melalui DatabaseHelper sebelum menghapus .bak
      await _dbHelper.database;

      if (await backupOld.exists()) {
        await backupOld.delete();
      }
    } catch (_) {
      if (await stagedFile.exists()) {
        try {
          await stagedFile.delete();
        } catch (_) {}
      }
      if (movedOldToBackup && await backupOld.exists()) {
        if (await targetFile.exists()) {
          try {
            await targetFile.delete();
          } catch (_) {}
        }
        await backupOld.rename(targetPath);
      }
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }
  }
}
