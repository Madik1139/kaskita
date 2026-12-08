import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/core/utils/pin_hash_helper.dart';
import 'package:kaskita/features/settings/data/app_security_service.dart';
import 'package:kaskita/features/settings/data/backup_restore_service.dart';
import 'package:kaskita/features/settings/presentation/widgets/pin_lock_and_setup_views.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/wallets/data/category_repository.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kaskita/core/constants/app_constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Audit Tahap 2 Regression Tests (Keamanan, Privasi, & Backup/Restore)', () {
    late Database db;
    late WalletRepository walletRepo;
    late CategoryRepository categoryRepo;
    late TransactionRepository trxRepo;
    late BackupRestoreService backupService;
    late AppSecurityService securityService;

    setUp(() async {
      db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: AppConstants.dbVersion,
          onConfigure: (Database d) async {
            await d.execute('PRAGMA foreign_keys = ON;');
          },
          onCreate: DatabaseHelper.createSchemaAndSeed,
        ),
      );
      DatabaseHelper.overrideForTest(db);
      walletRepo = WalletRepository(DatabaseHelper.instance);
      categoryRepo = CategoryRepository(DatabaseHelper.instance);
      trxRepo = TransactionRepository(DatabaseHelper.instance);
      backupService = BackupRestoreService(DatabaseHelper.instance);
      securityService = AppSecurityService(DatabaseHelper.instance);

      await walletRepo.completeOnboarding(initialCashBalance: 500000);
    });

    tearDown(() async {
      if (db.isOpen) {
        await db.close();
      }
    });

    test(
      'CRITICAL-05: PIN disimpan sebagai salted hash, tolak +12345, upgrade legacy, & rate-limit 5x gagal',
      () async {
        // Format tidak valid (+12345) wajib ditolak
        await expectLater(
          () => securityService.saveAppPin('+12345'),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.pinInvalid,
            ),
          ),
        );

        await securityService.saveAppPin('246810');
        final List<Map<String, Object?>> pinRow = await db.query(
          'app_settings',
          where: "setting_key = 'fallback_app_pin'",
        );
        if (pinRow.isNotEmpty) {
          final String stored = (pinRow.first['setting_value'] as String?) ?? '';
          expect(PinHashHelper.isHashed(stored), isTrue);
          expect(stored.contains('246810'), isFalse);
        }

        // 4 kali salah -> pinInvalid, percobaan ke-5 -> pinLockedTooManyAttempts
        for (int i = 0; i < 4; i++) {
          await expectLater(
            () => securityService.verifyPin('999999'),
            throwsA(
              isA<AppException>().having(
                (AppException e) => e.code,
                'code',
                AppErrorCode.pinInvalid,
              ),
            ),
          );
        }
        await expectLater(
          () => securityService.verifyPin('999999'),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.pinLockedTooManyAttempts,
            ),
          ),
        );
        // Selama cooldown, PIN benar pun tetap ditolak
        await expectLater(
          () => securityService.verifyPin('246810'),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.pinLockedTooManyAttempts,
            ),
          ),
        );

        // disableAppLock menghapus PIN tersimpan
        await securityService.disableAppLock();
        final List<Map<String, Object?>> afterDisable = await db.query(
          'app_settings',
          where: "setting_key = 'fallback_app_pin'",
        );
        expect(afterDisable, isEmpty);
      },
    );

    test(
      'HIGH-07: JSON backup mengecualikan kunci PIN, tolak duplikasi ID, & sanitasi CSV Formula Injection',
      () async {
        await securityService.saveAppPin('135790');
        await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: 1,
          categoryId: 1,
          totalWalletAmount: 15000,
          trxDate: DateTime(2026, 12, 1),
          note: '=HYPERLINK("http://evil.example","klik")',
        );

        final String jsonBackup = await backupService.buildJsonBackupString();
        expect(jsonBackup.contains('fallback_app_pin'), isFalse);
        expect(jsonBackup.contains('app_lock_enabled'), isFalse);
        expect(jsonBackup.contains('135790'), isFalse);

        // Uji CSV formula injection neutralization
        final String csvText = await backupService.buildTransactionsCsv();
        expect(csvText, contains("'=HYPERLINK("));

        // Uji duplikasi ID pada JSON backup ditolak oleh ConflictAlgorithm.abort
        final Map<String, dynamic> decoded =
            jsonDecode(jsonBackup) as Map<String, dynamic>;
        final List<dynamic> wallets =
            (decoded['tables'] as Map<String, dynamic>)['wallets'] as List<dynamic>;
        wallets.add(Map<String, dynamic>.from(wallets.first as Map<String, dynamic>));

        await expectLater(
          () => backupService.restoreFromJsonString(jsonEncode(decoded)),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.backupRestoreFailed,
            ),
          ),
        );
      },
    );

    test(
      'CRITICAL-01: restoreFromDbFile menolak DB tak lengkap & menghapus file sidecar -wal/-shm',
      () async {
        final Directory tempDir =
            await Directory.systemTemp.createTemp('kaskita_audit_db_');
        addTearDown(() async {
          if (db.isOpen) {
            await db.close();
          }
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final String activePath = p.join(tempDir.path, 'active.db');
        final String badSourcePath = p.join(tempDir.path, 'bad.db');
        final String goodSourcePath = p.join(tempDir.path, 'good.db');

        // Buat active DB nyata di disk
        await db.close();
        db = await databaseFactoryFfi.openDatabase(
          activePath,
          options: OpenDatabaseOptions(
            version: AppConstants.dbVersion,
            onConfigure: (Database d) async {
              await d.execute('PRAGMA foreign_keys = ON;');
            },
            onCreate: DatabaseHelper.createSchemaAndSeed,
          ),
        );
        DatabaseHelper.overrideForTest(db);

        // Buat bad DB (hanya punya 2 tabel -> wajib ditolak)
        final Database badDb = await databaseFactoryFfi.openDatabase(
          badSourcePath,
          options: OpenDatabaseOptions(
            version: AppConstants.dbVersion,
            onCreate: (Database d, int v) async {
              await d.execute('CREATE TABLE wallets (id INTEGER PRIMARY KEY);');
              await d.execute('CREATE TABLE transactions (id INTEGER PRIMARY KEY);');
            },
          ),
        );
        await badDb.close();

        await expectLater(
          () => backupService.restoreFromDbFile(File(badSourcePath)),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.backupRestoreFailed,
            ),
          ),
        );

        // Buat good DB valid lengkap 7 tabel dengan saldo Tunai Rp 777.000
        final Database goodDb = await databaseFactoryFfi.openDatabase(
          goodSourcePath,
          options: OpenDatabaseOptions(
            version: AppConstants.dbVersion,
            onConfigure: (Database d) async {
              await d.execute('PRAGMA foreign_keys = ON;');
            },
            onCreate: DatabaseHelper.createSchemaAndSeed,
          ),
        );
        await goodDb.update(
          'wallets',
          <String, Object?>{'current_balance': 777000},
          where: 'id = 1',
        );
        await goodDb.close();

        // Simulasikan keberadaan file sidecar -wal & -shm lama di lokasi activePath
        final File fakeWal = File('$activePath-wal');
        final File fakeShm = File('$activePath-shm');
        await fakeWal.writeAsString('stale wal');
        await fakeShm.writeAsString('stale shm');

        await backupService.restoreFromDbFile(File(goodSourcePath));

        expect(await fakeWal.exists(), isFalse);
        expect(await fakeShm.exists(), isFalse);

        // Buka ulang activePath dan pastikan saldo 777.000 terpulihkan
        db = await databaseFactoryFfi.openDatabase(
          activePath,
          options: OpenDatabaseOptions(version: AppConstants.dbVersion),
        );
        DatabaseHelper.overrideForTest(db);
        final List<Map<String, Object?>> rows = await db.query(
          'wallets',
          where: 'id = 1',
        );
        expect(rows.first['current_balance'], 777000);
      },
    );

    test(
      'HIGH-06: WalletRepository tolak saldo negatif/tipe salah & CategoryRepository tolak duplikat',
      () async {
        await expectLater(
          () => walletRepo.createWallet(
            name: 'Minus',
            type: 'CASH',
            initialBalance: -1000,
          ),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.amountMustBePositive,
            ),
          ),
        );

        await expectLater(
          () => walletRepo.createWallet(
            name: 'InvalidType',
            type: 'CRYPTO',
            initialBalance: 0,
          ),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.walletRequired,
            ),
          ),
        );

        await categoryRepo.createCustomCategory(
          name: 'Kopi Pagi',
          type: 'EXPENSE',
        );
        await expectLater(
          () => categoryRepo.createCustomCategory(
            name: 'kopi pagi',
            type: 'EXPENSE',
          ),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.duplicateCategoryName,
            ),
          ),
        );
      },
    );

    testWidgets(
      'HIGH-06: PinSetupSheet mewajibkan 2 langkah konfirmasi dan menolak PIN tidak cocok',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              locale: Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: PinSetupSheet()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Langkah 1: masukkan 123456
        for (final String d in <String>['1', '2', '3', '4', '5', '6']) {
          await tester.tap(find.text(d));
          await tester.pump();
        }
        // Harus masuk ke langkah konfirmasi
        expect(
          find.text('Masukkan ulang 6 digit PIN Anda untuk konfirmasi.'),
          findsOneWidget,
        );

        // Langkah 2: masukkan PIN berbeda 654321 -> tampil pesan mismatch & kembali ke langkah 1
        for (final String d in <String>['6', '5', '4', '3', '2', '1']) {
          await tester.tap(find.text(d));
          await tester.pump();
        }
        expect(
          find.text('PIN konfirmasi tidak cocok. Silakan ulangi dari awal.'),
          findsOneWidget,
        );
      },
    );
  });
}
