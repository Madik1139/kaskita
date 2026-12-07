import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/data/ledger_overview_repository.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/utils/currency_formatter.dart';
import 'package:kaskita/features/debts/models/debt_models.dart';
import 'package:kaskita/features/debts/presentation/widgets/active_debt_row.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:kaskita/l10n/app_localizations_id.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Audit Tahap 4 Regression Tests (Migrasi v2, Performa, CHECK & UI Polish)', () {
    late Database db;
    late LedgerOverviewRepository overviewRepo;
    late TransactionQueryRepository queryRepo;

    setUp(() async {
      db = await databaseFactoryFfi.openDatabase(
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
      overviewRepo = LedgerOverviewRepository(DatabaseHelper.instance);
      queryRepo = TransactionQueryRepository(DatabaseHelper.instance);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'MEDIUM-01: Migrasi v1 -> v2 menambahkan 4 index performa tanpa kehilangan data',
      () async {
        // Hapus 4 index v2 untuk mensimulasikan database v1 lama
        await db.execute('DROP INDEX IF EXISTS idx_transactions_target_wallet;');
        await db.execute('DROP INDEX IF EXISTS idx_debts_source_trx;');
        await db.execute('DROP INDEX IF EXISTS idx_debt_payments_debt;');
        await db.execute('DROP INDEX IF EXISTS idx_debt_payments_trx;');

        // Jalankan migrasi bertahap v1 -> v2
        await DatabaseHelper.onUpgradeDatabase(db, 1, 2);

        final List<Map<String, Object?>> indexes = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'index'",
        );
        final Set<String> names = indexes
            .map((Map<String, Object?> r) => (r['name'] as String?) ?? '')
            .toSet();

        expect(names, contains('idx_transactions_target_wallet'));
        expect(names, contains('idx_debts_source_trx'));
        expect(names, contains('idx_debt_payments_debt'));
        expect(names, contains('idx_debt_payments_trx'));
      },
    );

    test(
      'LOW-04: CHECK constraints menolak nominal transaksi negatif & remaining_amount > principal_amount',
      () async {
        await expectLater(
          () => db.insert('transactions', <String, Object?>{
            'wallet_id': 1,
            'trx_type': 'EXPENSE',
            'total_wallet_amount': -5000,
            'pure_consumption_amount': 0,
            'trx_date': '2026-12-01',
          }),
          throwsA(isA<DatabaseException>()),
        );

        final int contactId = await db.insert('contacts', <String, Object?>{
          'name': 'Tester Constraint',
        });
        await expectLater(
          () => db.insert('debts', <String, Object?>{
            'contact_id': contactId,
            'debt_type': 'RECEIVABLE',
            'principal_amount': 50000,
            'remaining_amount': 60000,
            'status': 'UNPAID',
          }),
          throwsA(isA<DatabaseException>()),
        );
      },
    );

    test(
      'MEDIUM-01: Benchmark 1.000 transaksi — fetchOverview, getTransactionsByMonth, & getYearlyMonthlySummaries < 100ms',
      () async {
        await db.transaction((Transaction txn) async {
          final Batch batch = txn.batch();
          for (int i = 0; i < 1000; i++) {
            final int month = (i % 12) + 1;
            final int day = (i % 28) + 1;
            final String iso =
                '2026-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
            batch.insert('transactions', <String, Object?>{
              'wallet_id': 1,
              'category_id': (i % 2 == 0) ? 1 : 7,
              'trx_type': (i % 2 == 0) ? 'EXPENSE' : 'INCOME',
              'total_wallet_amount': 25000,
              'pure_consumption_amount': 25000,
              'note': 'Bench #$i',
              'trx_date': iso,
            });
          }
          await batch.commit(noResult: true);
        });

        final Stopwatch swOverview = Stopwatch()..start();
        await overviewRepo.fetchOverview();
        swOverview.stop();
        expect(swOverview.elapsedMilliseconds, lessThan(100));

        final Stopwatch swMonth = Stopwatch()..start();
        final List<TransactionItemModel> decItems =
            await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
        swMonth.stop();
        expect(decItems.isNotEmpty, isTrue);
        expect(swMonth.elapsedMilliseconds, lessThan(100));

        final Stopwatch swYear = Stopwatch()..start();
        final List<MonthlySummaryModel> yearly =
            await queryRepo.getYearlyMonthlySummaries(year: 2026);
        swYear.stop();
        expect(yearly.length, 12);
        expect(swYear.elapsedMilliseconds, lessThan(100));
      },
    );

    test(
      'LOW-02: CurrencyFormatter.formatCompact menangani batas pembulatan 999.500 & mendukung ID/EN',
      () {
        expect(CurrencyFormatter.formatCompact(999500, localeCode: 'id'), '1jt');
        expect(CurrencyFormatter.formatCompact(999500, localeCode: 'en'), '1M');
        expect(CurrencyFormatter.formatCompact(999500000, localeCode: 'id'), '1M');
        expect(CurrencyFormatter.formatCompact(999500000, localeCode: 'en'), '1B');
        expect(CurrencyFormatter.formatCompact(50000, localeCode: 'en'), '50K');
        expect(CurrencyFormatter.formatCompact(1500000, localeCode: 'en'), '1.5M');
        expect(CurrencyFormatter.formatCompact(1500000, localeCode: 'id'), '1,5jt');
      },
    );

    testWidgets(
      'LOW-01: ActiveDebtRow menampilkan progress bar cicilan parsial & format tanggal medium',
      (WidgetTester tester) async {
        const DebtItemModel partialDebt = DebtItemModel(
          id: 1,
          contactId: 1,
          debtType: 'RECEIVABLE',
          principalAmount: 100000,
          remainingAmount: 40000,
          status: 'PARTIAL',
          dueDate: '2026-11-15',
          note: 'Talangan Tiket',
          createdAt: '2026-11-01',
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ActiveDebtRow(
                item: partialDebt,
                l10n: AppLocalizationsId(),
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final LinearProgressIndicator progress = tester.widget(
          find.byType(LinearProgressIndicator),
        );
        expect(progress.value, closeTo(0.6, 0.001));
        expect(find.textContaining('15 Nov 2026'), findsOneWidget);
        expect(find.textContaining('2026-11-15'), findsNothing);
      },
    );
  });
}
