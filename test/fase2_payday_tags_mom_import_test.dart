import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/core/utils/date_formatter.dart';
import 'package:kaskita/features/reports/data/report_repository.dart';
import 'package:kaskita/features/reports/models/report_models.dart';
import 'package:kaskita/features/reports/presentation/widgets/report_cashflow_summary_card.dart';
import 'package:kaskita/features/settings/data/app_security_service.dart';
import 'package:kaskita/features/settings/data/backup_restore_service.dart';
import 'package:kaskita/features/settings/data/data_import_service.dart';
import 'package:kaskita/features/settings/data/spreadsheet_reader.dart';
import 'package:kaskita/features/settings/presentation/help_center_screen.dart';
import 'package:kaskita/features/transactions/data/tag_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/tag_model.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/wallets/data/category_repository.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/features/wallets/models/category_model.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Uint8List _buildMinimalXlsxBytes() {
  final Archive archive = Archive();
  const String sharedStringsXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" count="8" uniqueCount="8">
  <si><t>Date</t></si>
  <si><t>Account</t></si>
  <si><t>Category</t></si>
  <si><t>Note</t></si>
  <si><t>Amount</t></si>
  <si><t>Income/Expense</t></si>
  <si><t>BCA</t></si>
  <si><t>Makan Siang</t></si>
