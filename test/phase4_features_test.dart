import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/features/reports/data/report_repository.dart';
import 'package:kaskita/features/reports/models/report_models.dart';
import 'package:kaskita/features/settings/data/backup_restore_service.dart';
import 'package:kaskita/features/transactions/data/recurring_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/recurring_transaction_model.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Fase 4 Features (v1.8.0)', () {
    late Database db;
    late WalletRepository walletRepo;
    late TransactionRepository trxRepo;
    late ReportRepository reportRepo;
    late RecurringRepository recurringRepo;
    late BackupRestoreService backupService;

    setUp(() async {
      db = await openDatabase(
        inMemoryDatabasePath,
        version: AppConstants.dbVersion,
        onCreate: DatabaseHelper.createSchemaAndSeed,
      );
      DatabaseHelper.overrideForTest(db);
      walletRepo = WalletRepository(DatabaseHelper.instance);
      trxRepo = TransactionRepository(DatabaseHelper.instance);
      reportRepo = ReportRepository(DatabaseHelper.instance);
      recurringRepo = RecurringRepository(DatabaseHelper.instance);
      backupService = BackupRestoreService(DatabaseHelper.instance);
    });

    tearDown(() async {
      await db.close();
    });

    test('Transfer with adminFee deducts amount+fee from source and logs EXPENSE fee', () async {
      await walletRepo.updateWallet(
        id: 1,
        name: 'Dompet Tunai',
        type: 'CASH',
        currentBalance: 500000,
      );
      final int bcaId = (await walletRepo.createWallet(
        name: 'BCA',
        type: 'BANK',
        initialBalance: 100000,
      )).id;

      await walletRepo.transferBetweenWallets(
        sourceWalletId: 1,
        targetWalletId: bcaId,
        amount: 200000,
        adminFee: 2500,
        date: DateTime(2026, 12, 15),
      );

      final wallets = await walletRepo.getActiveWallets();
      final cash = wallets.firstWhere((w) => w.id == 1);
      final bca = wallets.firstWhere((w) => w.id == bcaId);
      expect(cash.currentBalance, 297500);
      expect(bca.currentBalance, 300000);

      final List<Map<String, Object?>> feeRows = await db.query(
        'transactions',
        where: "trx_type = 'EXPENSE' AND pure_consumption_amount = 2500",
      );
      expect(feeRows.length, 1);
    });

    test('Wallet balance reconciliation updates balance and records honest adjustment trx', () async {
      await walletRepo.reconcileWalletBalance(
        id: 1,
        name: 'Dompet Tunai',
        type: 'CASH',
        targetBalance: 75000,
        date: DateTime(2026, 12, 15),
        note: 'Penyesuaian Saldo',
      );
      final wallets = await walletRepo.getActiveWallets();
      expect(wallets.first.currentBalance, 75000);

      final List<Map<String, Object?>> adjRows = await db.query(
        'transactions',
        where: "trx_type = 'INCOME' AND total_wallet_amount = 75000",
      );
      expect(adjRows.length, 1);
    });

    test('Monthly Category Budgets track pure consumption only (excluding split talangan)', () async {
      await reportRepo.upsertCategoryBudget(
        categoryId: 1,
        monthlyLimit: 100000,
      );
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        totalWalletAmount: 120000,
        trxDate: DateTime(2026, 12, 10),
        categoryId: 1,
        note: 'Makan Bareng',
        isSplitTalangan: true,
        friendShareAmount: 35000,
        newContactName: 'Andi',
      );

      final List<BudgetStatusItem> statuses =
          await reportRepo.getMonthlyBudgetStatuses(year: 2026, month: 12);
      expect(statuses.length, 1);
      expect(statuses.first.spentAmount, 85000);
      expect(statuses.first.isWarning, isTrue);
      expect(statuses.first.isExceeded, isFalse);
    });

    test('Recurring transaction records atomically and marks current month recorded + backup roundtrip', () async {
      await walletRepo.updateWallet(
        id: 1,
        name: 'Dompet Tunai',
        type: 'CASH',
        currentBalance: 1000000,
      );
      await recurringRepo.create(
        title: 'Wi-Fi Rumah',
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 4,
        amount: 350000,
        dayOfMonth: 10,
      );

      final DateTime now = DateTime(2026, 12, 15);
      final List<RecurringTransactionModel> list = await recurringRepo.getAll();
      expect(list.length, 1);
      expect(list.first.isDueThisMonth(now), isTrue);

      await recurringRepo.recordDueNow(list.first, now: now);

      final wallets = await walletRepo.getActiveWallets();
      expect(wallets.first.currentBalance, 650000);

      final List<RecurringTransactionModel> after = await recurringRepo.getAll();
      expect(after.first.isDueThisMonth(now), isFalse);
      expect(after.first.isRecordedInMonth(now), isTrue);

      // JSON backup & restore roundtrip preserves v6 tables
      final String jsonBackup = await backupService.buildJsonBackupString();
      await DatabaseHelper.instance.resetAllData();
      expect((await recurringRepo.getAll()).isEmpty, isTrue);
      await backupService.restoreFromJsonString(jsonBackup);
      expect((await recurringRepo.getAll()).length, 1);
    });
  });
}
