import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/features/debts/data/debt_repository.dart';
import 'package:kaskita/features/reports/data/report_repository.dart';
import 'package:kaskita/features/reports/models/report_models.dart';
import 'package:kaskita/features/settings/data/app_security_service.dart';
import 'package:kaskita/features/settings/data/notification_reminder_service.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Fase 3 Features (v1.7.0)', () {
    late Database db;
    late TransactionRepository trxRepo;
    late TransactionQueryRepository queryRepo;
    late ReportRepository reportRepo;
    late DebtRepository debtRepo;

    setUp(() async {
      db = await openDatabase(
        inMemoryDatabasePath,
        version: AppConstants.dbVersion,
        onCreate: DatabaseHelper.createSchemaAndSeed,
      );
      DatabaseHelper.overrideForTest(db);
      trxRepo = TransactionRepository(DatabaseHelper.instance);
      queryRepo = TransactionQueryRepository(DatabaseHelper.instance);
      reportRepo = ReportRepository(DatabaseHelper.instance);
      debtRepo = DebtRepository(DatabaseHelper.instance);
    });

    tearDown(() async {
      await db.close();
    });

    test('Paket 1: Global Search & Multi-Facet Filter finds by note, amount, contact & SPLIT type', () async {
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        totalWalletAmount: 100000,
        trxDate: DateTime(2026, 12, 10),
        categoryId: 1,
        note: 'Makan Siang Bareng',
        isSplitTalangan: true,
        friendShareAmount: 40000,
        newContactName: 'Riko',
      );
      await trxRepo.recordTransaction(
        trxType: 'INCOME',
        walletId: 1,
        totalWalletAmount: 5000000,
        trxDate: DateTime(2026, 12, 11),
        categoryId: 7,
        note: 'Gaji Desember',
      );

      final List<TransactionItemModel> byContact =
          await queryRepo.searchTransactions(query: 'riko');
      expect(byContact.length, 1);
      expect(byContact.first.note, 'Makan Siang Bareng');

      final List<TransactionItemModel> byAmount =
          await queryRepo.searchTransactions(query: '5000000');
      expect(byAmount.length, 1);
      expect(byAmount.first.trxType, 'INCOME');

      final List<TransactionItemModel> splitOnly =
          await queryRepo.searchTransactions(trxTypeFilter: 'SPLIT');
      expect(splitOnly.length, 1);
      expect(splitOnly.first.isSplitTalangan, isTrue);

      final List<TransactionItemModel> incomeOnly =
          await queryRepo.searchTransactions(trxTypeFilter: 'INCOME');
      expect(incomeOnly.length, 1);
    });

    test('Paket 2: Reports v2 Cashflow, Category trx_count & Category Drill-Down', () async {
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        totalWalletAmount: 35000,
        trxDate: DateTime(2026, 12, 5),
        categoryId: 1,
        note: 'Nasi Padang',
      );
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        totalWalletAmount: 25000,
        trxDate: DateTime(2026, 12, 6),
        categoryId: 1,
        note: 'Kopi Susu',
      );
      await trxRepo.recordTransaction(
        trxType: 'INCOME',
        walletId: 1,
        totalWalletAmount: 200000,
        trxDate: DateTime(2026, 12, 7),
        categoryId: 7,
        note: 'Bonus',
      );

      final ({int totalIncome, int totalPureExpense}) cashflow =
          await reportRepo.getRangeCashflow(
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
      );
      expect(cashflow.totalIncome, 200000);
      expect(cashflow.totalPureExpense, 60000);

      final List<CategoryBreakdownItem> breakdown =
          await reportRepo.getCategoryBreakdownByRange(
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        trxType: 'EXPENSE',
      );
      expect(breakdown.length, 1);
      expect(breakdown.first.transactionCount, 2);
      expect(breakdown.first.totalAmount, 60000);

      final List<TransactionItemModel> drilldown =
          await queryRepo.getTransactionsByCategoryRange(
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        trxType: 'EXPENSE',
        categoryName: breakdown.first.categoryName,
      );
      expect(drilldown.length, 2);
    });

    test('Paket 4: DebtRepository.updateDebtDueDate updates and clears due date', () async {
      await trxRepo.recordTransaction(
        trxType: 'RECEIVABLE_OUT',
        walletId: 1,
        totalWalletAmount: 150000,
        trxDate: DateTime(2026, 12, 1),
        note: 'Pinjam Tunai',
        newContactName: 'Budi',
        dueDate: DateTime(2026, 12, 10),
      );

      final contacts = await debtRepo.getContactsSummary();
      final detail = await debtRepo.getContactDetail(contacts.first.id);
      expect(detail.activeDebts.first.dueDate, '2026-12-10');

      await debtRepo.updateDebtDueDate(
        debtId: detail.activeDebts.first.id,
        dueDate: DateTime(2026, 12, 25),
      );
      final updated = await debtRepo.getContactDetail(contacts.first.id);
      expect(updated.activeDebts.first.dueDate, '2026-12-25');

      await debtRepo.updateDebtDueDate(
        debtId: detail.activeDebts.first.id,
        dueDate: null,
      );
      final cleared = await debtRepo.getContactDetail(contacts.first.id);
      expect(cleared.activeDebts.first.dueDate, isNull);
    });

    test('Daily Logging Reminder settings persist and sync cleanly alongside due reminders', () async {
      final AppSecurityService security = AppSecurityService(
        DatabaseHelper.instance,
        allowSqliteFallbackForTest: true,
      );
      final NotificationReminderService notif =
          NotificationReminderService(DatabaseHelper.instance);

      final initial = await security.getSecurityConfig();
      expect(initial.dailyReminderEnabled, isTrue);
      expect(initial.dailyReminderMiddayEnabled, isTrue);
      expect(initial.dailyReminderMiddayHour, AppConstants.defaultDailyReminderMiddayHour);
      expect(initial.dailyReminderMiddayMinute, AppConstants.defaultDailyReminderMiddayMinute);
      expect(initial.dailyReminderEveningEnabled, isTrue);
      expect(initial.dailyReminderHour, AppConstants.defaultDailyReminderHour);
      expect(initial.dailyReminderMinute, AppConstants.defaultDailyReminderMinute);

      await security.saveDailyReminderEnabled(false);
      expect((await security.getSecurityConfig()).dailyReminderEnabled, isFalse);

      await security.saveDailyReminderEnabled(true);
      await security.saveDailyReminderTime(21, 30);

      final updated = await security.getSecurityConfig();
      expect(updated.dailyReminderEnabled, isTrue);
      expect(updated.dailyReminderHour, 21);
      expect(updated.dailyReminderMinute, 30);

      final int count = await notif.syncIfEnabled(languageCode: 'id');
      expect(count, greaterThanOrEqualTo(0));
    });
  });
}