</sst>''';
  const String sheetXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <sheetData>
    <row r="1">
      <c r="A1" t="s"><v>0</v></c>
      <c r="B1" t="s"><v>1</v></c>
      <c r="C1" t="s"><v>2</v></c>
      <c r="D1" t="s"><v>3</v></c>
      <c r="E1" t="s"><v>4</v></c>
      <c r="F1" t="s"><v>5</v></c>
    </row>
    <row r="2">
      <c r="A2" t="inlineStr"><is><t>15/12/2026</t></is></c>
      <c r="B2" t="s"><v>6</v></c>
      <c r="C2" t="inlineStr"><is><t>Makanan</t></is></c>
      <c r="D2" t="s"><v>7</v></c>
      <c r="E2"><v>45000</v></c>
      <c r="F2" t="inlineStr"><is><t>Expense</t></is></c>
    </row>
  </sheetData>
</worksheet>''';

  final List<int> ssBytes = utf8.encode(sharedStringsXml);
  final List<int> shBytes = utf8.encode(sheetXml);
  archive.addFile(ArchiveFile('xl/sharedStrings.xml', ssBytes.length, ssBytes));
  archive.addFile(
    ArchiveFile('xl/worksheets/sheet1.xml', shBytes.length, shBytes),
  );
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database testDb;

  setUp(() async {
    testDb = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        singleInstance: false,
        version: AppConstants.dbVersion,
        onConfigure: (Database db) async {
          await db.execute('PRAGMA foreign_keys = ON;');
        },
        onCreate: DatabaseHelper.createSchemaAndSeed,
        onUpgrade: DatabaseHelper.onUpgradeDatabase,
      ),
    );
    DatabaseHelper.overrideForTest(testDb);
  });

  tearDown(() async {
    await testDb.close();
  });

  group('Payday Cycle (Tanggal Mulai Bulanan)', () {
    test('calculates cycle ranges accurately for day 1 and day 25', () {
      final (DateTime s1, DateTime e1) =
          DateFormatter.cycleRangeForMonth(2026, 11, startDay: 1);
      expect(s1, DateTime(2026, 11, 1));
      expect(e1, DateTime(2026, 11, 30));

      final (DateTime s25, DateTime e25) =
          DateFormatter.cycleRangeForMonth(2026, 11, startDay: 25);
      expect(s25, DateTime(2026, 11, 25));
      expect(e25, DateTime(2026, 12, 24));
    });

    test('persists monthlyStartDay and filters monthly transactions by cycle',
        () async {
      final AppSecurityService sec =
          AppSecurityService(DatabaseHelper.instance);
      await sec.saveMonthlyStartDay(25);
      final startup = await sec.loadStartupSettings();
      expect(startup.monthlyStartDay, 25);

      final WalletRepository walletRepo =
          WalletRepository(DatabaseHelper.instance);
      final CategoryRepository catRepo =
          CategoryRepository(DatabaseHelper.instance);
      final TransactionRepository trxRepo =
          TransactionRepository(DatabaseHelper.instance);
      final TransactionQueryRepository queryRepo =
          TransactionQueryRepository(DatabaseHelper.instance);

      final WalletModel cash = (await walletRepo.getActiveWallets()).first;
      final CategoryModel food =
          (await catRepo.getCategoriesByType('EXPENSE')).first;

      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: cash.id,
        categoryId: food.id,
        totalWalletAmount: 10000,
        trxDate: DateTime(2026, 11, 24),
        note: 'Sebelum gajian',
      );
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: cash.id,
        categoryId: food.id,
        totalWalletAmount: 20000,
        trxDate: DateTime(2026, 11, 25),
        note: 'Awal siklus Nov',
      );
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: cash.id,
        categoryId: food.id,
        totalWalletAmount: 30000,
        trxDate: DateTime(2026, 12, 10),
        note: 'Tengah siklus Nov',
      );

      final List<TransactionItemModel> cycleItems =
          await queryRepo.getTransactionsByMonth(
        year: 2026,
        month: 11,
        monthlyStartDay: 25,
      );
      expect(cycleItems.length, 2);
      expect(
        cycleItems.map((TransactionItemModel e) => e.note),
        containsAll(<String>['Awal siklus Nov', 'Tengah siklus Nov']),
      );
    });
  });

  group('Transaction Tags (#tag) & Backup Compatibility', () {
    test('creates tags, attaches to transactions, filters in search, and restores JSON',
        () async {
      final TagRepository tagRepo = TagRepository(DatabaseHelper.instance);
      final TransactionRepository trxRepo =
          TransactionRepository(DatabaseHelper.instance);
      final TransactionQueryRepository queryRepo =
          TransactionQueryRepository(DatabaseHelper.instance);
      final WalletRepository walletRepo =
          WalletRepository(DatabaseHelper.instance);
      final CategoryRepository catRepo =
          CategoryRepository(DatabaseHelper.instance);
      final BackupRestoreService backup =
          BackupRestoreService(DatabaseHelper.instance);

      final TagModel liburan = await tagRepo.createTag(name: '#liburan');
      final TagModel kantor = await tagRepo.createTag(name: 'kantor');
      expect(liburan.name, 'liburan');

      final WalletModel cash = (await walletRepo.getActiveWallets()).first;
      final CategoryModel food =
          (await catRepo.getCategoriesByType('EXPENSE')).first;

      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: cash.id,
        categoryId: food.id,
        totalWalletAmount: 50000,
        trxDate: DateTime(2026, 12, 10),
        note: 'Makan di Bali',
        tagIds: <int>[liburan.id],
      );
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: cash.id,
        categoryId: food.id,
        totalWalletAmount: 25000,
        trxDate: DateTime(2026, 12, 11),
        note: 'Kopi rapat',
        tagIds: <int>[kantor.id],
      );

      final List<TransactionItemModel> liburanHits =
          await queryRepo.searchTransactions(tagId: liburan.id);
      expect(liburanHits.length, 1);
      expect(liburanHits.first.note, 'Makan di Bali');
      expect(liburanHits.first.tags.map((TagModel t) => t.name), <String>['liburan']);

      // Backup & Restore round-trip
      final String jsonBackup = await backup.buildJsonBackupString();
      await DatabaseHelper.instance.resetAllData();
      expect((await tagRepo.getAllTags()).isEmpty, isTrue);

      await backup.restoreFromJsonString(jsonBackup);
      final List<TransactionItemModel> restored =
          await queryRepo.searchTransactions(tagId: liburan.id);
      expect(restored.length, 1);
      expect(restored.first.tags.first.name, 'liburan');
    });
  });

  group('Reports MoM % & Wallet Type Expense Breakdown', () {
    test('computes wallet type breakdown and MoM percentage accurately', () async {
      final WalletRepository walletRepo =
          WalletRepository(DatabaseHelper.instance);
      final CategoryRepository catRepo =
          CategoryRepository(DatabaseHelper.instance);
      final TransactionRepository trxRepo =
          TransactionRepository(DatabaseHelper.instance);
      final ReportRepository reportRepo =
          ReportRepository(DatabaseHelper.instance);

      final WalletModel cash = (await walletRepo.getActiveWallets()).first;
      final WalletModel bca = await walletRepo.createWallet(
        name: 'BCA',
        type: 'BANK',
        initialBalance: 1000000,
      );
      final CategoryModel food =
          (await catRepo.getCategoriesByType('EXPENSE')).first;

      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: cash.id,
        categoryId: food.id,
        totalWalletAmount: 100000,
        trxDate: DateTime(2026, 12, 5),
        note: 'Tunai',
      );
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: bca.id,
        categoryId: food.id,
        totalWalletAmount: 300000,
        trxDate: DateTime(2026, 12, 6),
        note: 'Bank',
      );

      final List<WalletTypeExpenseItem> breakdown =
          await reportRepo.getWalletTypeExpenseBreakdown(
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
      );
      expect(breakdown.length, 2);
      expect(breakdown.first.walletType, 'BANK');
      expect(breakdown.first.totalAmount, 300000);
      expect(breakdown.first.percentage, closeTo(75.0, 0.1));
    });

    testWidgets('ReportCashflowSummaryCard renders MoM strip & wallet breakdown',
        (WidgetTester tester) async {
      final ReportSummaryState report = ReportSummaryState(
        activePeriod: DateTime(2026, 12, 1),
        sixMonthTrend: const <MonthlyComparisonPoint>[],
        categoryBreakdown: const <CategoryBreakdownItem>[],
        totalPureExpenseInMonth: 400000,
        categoryRangeStart: DateTime(2026, 12, 1),
        categoryRangeEnd: DateTime(2026, 12, 31),
        categoryGranularity: ReportPeriodGranularity.monthly,
        categoryType: ReportCategoryType.expense,
        rangeTotalIncome: 1000000,
        rangeTotalExpense: 400000,
        previousRangeExpense: 500000,
        walletTypeBreakdown: const <WalletTypeExpenseItem>[
          WalletTypeExpenseItem(
            walletType: 'BANK',
            totalAmount: 300000,
            percentage: 75.0,
          ),
          WalletTypeExpenseItem(
            walletType: 'CASH',
            totalAmount: 100000,
            percentage: 25.0,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ReportCashflowSummaryCard(report: report)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('report_mom_comparison_strip')), findsOneWidget);
      expect(find.textContaining('20%'), findsOneWidget);
      expect(find.text('Bank'), findsOneWidget);
      expect(find.text('Tunai'), findsOneWidget);
    });
  });

  group('CSV & Excel (.xlsx) Importer (Money Manager & KasKita)', () {
    test('parses Money Manager TSV & commits transactions atomically', () async {
      const String mmTsv =
          'Date\tAccount\tCategory\tSubcategory\tNote\tIDR\tIncome/Expense\tDescription\n'
          '07/12/2026\tTunai\tMakanan\t\tNasi Goreng\tRp 20.000,00\tExpense\tMakan malam\n'
          '08/12/2026\tBCA\tGaji\t\tGaji Desember\t5000000\tIncome\t\n'
          '09/12/2026\tBCA\tGoPay\t\tTopup GoPay\t100000\tTransfer-Out\t';

      final DataImportService importService =
          DataImportService(DatabaseHelper.instance);
      final ImportPreviewResult preview = await importService.parseBytes(
        Uint8List.fromList(utf8.encode(mmTsv)),
        fileName: 'money_manager_export.xls',
      );

      expect(preview.detectedFormat, 'Money Manager');
      expect(preview.drafts.length, 3);
      expect(preview.drafts[2].trxType, 'TRANSFER');
      expect(preview.drafts[2].targetWalletName, 'GoPay');

      final int imported = await importService.commitImport(preview.drafts);
      expect(imported, 3);

      final List<WalletModel> wallets =
          await WalletRepository(DatabaseHelper.instance).getActiveWallets();
      final WalletModel bca =
          wallets.firstWhere((WalletModel w) => w.name == 'BCA');
      final WalletModel gopay =
          wallets.firstWhere((WalletModel w) => w.name == 'GoPay');
      expect(bca.type, 'BANK');
      expect(bca.currentBalance, 4900000);
      expect(gopay.type, 'EWALLET');
      expect(gopay.currentBalance, 100000);
    });

    test('parses real .xlsx (ZIP + sharedStrings + sheet1) cleanly', () {
      final Uint8List xlsxBytes = _buildMinimalXlsxBytes();
      final List<List<String>> rows = SpreadsheetReader.readBytes(
        xlsxBytes,
        fileName: 'export.xlsx',
      );
      expect(rows.length, 2);
      final ImportPreviewResult preview = DataImportService.parseMatrix(
        rows,
        fileName: 'export.xlsx',
      );
      expect(preview.detectedFormat, 'Money Manager');
      expect(preview.drafts.length, 1);
      expect(preview.drafts.first.walletName, 'BCA');
      expect(preview.drafts.first.amount, 45000);
      expect(preview.drafts.first.note, 'Makan Siang');
    });
  });

  group('Searchable Help Center', () {
    testWidgets('filters guides/glossary/FAQ live and shows empty state',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HelpCenterScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('help_center_search_field')),
        'talangan',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Talangan Makan'), findsOneWidget);
      expect(find.text('Topik Tidak Ditemukan'), findsNothing);

      await tester.enterText(
        find.byKey(const Key('help_center_search_field')),
        'zzz_tidak_ada',
      );
      await tester.pumpAndSettle();
      expect(find.text('Topik Tidak Ditemukan'), findsOneWidget);
    });
  });
}
