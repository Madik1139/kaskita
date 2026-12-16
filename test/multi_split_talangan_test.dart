import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/features/debts/data/debt_repository.dart';
import 'package:kaskita/features/debts/models/debt_models.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/transactions/presentation/widgets/daily_transaction_group_card.dart';
import 'package:kaskita/features/transactions/presentation/widgets/monthly_ledger_view.dart';
import 'package:kaskita/features/transactions/presentation/widgets/split_expense_section.dart';
import 'package:kaskita/features/transactions/providers/transaction_provider.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Widget _wrapWithApp(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Multi-Friend Split Talangan & Full Talangan', () {
    late Database db;
    late WalletRepository walletRepo;
    late TransactionRepository trxRepo;
    late TransactionQueryRepository queryRepo;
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
      debtRepo = DebtRepository(DatabaseHelper.instance);

      await walletRepo.completeOnboarding(initialCashBalance: 500000);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'Catat, query tanpa duplikasi, edit menjadi 100% talangan, dan hapus multi-teman',
      () async {
        const int walletId = 1;
        final DateTime trxDate = DateTime(2026, 12, 15, 12, 30);

        final int trxId = await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: walletId,
          totalWalletAmount: 90000,
          trxDate: trxDate,
          categoryId: 1,
          note: 'Makan Siang Tim',
          isSplitTalangan: true,
          splitShares: const <SplitShareItemModel>[
            SplitShareItemModel(contactName: 'Budi', amount: 30000),
            SplitShareItemModel(contactName: 'Riko', amount: 30000),
          ],
        );

        final List<TransactionItemModel> list = await queryRepo.getTransactionsByMonth(
          year: 2026,
          month: 12,
        );
        expect(list.length, 1);
        final TransactionItemModel item = list.first;
        expect(item.id, trxId);
        expect(item.isSplitTalangan, isTrue);
        expect(item.isFullTalangan, isFalse);
        expect(item.pureConsumptionAmount, 30000);
        expect(item.totalWalletAmount, 90000);
        expect(item.splitShares.length, 2);
        expect(item.splitContactsSummary, 'Budi, Riko');

        final List<ContactSummaryModel> contacts = await debtRepo.getContactsSummary();
        expect(contacts.length, 2);
        expect(contacts.every((ContactSummaryModel c) => c.netBalance == 30000), isTrue);

        // Edit menjadi 100% talangan penuh (Rp 10.000 untuk Budi 5.000 + Riko 5.000)
        await trxRepo.updateTransaction(
          transactionId: trxId,
          trxType: 'EXPENSE',
          walletId: walletId,
          totalWalletAmount: 10000,
          trxDate: trxDate,
          categoryId: 1,
          note: 'Belikan Makan Teman',
          isSplitTalangan: true,
          splitShares: <SplitShareItemModel>[
            SplitShareItemModel(
              contactId: contacts.firstWhere((ContactSummaryModel c) => c.name == 'Budi').id,
              contactName: 'Budi',
              amount: 5000,
            ),
            SplitShareItemModel(
              contactId: contacts.firstWhere((ContactSummaryModel c) => c.name == 'Riko').id,
              contactName: 'Riko',
              amount: 5000,
            ),
          ],
        );

        final List<TransactionItemModel> afterEdit = await queryRepo.getTransactionsByMonth(
          year: 2026,
          month: 12,
        );
        expect(afterEdit.length, 1);
        expect(afterEdit.first.pureConsumptionAmount, 0);
        expect(afterEdit.first.isFullTalangan, isTrue);
        expect(afterEdit.first.totalWalletAmount, 10000);
        expect(afterEdit.first.splitShares.length, 2);

        final FinancialIndicatorsModel afterEditIndicators =
            await walletRepo.calculateIndicators();
        expect(afterEditIndicators.totalWalletBalance, 490000);

        // Hapus transaksi -> saldo dompet & kedua kontak kembali 0
        await trxRepo.deleteTransaction(trxId);
        final FinancialIndicatorsModel afterDeleteIndicators =
            await walletRepo.calculateIndicators();
        expect(afterDeleteIndicators.totalWalletBalance, 500000);
        final List<ContactSummaryModel> contactsAfterDelete =
            await debtRepo.getContactsSummary();
        expect(
          contactsAfterDelete.every((ContactSummaryModel c) => c.netBalance == 0),
          isTrue,
        );
      },
    );

    testWidgets(
      'DailyTransactionGroupCard memecah Talangan Penuh multi-teman per teman dengan tanda keluar (-)',
      (WidgetTester tester) async {
        const TransactionItemModel fullTalanganItem = TransactionItemModel(
          id: 1,
          trxType: 'EXPENSE',
          totalWalletAmount: 10000,
          pureConsumptionAmount: 0,
          note: 'Belikan Makan',
          trxDate: '2026-12-15T12:00:00',
          walletId: 1,
          walletName: 'Dompet Tunai',
          categoryName: 'Makan & Minum',
          linkedDebtId: 10,
          splitShares: <SplitShareItemModel>[
            SplitShareItemModel(debtId: 10, contactId: 1, contactName: 'Budi', amount: 5000),
            SplitShareItemModel(debtId: 11, contactId: 2, contactName: 'Riko', amount: 5000),
          ],
        );

        final DailyTransactionGroupModel group = DailyTransactionGroupModel(
          date: DateTime(2026, 12, 15),
          isoDate: '2026-12-15',
          totalIncome: 0,
          totalPureExpense: 0,
          items: const <TransactionItemModel>[fullTalanganItem],
        );

        await tester.pumpWidget(
          _wrapWithApp(DailyTransactionGroupCard(group: group)),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('full_talangan_share_row_1_0')), findsOneWidget);
        expect(find.byKey(const Key('full_talangan_share_row_1_1')), findsOneWidget);
        expect(find.text('Belikan Makan'), findsNWidgets(2));
        expect(find.textContaining('Talangan Penuh • Budi'), findsOneWidget);
        expect(find.textContaining('Talangan Penuh • Riko'), findsOneWidget);
        expect(find.text('-Rp 5.000'), findsNWidgets(2));
      },
    );

    testWidgets(
      'SplitExpenseSection mendukung tambah teman dan tombol Bagi Rata (+Saya & Teman)',
      (WidgetTester tester) async {
        bool addRowTapped = false;
        bool withMeTapped = false;
        bool friendsOnlyTapped = false;

        await tester.pumpWidget(
          _wrapWithApp(
            Padding(
              padding: const EdgeInsets.all(16),
              child: SplitExpenseSection(
                enabled: true,
                onToggle: (_) {},
                totalWalletAmount: 90000,
                splitShares: const <SplitShareItemModel>[
                  SplitShareItemModel(contactId: 1, contactName: 'Budi', amount: 30000),
                  SplitShareItemModel(contactId: 2, contactName: 'Riko', amount: 30000),
                ],
                activeSplitIndex: null,
                onSelectSplitAmountInput: (_) {},
                onSelectSplitContact: (_, _, _) {},
                onAddSplitRow: () => addRowTapped = true,
                onRemoveSplitRow: (_) {},
                onSplitEqualWithMe: () => withMeTapped = true,
                onSplitEqualFriendsOnly: () => friendsOnlyTapped = true,
                contacts: const <ContactOptionModel>[
                  ContactOptionModel(id: 1, name: 'Budi', netBalance: 0, trustBadge: 'GOOD'),
                  ContactOptionModel(id: 2, name: 'Riko', netBalance: 0, trustBadge: 'GOOD'),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DropdownButton<int>), findsNWidgets(2));
        await tester.tap(find.text('Tambah Teman'));
        await tester.tap(find.text('Bagi Rata (+Saya)'));
        await tester.tap(find.text('Bagi Rata (Teman)'));
        await tester.pumpAndSettle();

        expect(addRowTapped, isTrue);
        expect(withMeTapped, isTrue);
        expect(friendsOnlyTapped, isTrue);
      },
    );

    test(
      'TransactionsNotifier.recordTransaction menyelaraskan selectedPeriodProvider & selectedCalendarDayProvider ke bulan transaksi',
      () async {
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);

        container.read(selectedPeriodProvider.notifier).state =
            DateTime(2026, 12, 1);
        container.read(selectedCalendarDayProvider.notifier).state =
            DateTime(2026, 12, 15);

        await container.read(transactionsProvider.future);
        await container.read(transactionsProvider.notifier).recordTransaction(
              trxType: 'EXPENSE',
              walletId: 1,
              totalWalletAmount: 25000,
              trxDate: DateTime(2026, 10, 20, 14, 15),
              categoryId: 1,
              note: 'Catatan Bulan Lalu',
            );

        expect(container.read(selectedPeriodProvider), DateTime(2026, 10, 1));
        expect(
          container.read(selectedCalendarDayProvider),
          DateTime(2026, 10, 20),
        );
        final TransactionsPeriodState periodState =
            await container.read(transactionsProvider.future);
        expect(
          periodState.monthTransactions
              .any((TransactionItemModel t) => t.note == 'Catatan Bulan Lalu'),
          isTrue,
        );
      },
    );

    test(
      'getYearlyMonthlySummaries mendeteksi mutationCount untuk bulan/minggu yang hanya berisi talangan penuh 100%',
      () async {
        await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: 1,
          totalWalletAmount: 10000,
          trxDate: DateTime(2026, 9, 10, 12, 0),
          categoryId: 1,
          note: 'Talangan Penuh September',
          isSplitTalangan: true,
          splitShares: const <SplitShareItemModel>[
            SplitShareItemModel(contactName: 'Budi', amount: 10000),
          ],
        );

        final List<MonthlySummaryModel> summaries =
            await queryRepo.getYearlyMonthlySummaries(year: 2026);
        final MonthlySummaryModel sep =
            summaries.firstWhere((MonthlySummaryModel s) => s.month == 9);
        expect(sep.totalIncome, 0);
        expect(sep.totalPureExpense, 0);
        expect(sep.mutationCount, 1);
        expect(sep.hasActivity, isTrue);
        expect(sep.hasMutationOnly, isTrue);
        expect(sep.weeks.length, 1);
        expect(sep.weeks.first.hasMutationOnly, isTrue);
      },
    );

    testWidgets(
      'MonthlyLedgerView menampilkan legend mutasi & bisa diketuk untuk membuka tab Harian pada bulan mutasi',
      (WidgetTester tester) async {
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);

        const List<MonthlySummaryModel> summaries = <MonthlySummaryModel>[
          MonthlySummaryModel(
            year: 2026,
            month: 9,
            totalIncome: 0,
            totalPureExpense: 0,
            mutationCount: 1,
            weeks: <WeeklyBreakdownModel>[
              WeeklyBreakdownModel(
                weekNumber: 2,
                startDay: 8,
                endDay: 14,
                totalIncome: 0,
                totalPureExpense: 0,
                mutationCount: 1,
              ),
            ],
          ),
        ];

        container.read(selectedLedgerSubTabProvider.notifier).state =
            LedgerViewSubTab.monthly;

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              locale: Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: MonthlyLedgerView(summaries: summaries),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('September 2026'), findsOneWidget);
        expect(
          find.text('Mutasi / Transfer / Pelunasan'),
          findsOneWidget,
        );

        await tester.tap(find.text('September 2026'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Minggu 2'), findsOneWidget);

        await tester.tap(find.textContaining('Minggu 2'));
        await tester.pumpAndSettle();
        expect(container.read(selectedPeriodProvider), DateTime(2026, 9, 1));
        expect(
          container.read(selectedLedgerSubTabProvider),
          LedgerViewSubTab.daily,
        );
      },
    );
  });
}
