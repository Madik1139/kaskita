import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/features/settings/data/backup_restore_service.dart';
import 'package:kaskita/features/transactions/data/receipt_storage_service.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory tempRoot;
  late ReceiptStorageService storage;
  late Database db;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('kaskita_receipt_test_');
    storage = ReceiptStorageService(rootDirOverride: tempRoot);
    db = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: AppConstants.dbVersion,
        onConfigure: (Database d) async {
          await d.execute('PRAGMA foreign_keys = ON;');
        },
        onCreate: DatabaseHelper.createSchemaAndSeed,
        onUpgrade: DatabaseHelper.onUpgradeDatabase,
      ),
    );
    DatabaseHelper.overrideForTest(db);
  });

  tearDown(() async {
    await db.close();
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  group('ReceiptStorageService & SQLite v4 migration', () {
    test('sanitizes filenames and blocks path traversal or non-image files', () {
      expect(ReceiptStorageService.sanitizeFileName('receipt_123.jpg'), 'receipt_123.jpg');
      expect(ReceiptStorageService.sanitizeFileName('photo.PNG'), 'photo.PNG');
      expect(ReceiptStorageService.sanitizeFileName('../secret.jpg'), isNull);
      expect(ReceiptStorageService.sanitizeFileName('sub/receipt.jpg'), isNull);
      expect(ReceiptStorageService.sanitizeFileName(r'sub\receipt.jpg'), isNull);
      expect(ReceiptStorageService.sanitizeFileName('malware.exe'), isNull);
      expect(ReceiptStorageService.sanitizeFileName(''), isNull);
    });

    test('migrates SQLite v3 database to v4 without losing existing rows', () async {
      final Database v3Db = await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 3,
          singleInstance: false,
          onCreate: (Database d, int version) async {
            await d.execute('''
              CREATE TABLE transactions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                wallet_id INTEGER,
                target_wallet_id INTEGER,
                category_id INTEGER,
                trx_type TEXT NOT NULL,
                total_wallet_amount INTEGER NOT NULL DEFAULT 0,
                pure_consumption_amount INTEGER NOT NULL DEFAULT 0,
                note TEXT,
                trx_date TEXT NOT NULL,
                created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
              );
            ''');
            await d.insert('transactions', <String, Object?>{
              'trx_type': 'EXPENSE',
              'total_wallet_amount': 20000,
              'pure_consumption_amount': 20000,
              'note': 'Legacy v3 trx',
              'trx_date': '2026-12-01',
            });
          },
        ),
      );
      try {
        await DatabaseHelper.onUpgradeDatabase(v3Db, 3, 4);
        final List<Map<String, Object?>> cols =
            await v3Db.rawQuery('PRAGMA table_info(transactions);');
        final Set<String> colNames =
            cols.map((Map<String, Object?> c) => c['name'] as String).toSet();
        expect(colNames.contains('receipt_image_path'), isTrue);

        final List<Map<String, Object?>> rows = await v3Db.query('transactions');
        expect(rows.length, 1);
        expect(rows.first['note'], 'Legacy v3 trx');
        expect(rows.first['receipt_image_path'], isNull);
      } finally {
        await v3Db.close();
      }
    });

    test('persists, reads, replaces, and cleans up receipt files with transactions', () async {
      final File fakePhoto1 = File(p.join(tempRoot.path, 'cam_1.jpg'));
      await fakePhoto1.writeAsBytes(<int>[1, 2, 3, 4, 5]);
      final String savedName1 = await storage.persistReceiptImage(fakePhoto1.path);

      final TransactionRepository repo = TransactionRepository(
        DatabaseHelper.instance,
        receiptStorage: storage,
      );
      final TransactionQueryRepository queryRepo = TransactionQueryRepository(
        DatabaseHelper.instance,
      );

      final int trxId = await repo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 30000,
        trxDate: DateTime(2026, 12, 8),
        note: 'Makan dengan struk',
        receiptImagePath: savedName1,
      );

      final List<TransactionItemModel> loaded =
          await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
      expect(loaded.length, 1);
      expect(loaded.first.receiptImagePath, savedName1);
      expect(loaded.first.hasReceiptImage, isTrue);
      expect(await storage.resolveReceiptFile(savedName1), isNotNull);

      // Update transaction removing the receipt should delete file on disk
      await repo.updateTransaction(
        transactionId: trxId,
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 30000,
        trxDate: DateTime(2026, 12, 8),
        note: 'Makan tanpa struk',
        receiptImagePath: null,
        keepExistingReceipt: false,
      );
      expect(await storage.resolveReceiptFile(savedName1), isNull);

      // Attach a new photo and then delete the transaction -> deletes photo
      final String savedName2 = await storage.persistReceiptImage(fakePhoto1.path);
      await repo.updateTransaction(
        transactionId: trxId,
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 30000,
        trxDate: DateTime(2026, 12, 8),
        note: 'Makan struk baru',
        receiptImagePath: savedName2,
        keepExistingReceipt: false,
      );
      expect(await storage.resolveReceiptFile(savedName2), isNotNull);

      await repo.deleteTransaction(trxId);
      expect(await storage.resolveReceiptFile(savedName2), isNull);
    });
  });

  group('BackupRestoreService ZIP + Receipts round-trip', () {
    test('backs up and restores SQLite rows together with receipt photos in ZIP', () async {
      final File srcImg = File(p.join(tempRoot.path, 'struk_indomaret.jpg'));
      final List<int> expectedBytes = <int>[0xFF, 0xD8, 0xFF, 0xE0, 10, 20, 30, 40];
      await srcImg.writeAsBytes(expectedBytes);
      final String savedName = await storage.persistReceiptImage(srcImg.path);

      final TransactionRepository trxRepo = TransactionRepository(
        DatabaseHelper.instance,
        receiptStorage: storage,
      );
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 3,
        totalWalletAmount: 43000,
        trxDate: DateTime(2026, 12, 8),
        note: 'Indomaret Sudirman',
        receiptImagePath: savedName,
      );

      final BackupRestoreService backupService = BackupRestoreService(
        DatabaseHelper.instance,
        receiptStorage: storage,
      );

      final List<int> zipBytes = await backupService.buildZipBackupBytes();
      expect(zipBytes, isNotEmpty);

      // Reset everything (database + receipt files)
      await DatabaseHelper.instance.resetAllData();
      await storage.clearAllReceipts();
      expect(await storage.resolveReceiptFile(savedName), isNull);

      // Restore from ZIP
      await backupService.restoreFromZipBytes(zipBytes);

      final TransactionQueryRepository queryRepo = TransactionQueryRepository(
        DatabaseHelper.instance,
      );
      final List<TransactionItemModel> restored =
          await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
      expect(restored.length, 1);
      expect(restored.first.note, 'Indomaret Sudirman');
      expect(restored.first.receiptImagePath, savedName);

      final File? restoredFile = await storage.resolveReceiptFile(savedName);
      expect(restoredFile, isNotNull);
      expect(await restoredFile!.readAsBytes(), expectedBytes);
    });

    test('rejects malicious ZIP archive with path traversal entry', () async {
      final BackupRestoreService backupService = BackupRestoreService(
        DatabaseHelper.instance,
        receiptStorage: storage,
      );
      final String validJson = await backupService.buildJsonBackupString();
      final Archive malicious = Archive()
        ..addFile(
          ArchiveFile(
            'backup.json',
            utf8.encode(validJson).length,
            utf8.encode(validJson),
          ),
        )
        ..addFile(ArchiveFile('receipts/../escape.jpg', 3, <int>[1, 2, 3]));
      final List<int> badZip = ZipEncoder().encode(malicious);

      await expectLater(
        () => backupService.restoreFromZipBytes(badZip),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.backupRestoreFailed,
          ),
        ),
      );
    });

    test('remains backward-compatible with legacy v3 JSON backups without receipt_image_path', () async {
      final BackupRestoreService backupService = BackupRestoreService(
        DatabaseHelper.instance,
        receiptStorage: storage,
      );
      final Map<String, dynamic> decoded = jsonDecode(
        await backupService.buildJsonBackupString(),
      ) as Map<String, dynamic>;
      decoded['schema_version'] = 3;
      final List<dynamic> txList = <dynamic>[
        <String, dynamic>{
          'id': 1,
          'wallet_id': 1,
          'target_wallet_id': null,
          'category_id': 1,
          'trx_type': 'EXPENSE',
          'total_wallet_amount': 15000,
          'pure_consumption_amount': 15000,
          'note': 'Legacy JSON trx',
          'trx_date': '2026-12-02',
          'created_at': '2026-12-02 10:00:00',
        },
      ];
      (decoded['tables'] as Map<String, dynamic>)['transactions'] = txList;

      await backupService.restoreFromJsonString(jsonEncode(decoded));

      final TransactionQueryRepository queryRepo = TransactionQueryRepository(
        DatabaseHelper.instance,
      );
      final List<TransactionItemModel> rows =
          await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
      expect(rows.length, 1);
      expect(rows.first.note, 'Legacy JSON trx');
      expect(rows.first.receiptImagePath, isNull);
    });
  });
}
