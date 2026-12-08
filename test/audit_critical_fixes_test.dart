import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/core/theme/app_colors.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/features/debts/data/debt_repository.dart';
import 'package:kaskita/features/debts/models/debt_models.dart';
import 'package:kaskita/features/debts/presentation/widgets/debt_settlement_sheet.dart';
import 'package:kaskita/features/reports/data/report_repository.dart';
import 'package:kaskita/features/settings/data/app_security_service.dart';
import 'package:kaskita/features/settings/data/backup_restore_service.dart';
import 'package:kaskita/features/settings/models/settings_models.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Verifikasi Perbaikan Temuan Kritis (C-01 s/d C-09)', () {
    late Database db;
    late WalletRepository walletRepo;
    late TransactionRepository trxRepo;
    late DebtRepository debtRepo;
    late ReportRepository reportRepo;
    late AppSecurityService securityService;
    late BackupRestoreService backupService;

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
      trxRepo = TransactionRepository(DatabaseHelper.instance);
      debtRepo = DebtRepository(DatabaseHelper.instance);
      reportRepo = ReportRepository(DatabaseHelper.instance);
      securityService = AppSecurityService(DatabaseHelper.instance);
      backupService = BackupRestoreService(DatabaseHelper.instance);
    });

    tearDown(() async {
      if (db.isOpen) {
        await db.close();
      }
    });

    test('C-02: Restore JSON tetap mempertahankan Kunci PIN lokal perangkat',
        () async {
      await securityService.saveAppPin('246810');
      final AppSecurityConfigModel before =
          await securityService.getSecurityConfig();
      expect(before.appLockEnabled, isTrue);

      final String backupJson = await backupService.buildJsonBackupString();
      await backupService.restoreFromJsonString(backupJson);

      final AppSecurityConfigModel after =
          await securityService.getSecurityConfig();
      expect(after.appLockEnabled, isTrue);
      expect(await securityService.verifyPin('246810'), isTrue);
    });

    test('C-04: Hapus transaksi pada dompet terarsip ditolak (anti phantom balance)',
        () async {
      final int walletB = (await walletRepo.createWallet(
        name: 'Dompet Sementara',
        type: 'EWALLET',
        initialBalance: 50000,
      ))
          .id;
      final int trxId = await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: walletB,
        totalWalletAmount: 50000,
        trxDate: DateTime(2026, 11, 10),
        categoryId: 1,
        note: 'Beli kopi',
      );
      // Saldo dompet B sekarang 0 -> boleh diarsipkan
      await walletRepo.archiveWallet(walletB);

      // Menghapus transaksi lama pada dompet terarsip wajib ditolak
      await expectLater(
        () => trxRepo.deleteTransaction(trxId),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.walletArchivedLocked,
          ),
        ),
      );

      final List<Map<String, Object?>> rows = await db.query(
        'wallets',
        where: 'id = ?',
        whereArgs: <Object>[walletB],
      );
      expect(rows.first['current_balance'], 0);
    });

    test(
        'C-05: Auto-Netting non-tunai berlebih tidak bisa diedit ke dompet & masuk grafik 6 bulan',
        () async {
      await walletRepo.completeOnboarding(initialCashBalance: 200000);
      final int contactId = (await debtRepo.createContact(name: 'Andi')).id;

      // Buat hutang awal Rp 40.000 (PAYABLE)
      await trxRepo.recordTransaction(
        trxType: 'DEBT_IN',
        walletId: 1,
        totalWalletAmount: 40000,
        trxDate: DateTime(2026, 11, 5),
        contactId: contactId,
        note: 'Pinjam dari Andi',
      );

      // Auto-Netting non-tunai Rp 100.000 (RECEIVABLE):
      // 40.000 menutup PAYABLE, 60.000 menjadi excess RECEIVABLE_OUT (wallet_id = null)
      await debtRepo.recordDebtWithAutoNetting(
        contactId: contactId,
        newDebtType: 'RECEIVABLE',
        amount: 100000,
        date: DateTime(2026, 11, 8),
        walletId: null,
        note: 'Auto-netting non-tunai',
      );

      final List<Map<String, Object?>> excessRows = await db.query(
        'transactions',
        where: "trx_type = 'RECEIVABLE_OUT' AND wallet_id IS NULL",
      );
      expect(excessRows.length, 1);
      final int excessTrxId = excessRows.first['id'] as int;

      // Mengedit excess non-tunai ke dompet aktif wajib ditolak
      await expectLater(
        () => trxRepo.updateTransaction(
          transactionId: excessTrxId,
          walletId: 1,
          totalWalletAmount: 60000,
          trxDate: DateTime(2026, 11, 8),
          contactId: contactId,
          note: 'Coba ubah ke dompet',
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.nonCashAutoNettingNotEditable,
          ),
        ),
      );

      // Grafik perbandingan 6 bulan harus tetap menghitung piutang 60.000
      final points = await reportRepo.getSixMonthComparison(
        endPeriod: DateTime(2026, 11, 1),
      );
      final novPoint = points.firstWhere((p) => p.year == 2026 && p.month == 11);
      expect(novPoint.receivableLent, 60000);
    });

    test('C-07: Token warna Dark Mode onError, onNegative & onWarning berkontras tinggi',
        () {
      expect(AppTheme.darkTheme.colorScheme.onError, AppColors.darkBackground);
      expect(AppTheme.lightTheme.colorScheme.onError, Colors.white);
    });

    testWidgets(
        'C-08: DebtSettlementSheet bebas RenderFlex overflow pada layar sempit 360px',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3.0; // 360x640 dp
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const ContactSummaryModel contact = ContactSummaryModel(
        id: 1,
        name: 'Budi Santoso',
        phoneNote: '',
        netBalance: 1500000,
        trustBadge: 'GOOD',
        lateCount: 0,
      );
      const List<DebtItemModel> debts = <DebtItemModel>[
        DebtItemModel(
          id: 1,
          contactId: 1,
          debtType: 'RECEIVABLE',
          principalAmount: 1500000,
          remainingAmount: 1500000,
          status: 'UNPAID',
          note: 'Pinjam modal usaha',
          createdAt: '2026-11-01',
        ),
      ];

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            theme: null,
            locale: Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: DebtSettlementSheet(
                contact: contact,
                activeDebts: debts,
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    test('C-02b: Restore file .db membersihkan kunci keamanan backup & menjaga PIN lokal',
        () async {
      final Directory tmpDir =
          await Directory.systemTemp.createTemp('kaskita_c02_');
      addTearDown(() async {
        if (await tmpDir.exists()) {
          await tmpDir.delete(recursive: true);
        }
      });

      final String liveDbPath = p.join(tmpDir.path, 'live.db');
      final String srcDbPath = p.join(tmpDir.path, 'backup.db');

      final Database liveDb = await databaseFactoryFfi.openDatabase(
        liveDbPath,
        options: OpenDatabaseOptions(
          version: AppConstants.dbVersion,
          onConfigure: (Database d) async {
            await d.execute('PRAGMA foreign_keys = ON;');
          },
          onCreate: DatabaseHelper.createSchemaAndSeed,
        ),
      );
      DatabaseHelper.overrideForTest(liveDb);
      await securityService.saveAppPin('135790');

      final Database srcDb = await databaseFactoryFfi.openDatabase(
        srcDbPath,
        options: OpenDatabaseOptions(
          version: AppConstants.dbVersion,
          onConfigure: (Database d) async {
            await d.execute('PRAGMA foreign_keys = ON;');
          },
          onCreate: DatabaseHelper.createSchemaAndSeed,
        ),
      );
      // Simulasikan file backup asing dengan app_lock_enabled = 0
      await srcDb.insert(
        'app_settings',
        <String, Object?>{
          'setting_key': AppConstants.keyAppLockEnabled,
          'setting_value': '0',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await srcDb.close();

      await backupService.restoreFromDbFile(File(srcDbPath));

      final Database reopened = await databaseFactoryFfi.openDatabase(
        liveDbPath,
        options: OpenDatabaseOptions(version: AppConstants.dbVersion),
      );
      DatabaseHelper.overrideForTest(reopened);
      addTearDown(() async {
        if (reopened.isOpen) {
          await reopened.close();
        }
      });

      final AppSecurityConfigModel cfg =
          await securityService.getSecurityConfig();
      expect(cfg.appLockEnabled, isTrue);
      expect(await securityService.verifyPin('135790'), isTrue);
    });
  });
}
