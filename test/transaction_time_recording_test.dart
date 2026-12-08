import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/utils/date_formatter.dart';
import 'package:kaskita/features/debts/data/debt_repository.dart';
import 'package:kaskita/features/reports/data/report_repository.dart';
import 'package:kaskita/features/reports/models/report_models.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('DateFormatter time helpers', () {
    test('formats 24-hour ISO datetime and distinguishes legacy date-only rows',
        () {
      final DateTime dt = DateTime(2026, 12, 8, 9, 5);
      expect(DateFormatter.toIsoDate(dt), '2026-12-08');
      expect(DateFormatter.toIsoDateTime(dt), '2026-12-08 09:05');
      expect(DateFormatter.time24(dt), '09:05');

      expect(DateFormatter.hasExplicitTime('2026-12-08'), isFalse);
      expect(DateFormatter.hasExplicitTime('2026-12-08 09:05'), isTrue);
      expect(DateFormatter.hasExplicitTime('2026-12-08T18:54:00'), isTrue);

      expect(
        DateFormatter.formatRawDateTime('2026-12-08', localeCode: 'id'),
        '08 Des 2026',
      );
      expect(
        DateFormatter.formatRawDateTime('2026-12-08 18:54', localeCode: 'id'),
        '08 Des 2026, 18:54',
      );
      expect(
        DateFormatter.formatRawDateTime('2026-12-08 18:54', localeCode: 'en'),
        '08 Dec 2026, 18:54',
      );
    });
  });

  group('Transaction time recording & SQL range accuracy', () {
    late Database db;
    late WalletRepository walletRepo;
    late TransactionRepository trxRepo;
    late TransactionQueryRepository queryRepo;
    late ReportRepository reportRepo;
    late DebtRepository debtRepo;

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
      queryRepo = TransactionQueryRepository(DatabaseHelper.instance);
      reportRepo = ReportRepository(DatabaseHelper.instance);
      debtRepo = DebtRepository(DatabaseHelper.instance);
      await walletRepo.completeOnboarding(initialCashBalance: 1000000);
    });

    tearDown(() async {
      await db.close();
    });

    test('orders same-day transactions by time descending and groups under one day',
        () async {
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 15000,
        trxDate: DateTime(2026, 12, 8, 8, 15),
        note: 'Sarapan',
      );
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 35000,
        trxDate: DateTime(2026, 12, 8, 19, 45),
        note: 'Makan Malam',
      );
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 25000,
        trxDate: DateTime(2026, 12, 8, 12, 30),
        note: 'Makan Siang',
      );

      final List<TransactionItemModel> items =
          await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
      expect(items.map((TransactionItemModel e) => e.note).toList(), <String>[
        'Makan Malam',
        'Makan Siang',
        'Sarapan',
      ]);
      expect(items.first.trxDate, '2026-12-08 19:45');

      final List<DailyTransactionGroupModel> groups =
          TransactionQueryRepository.groupTransactionsByDay(items);
      expect(groups.length, 1);
      expect(groups.first.isoDate, '2026-12-08');
      expect(groups.first.totalPureExpense, 75000);
    });

    test('includes end-of-month / end-of-year timestamped transactions in summaries and reports',
        () async {
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 50000,
        trxDate: DateTime(2026, 12, 31, 23, 55),
        note: 'Makan Tahun Baru',
      );

      final List<MonthlySummaryModel> yearly =
          await queryRepo.getYearlyMonthlySummaries(year: 2026);
      final MonthlySummaryModel dec =
          yearly.firstWhere((MonthlySummaryModel m) => m.month == 12);
      expect(dec.totalPureExpense, 50000);

      final List<MonthlyComparisonPoint> comparison =
          await reportRepo.getSixMonthComparison(
        endPeriod: DateTime(2026, 12, 1),
      );
      final MonthlyComparisonPoint decPoint = comparison.last;
      expect(decPoint.month, 12);
      expect(decPoint.pureExpense, 50000);

      final List<CategoryBreakdownItem> breakdown =
          await reportRepo.getCategoryBreakdownByRange(
        startDate: DateTime(2026, 12, 31),
        endDate: DateTime(2026, 12, 31),
        trxType: 'EXPENSE',
      );
      expect(breakdown.length, 1);
      expect(breakdown.first.totalAmount, 50000);
    });

    test('editing a legacy date-only transaction preserves date-only unless time is set',
        () async {
      final int id = await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 20000,
        trxDate: DateTime(2026, 12, 5),
        includeTime: false,
        note: 'Legacy Trx',
      );

      await trxRepo.updateTransaction(
        transactionId: id,
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 22000,
        trxDate: DateTime(2026, 12, 5),
        includeTime: false,
        note: 'Legacy Trx Edited',
      );

      List<TransactionItemModel> items =
          await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
      expect(items.first.trxDate, '2026-12-05');
      expect(DateFormatter.hasExplicitTime(items.first.trxDate), isFalse);

      await trxRepo.updateTransaction(
        transactionId: id,
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 22000,
        trxDate: DateTime(2026, 12, 5, 14, 20),
        includeTime: true,
        note: 'Legacy Trx With Time',
      );

      items = await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
      expect(items.first.trxDate, '2026-12-05 14:20');
      expect(DateFormatter.hasExplicitTime(items.first.trxDate), isTrue);
    });

    test('same-day debt settlement with timestamp is not marked late',
        () async {
      await trxRepo.recordTransaction(
        trxType: 'RECEIVABLE_OUT',
        walletId: 1,
        totalWalletAmount: 100000,
        trxDate: DateTime(2026, 12, 1, 10, 0),
        newContactName: 'Riko',
        dueDate: DateTime(2026, 12, 8),
        note: 'Pinjam tunai',
      );

      final List<ContactOptionModel> contacts = await trxRepo.getContacts();
      final int rikoId = contacts.first.id;

      await debtRepo.settleDebts(
        contactId: rikoId,
        debtType: 'RECEIVABLE',
        amount: 100000,
        settlementMethod: 'CASH',
        paymentDate: DateTime(2026, 12, 8, 21, 30),
        walletId: 1,
        note: 'Lunas malam',
      );

      final List<Map<String, Object?>> contactRows = await db.query(
        'contacts',
        where: 'id = ?',
        whereArgs: <Object>[rikoId],
      );
      expect(contactRows.first['late_count'], 0);
      expect(contactRows.first['trust_badge'], 'GOOD');
    });
  });
}
