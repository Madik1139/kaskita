import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';

/// Validator integritas skema `.db` dan utilitas pembersihan file sementara
/// untuk layanan Backup/Restore & Ekspor KasKita.
class BackupDbValidator {
  BackupDbValidator._();

  static const Map<String, Set<String>> requiredColumnsByTable =
      <String, Set<String>>{
    'wallets': <String>{
      'id',
      'name',
      'type',
      'initial_balance',
      'current_balance',
      'is_archived',
    },
    'categories': <String>{
      'id',
      'name',
      'type',
      'icon_name',
      'color_hex',
      'is_default',
    },
    'contacts': <String>{
      'id',
      'name',
      'net_balance',
      'trust_badge',
      'late_count',
    },
    'transactions': <String>{
      'id',
      'wallet_id',
      'target_wallet_id',
      'category_id',
      'trx_type',
      'total_wallet_amount',
      'pure_consumption_amount',
      'trx_date',
    },
    'debts': <String>{
      'id',
      'contact_id',
      'source_transaction_id',
      'debt_type',
      'principal_amount',
      'remaining_amount',
      'status',
    },
    'debt_payments': <String>{
      'id',
      'debt_id',
      'payment_transaction_id',
      'settlement_method',
      'amount_paid',
      'payment_date',
    },
    'app_settings': <String>{
      'setting_key',
      'setting_value',
    },
  };

  /// Allowlist seluruh kolom sah (wajib + opsional) per tabel untuk validasi
  /// restore `.json` agar kolom asing atau injeksi tidak pernah diteruskan ke SQLite.
  static const Map<String, Set<String>> allowedColumnsByTable =
      <String, Set<String>>{
    'wallets': <String>{
      'id',
      'name',
      'type',
      'initial_balance',
      'current_balance',
      'is_archived',
      'exclude_from_total',
      'created_at',
    },
    'categories': <String>{
      'id',
      'name',
      'type',
      'icon_name',
      'color_hex',
      'is_default',
      'sort_order',
    },
    'contacts': <String>{
      'id',
      'name',
      'phone_note',
      'net_balance',
      'trust_badge',
      'late_count',
      'updated_at',
    },
    'transactions': <String>{
      'id',
      'wallet_id',
      'target_wallet_id',
      'category_id',
      'trx_type',
      'total_wallet_amount',
      'pure_consumption_amount',
      'note',
      'description',
      'receipt_image_path',
      'trx_date',
      'created_at',
    },
    'debts': <String>{
      'id',
      'contact_id',
      'source_transaction_id',
      'debt_type',
      'principal_amount',
      'remaining_amount',
      'status',
      'due_date',
      'note',
      'created_at',
    },
    'debt_payments': <String>{
      'id',
      'debt_id',
      'payment_transaction_id',
      'settlement_method',
      'amount_paid',
      'payment_date',
      'note',
    },
    'app_settings': <String>{
      'setting_key',
      'setting_value',
    },
    'category_budgets': <String>{
      'category_id',
      'monthly_limit',
      'updated_at',
    },
    'recurring_transactions': <String>{
      'id',
      'title',
      'trx_type',
      'wallet_id',
      'category_id',
      'amount',
      'day_of_month',
      'is_active',
      'last_recorded_ym',
      'created_at',
    },
    'transaction_templates': <String>{
      'id',
      'title',
      'trx_type',
      'wallet_id',
      'category_id',
      'contact_id',
      'amount',
      'note',
      'description',
      'sort_order',
      'created_at',
    },
    'tags': <String>{
      'id',
      'name',
      'color_hex',
      'created_at',
    },
    'transaction_tags': <String>{
      'transaction_id',
      'tag_id',
    },
  };

  static const List<String> _tempFilePrefixes = <String>[
    'kaskita_backup_',
    'kaskita_transaksi_',
    'kaskita_estatement_',
    'struk_kaskita_',
  ];

  /// Memvalidasi file `.db` secara ketat (read-only):
  /// 1. `PRAGMA integrity_check` == `ok`
  /// 2. `PRAGMA user_version` berada dalam rentang `1..dbVersion`
  /// 3. Tidak mengandung `TRIGGER` atau `VIEW` berbahaya di `sqlite_master`
  /// 4. Seluruh 7 tabel & kolom wajib tersedia
  /// 5. `PRAGMA foreign_key_check` bersih tanpa pelanggaran relasi
  static Future<void> validateDbFile(File sourceFile) async {
    final Database testOpen = await databaseFactory.openDatabase(
      sourceFile.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    try {
      final List<Map<String, Object?>> check =
          await testOpen.rawQuery('PRAGMA integrity_check;');
      final String integrity = check.isNotEmpty
          ? ((check.first.values.first as String?)?.toLowerCase() ?? '')
          : '';
      if (integrity != 'ok') {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }

      final List<Map<String, Object?>> verRows =
          await testOpen.rawQuery('PRAGMA user_version;');
      final int sourceVersion =
          verRows.isNotEmpty ? ((verRows.first.values.first as int?) ?? 0) : 0;
      if (sourceVersion < 1 || sourceVersion > AppConstants.dbVersion) {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }

      final List<Map<String, Object?>> unsafeObjects = await testOpen.rawQuery(
        "SELECT name FROM sqlite_master WHERE type IN ('trigger', 'view')",
      );
      if (unsafeObjects.isNotEmpty) {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }

      final List<Map<String, Object?>> tables = await testOpen.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table'",
      );
      final Set<String> names = tables
          .map((Map<String, Object?> r) => (r['name'] as String?) ?? '')
          .toSet();
      if (!requiredColumnsByTable.keys.every(names.contains)) {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }

      for (final MapEntry<String, Set<String>> entry
          in requiredColumnsByTable.entries) {
        final List<Map<String, Object?>> cols =
            await testOpen.rawQuery('PRAGMA table_info(${entry.key});');
        final Set<String> colNames = cols
            .map((Map<String, Object?> r) => (r['name'] as String?) ?? '')
            .toSet();
        if (!entry.value.every(colNames.contains)) {
          throw const AppException(AppErrorCode.backupRestoreFailed);
        }
      }

      final List<Map<String, Object?>> fkErrors =
          await testOpen.rawQuery('PRAGMA foreign_key_check;');
      if (fkErrors.isNotEmpty) {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw const AppException(AppErrorCode.backupRestoreFailed);
    } finally {
      await testOpen.close();
    }
  }

  /// Membersihkan file backup/ekspor/struk lama di direktori sementara agar
  /// data keuangan tak terenkripsi tidak tertinggal permanen di penyimpanan temp.
  static Future<int> cleanupStaleTempFiles({
    Duration maxAge = const Duration(minutes: 5),
    Directory? directoryOverride,
  }) async {
    int deletedCount = 0;
    try {
      final Directory tempDir =
          directoryOverride ?? await getTemporaryDirectory();
      if (!await tempDir.exists()) {
        return 0;
      }
      final DateTime cutoff = DateTime.now().subtract(maxAge);
      await for (final FileSystemEntity entity in tempDir.list()) {
        if (entity is! File) {
          continue;
        }
        final String name = p.basename(entity.path);
        final bool matches = _tempFilePrefixes.any(name.startsWith);
        if (!matches) {
          continue;
        }
        try {
          final FileStat stat = await entity.stat();
          if (stat.modified.isBefore(cutoff)) {
            await entity.delete();
            deletedCount++;
          }
        } catch (_) {
          // Abaikan file yang masih dipakai intent share sistem
        }
      }
    } catch (_) {
      // Aman diabaikan di lingkungan test tanpa plugin path_provider
    }
    return deletedCount;
  }
}
