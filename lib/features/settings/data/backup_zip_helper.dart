import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import '../../../core/errors/app_exception.dart';
import '../../transactions/data/receipt_storage_service.dart';

/// Helper pengemasan & ekstraksi cadangan penuh `.zip` (JSON SQLite + foto struk)
/// lengkap dengan proteksi zip-slip dan batas ukuran file.
class BackupZipHelper {
  const BackupZipHelper._();

  static const String backupJsonEntryName = 'backup.json';
  static const String receiptsEntryPrefix = 'receipts/';
  static const int maxZipEntries = 1000;
  static const int maxSingleEntryBytes = 25 * 1024 * 1024; // 25 MB

  /// Mengemas `backup.json` beserta seluruh foto struk yang direferensikan ke byte `.zip`.
  static Future<List<int>> buildZipBytes({
    required String jsonBackup,
    required ReceiptStorageService receiptStorage,
    required Set<String> referencedReceiptFileNames,
  }) async {
    final Archive archive = Archive();
    final List<int> jsonBytes = utf8.encode(jsonBackup);
    archive.addFile(
      ArchiveFile(backupJsonEntryName, jsonBytes.length, jsonBytes),
    );

    if (referencedReceiptFileNames.isNotEmpty) {
      final List<File> files = await receiptStorage.listReceiptFiles();
      for (final File file in files) {
        final String baseName = p.basename(file.path);
        if (!referencedReceiptFileNames.contains(baseName)) {
          continue;
        }
        final List<int> bytes = await file.readAsBytes();
        archive.addFile(
          ArchiveFile('$receiptsEntryPrefix$baseName', bytes.length, bytes),
        );
      }
    }

    final List<int> encoded = ZipEncoder().encode(archive);
    if (encoded.isEmpty) {
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }
    return encoded;
  }

  /// Mengekstrak dan memvalidasi byte `.zip` secara aman (anti zip-slip & zip-bomb).
  static ({String jsonBackup, Map<String, List<int>> receiptBytesByName})
      extractZipBytes(List<int> zipBytes) {
    late final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes, verify: true);
    } catch (_) {
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }

    if (archive.isEmpty || archive.length > maxZipEntries) {
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }

    String? jsonBackup;
    final Map<String, List<int>> receipts = <String, List<int>>{};

    for (final ArchiveFile entry in archive) {
      if (!entry.isFile) {
        continue;
      }
      final String normalizedName = entry.name.replaceAll(r'\', '/');
      if (normalizedName.startsWith('/') ||
          normalizedName.contains('..') ||
          normalizedName.contains(':')) {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }
      if (entry.size > maxSingleEntryBytes) {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }

      final List<int> content = entry.readBytes()?.toList() ?? <int>[];
      if (content.length > maxSingleEntryBytes) {
        throw const AppException(AppErrorCode.backupRestoreFailed);
      }

      if (normalizedName == backupJsonEntryName) {
        try {
          jsonBackup = utf8.decode(content);
        } catch (_) {
          throw const AppException(AppErrorCode.backupRestoreFailed);
        }
      } else if (normalizedName.startsWith(receiptsEntryPrefix)) {
        final String rawFileName =
            normalizedName.substring(receiptsEntryPrefix.length);
        final String? safeName =
            ReceiptStorageService.sanitizeFileName(rawFileName);
        if (safeName == null) {
          throw const AppException(AppErrorCode.backupRestoreFailed);
        }
        if (content.isNotEmpty) {
          receipts[safeName] = content;
        }
      }
    }

    if (jsonBackup == null || jsonBackup.trim().isEmpty) {
      throw const AppException(AppErrorCode.backupRestoreFailed);
    }

    return (jsonBackup: jsonBackup, receiptBytesByName: receipts);
  }
}
