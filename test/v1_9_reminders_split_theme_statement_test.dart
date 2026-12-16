import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/theme/app_colors.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/features/reports/data/monthly_statement_pdf_builder.dart';
import 'package:kaskita/features/reports/data/monthly_statement_service.dart';
import 'package:kaskita/features/reports/models/monthly_statement_model.dart';
import 'package:kaskita/features/settings/data/app_security_service.dart';
import 'package:kaskita/features/settings/models/settings_models.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/transactions/presentation/widgets/daily_transaction_group_card.dart';
import 'package:kaskita/features/transactions/presentation/widgets/unified_period_ledger_card.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('v1.9 Daily Reminders, Split Paired Row, Theme Bug, & Monthly e-Statement', () {
    late Database db;
    late AppSecurityService securityService;
    late WalletRepository walletRepo;
    late TransactionRepository trxRepo;
    late MonthlyStatementService statementService;

    setUp(() async {
      db = await openDatabase(
        inMemoryDatabasePath,
        version: AppConstants.dbVersion,
        onCreate: DatabaseHelper.createSchemaAndSeed,
      );
      DatabaseHelper.overrideForTest(db);
      securityService = AppSecurityService(
        DatabaseHelper.instance,
        allowSqliteFallbackForTest: true,
      );
      walletRepo = WalletRepository(DatabaseHelper.instance);
      trxRepo = TransactionRepository(DatabaseHelper.instance);
      statementService = MonthlyStatementService(
        DatabaseHelper.instance,
        TransactionQueryRepository(DatabaseHelper.instance),
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('Daily reminder defaults to ON with 2 active slots (13:00 & 20:00)', () async {
      final AppSecurityConfigModel config =
          await securityService.getSecurityConfig();
      expect(config.dailyReminderEnabled, isTrue);
      expect(config.dailyReminderMiddayEnabled, isTrue);
      expect(config.dailyReminderMiddayHour, 13);
      expect(config.dailyReminderMiddayMinute, 0);
      expect(config.dailyReminderEveningEnabled, isTrue);
      expect(config.dailyReminderHour, 20);
      expect(config.dailyReminderMinute, 0);

      await securityService.saveDailyReminderMiddayTime(12, 30);
      await securityService.saveDailyReminderMiddayEnabled(false);
      await securityService.saveDailyReminderTime(21, 15);
      final AppSecurityConfigModel updated =
          await securityService.getSecurityConfig();
      expect(updated.dailyReminderEnabled, isTrue);
      expect(updated.dailyReminderMiddayEnabled, isFalse);
      expect(updated.dailyReminderMiddayHour, 12);
      expect(updated.dailyReminderMiddayMinute, 30);
      expect(updated.dailyReminderEveningEnabled, isTrue);
      expect(updated.dailyReminderHour, 21);
      expect(updated.dailyReminderMinute, 15);
    });

    test('StickyLedgerHeaderDelegate rebuilds immediately when theme or locale changes', () {
      final StickyLedgerHeaderDelegate lightId = StickyLedgerHeaderDelegate(
        totalIncome: 100000,
        totalPureExpense: 50000,
        showTopBorder: true,
        height: 120,
        theme: AppTheme.lightTheme,
        localeCode: 'id',
      );
      final StickyLedgerHeaderDelegate darkId = StickyLedgerHeaderDelegate(
        totalIncome: 100000,
        totalPureExpense: 50000,
        showTopBorder: true,
        height: 120,
        theme: AppTheme.darkTheme,
        localeCode: 'id',
      );
      final StickyLedgerHeaderDelegate lightEn = StickyLedgerHeaderDelegate(
        totalIncome: 100000,
        totalPureExpense: 50000,
        showTopBorder: true,
        height: 120,
        theme: AppTheme.lightTheme,
        localeCode: 'en',
      );

      expect(darkId.shouldRebuild(lightId), isTrue);
      expect(lightEn.shouldRebuild(lightId), isTrue);
      expect(lightId.shouldRebuild(lightId), isFalse);
    });

    testWidgets('Home StickyLedgerHeader updates color on theme switch without scrolling', (WidgetTester tester) async {
      final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(ThemeMode.light);

      await tester.pumpWidget(
        ProviderScope(
          child: ValueListenableBuilder<ThemeMode>(
            valueListenable: mode,
            builder: (BuildContext context, ThemeMode themeMode, _) {
              return MaterialApp(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeMode,
                locale: const Locale('id'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: Builder(
                    builder: (BuildContext innerCtx) => CustomScrollView(
                      slivers: <Widget>[
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: StickyLedgerHeaderDelegate(
                            totalIncome: 100000,
                            totalPureExpense: 25000,
                            showTopBorder: true,
                            height: StickyLedgerHeaderDelegate.computeHeight(
                              innerCtx,
                              showTopBorder: true,
                            ),
                            theme: Theme.of(innerCtx),
                            localeCode: 'id',
                          ),
                        ),
                        const SliverToBoxAdapter(
                          child: SizedBox(height: 800),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      Material headerMaterial = tester.widget<Material>(
        find.descendant(
          of: find.byType(SliverPersistentHeader),
          matching: find.byType(Material),
        ).first,
      );
      expect(headerMaterial.color, AppColors.lightSurface);

      mode.value = ThemeMode.dark;
      await tester.pumpAndSettle();

      headerMaterial = tester.widget<Material>(
        find.descendant(
          of: find.byType(SliverPersistentHeader),
          matching: find.byType(Material),
        ).first,
      );
      expect(headerMaterial.color, AppColors.darkSurface);
    });

    testWidgets('Partial split expense renders paired receivable row on Home', (WidgetTester tester) async {
      const TransactionItemModel splitItem = TransactionItemModel(
        id: 42,
        trxType: 'EXPENSE',
        totalWalletAmount: 15000,
        pureConsumptionAmount: 10000,
        note: 'Makan Siang',
        trxDate: '2026-12-16 12:30',
        walletId: 1,
        walletName: 'Dompet Tunai',
        categoryId: 1,
        categoryName: 'Makan & Minum',
        linkedDebtId: 9,
        contactName: 'Budi',
        splitShares: <SplitShareItemModel>[
          SplitShareItemModel(
            debtId: 9,
            contactId: 3,
            contactName: 'Budi',
            amount: 5000,
            remainingAmount: 5000,
          ),
        ],
      );

      final DailyTransactionGroupModel group = DailyTransactionGroupModel(
        date: DateTime(2026, 12, 16),
        isoDate: '2026-12-16',
        totalIncome: 0,
        totalPureExpense: 10000,
        items: <TransactionItemModel>[splitItem],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: DailyTransactionGroupCard(group: group),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Makan Siang'), findsOneWidget);
      expect(find.text('-Rp 10.000'), findsWidgets);
      expect(find.byKey(const Key('split_receivable_row_42_0')), findsOneWidget);
      expect(find.text('Talangan Teman'), findsOneWidget);
      expect(find.text('Talangan: Makan Siang'), findsOneWidget);
      expect(find.text('-Rp 5.000'), findsOneWidget);
    });

    testWidgets('Mutation rows display clear +/- cashflow signs including filtered transfers', (WidgetTester tester) async {
      const List<TransactionItemModel> items = <TransactionItemModel>[
        TransactionItemModel(
          id: 1,
          trxType: 'RECEIVABLE_OUT',
          totalWalletAmount: 50000,
          pureConsumptionAmount: 0,
          note: 'Pinjamkan Andi',
          trxDate: '2026-12-16 10:00',
          walletId: 1,
          walletName: 'Dompet Tunai',
          contactName: 'Andi',
        ),
        TransactionItemModel(
          id: 2,
          trxType: 'DEBT_IN',
          totalWalletAmount: 75000,
          pureConsumptionAmount: 0,
          note: 'Pinjam dari Citra',
          trxDate: '2026-12-16 11:00',
          walletId: 1,
          walletName: 'Dompet Tunai',
          contactName: 'Citra',
        ),
        TransactionItemModel(
          id: 3,
          trxType: 'RECEIVABLE_SETTLE',
          totalWalletAmount: 20000,
          pureConsumptionAmount: 0,
          note: 'Cicilan Andi',
          trxDate: '2026-12-16 12:00',
          walletId: 1,
          walletName: 'Dompet Tunai',
        ),
        TransactionItemModel(
          id: 4,
          trxType: 'PAYABLE_SETTLE',
          totalWalletAmount: 30000,
          pureConsumptionAmount: 0,
          note: 'Bayar Citra',
          trxDate: '2026-12-16 13:00',
          walletId: 1,
          walletName: 'Dompet Tunai',
        ),
        TransactionItemModel(
          id: 5,
          trxType: 'TRANSFER',
          totalWalletAmount: 100000,
          pureConsumptionAmount: 0,
          note: 'Topup BCA',
          trxDate: '2026-12-16 14:00',
          walletId: 1,
          walletName: 'Dompet Tunai',
          targetWalletId: 2,
          targetWalletName: 'BCA',
        ),
        TransactionItemModel(
          id: 6,
          trxType: 'RECEIVABLE_SETTLE',
          totalWalletAmount: 0,
          pureConsumptionAmount: 0,
          paymentAmountTotal: 25000,
          isPaymentTransaction: true,
          note: 'Lunas Traktiran',
          trxDate: '2026-12-16 15:00',
        ),
      ];

      final DailyTransactionGroupModel group = DailyTransactionGroupModel(
        date: DateTime(2026, 12, 16),
        isoDate: '2026-12-16',
        totalIncome: 0,
        totalPureExpense: 0,
        items: items,
      );

      // 1. All Wallets view
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: DailyTransactionGroupCard(
                  group: group,
                  useWalletFilterOverride: true,
                  walletFilterOverride: null,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('-Rp 50.000'), findsOneWidget);
      expect(find.text('+Rp 75.000'), findsOneWidget);
      expect(find.text('+Rp 20.000'), findsOneWidget);
      expect(find.text('-Rp 30.000'), findsOneWidget);
      expect(find.text('Rp 100.000'), findsOneWidget); // Transfer net 0 across all wallets
      expect(find.text('Rp 25.000'), findsOneWidget); // Non-cash treat no sign

      // 2. Source wallet filtered (wallet 1 -> Transfer shows -Rp 100.000)
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: DailyTransactionGroupCard(
                  group: group,
                  useWalletFilterOverride: true,
                  walletFilterOverride: 1,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('-Rp 100.000'), findsOneWidget);

      // 3. Target wallet filtered (wallet 2 -> Transfer shows +Rp 100.000)
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: DailyTransactionGroupCard(
                  group: group,
                  useWalletFilterOverride: true,
                  walletFilterOverride: 2,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('+Rp 100.000'), findsOneWidget);
    });

    test('MonthlyStatementService calculates opening/closing/running balances & builds PDF + CSV', () async {
      await walletRepo.updateWallet(
        id: 1,
        name: 'Dompet Tunai',
        type: 'CASH',
        currentBalance: 100000,
      );

      // Nov 2026: Income +500.000 -> Balance 600.000
      await trxRepo.recordTransaction(
        trxType: 'INCOME',
        walletId: 1,
        categoryId: 7,
        totalWalletAmount: 500000,
        trxDate: DateTime(2026, 11, 5, 9, 0),
        note: 'Gaji Nov',
      );
      // Nov 2026: Split Expense 15.000 (10.000 self + 5.000 Budi) -> Balance 585.000
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 15000,
        trxDate: DateTime(2026, 11, 10, 12, 30),
        note: 'Nasi Padang',
        isSplitTalangan: true,
        friendShareAmount: 5000,
        newContactName: 'Budi',
      );
      // Dec 2026 (future relative to Nov statement): Expense 50.000 -> Current balance 535.000
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 2,
        totalWalletAmount: 50000,
        trxDate: DateTime(2026, 12, 2, 8, 0),
        note: 'Bensin Des',
      );

      final MonthlyStatementData novStatement =
          await statementService.buildStatementData(
        year: 2026,
        month: 11,
        languageCode: 'id',
      );

      expect(novStatement.openingBalance, 100000);
      expect(novStatement.closingBalance, 585000);
      expect(novStatement.totalCashIn, 500000);
      expect(novStatement.totalCashOut, 15000);
      expect(novStatement.totalIncome, 500000);
      expect(novStatement.totalPureExpense, 10000);
      expect(novStatement.totalReceivableLent, 5000);
      expect(novStatement.entries.length, 2);
      expect(novStatement.entries[0].runningBalance, 600000);
      expect(novStatement.entries[1].runningBalance, 585000);
      expect(novStatement.entries[1].splitDetailLabel, contains('Budi'));

      final String csvText =
          statementService.buildMonthlyCsv(novStatement, languageCode: 'id');
      expect(csvText, contains('2026-11'));
      expect(csvText, contains('Nasi Padang'));
      expect(csvText, contains('585000'));

      final Uint8List pdfBytes = await MonthlyStatementPdfBuilder.build(
        novStatement,
        languageCode: 'id',
      );
      expect(pdfBytes.length, greaterThan(1000));
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
    });
  });
}
