import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/app.dart';
import 'package:kaskita/core/data/ledger_overview_repository.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/presentation/widgets/home_app_bar_actions.dart';
import 'package:kaskita/core/presentation/widgets/unified_ledger_summary_card.dart';
import 'package:kaskita/core/providers/app_preferences_provider.dart';
import 'package:kaskita/core/providers/ledger_overview_provider.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/core/utils/date_formatter.dart';
import 'package:kaskita/core/widgets/tactile_card.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:kaskita/features/settings/data/app_security_service.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/presentation/widgets/calendar_ledger_view.dart';
import 'package:kaskita/features/transactions/presentation/widgets/daily_transaction_group_card.dart';
import 'package:kaskita/features/transactions/presentation/widgets/monthly_ledger_view.dart';
import 'package:kaskita/features/transactions/presentation/widgets/period_ledger_pager.dart';
import 'package:kaskita/features/transactions/presentation/widgets/period_summary_header.dart';
import 'package:kaskita/features/transactions/providers/transaction_provider.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kaskita/core/constants/app_constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Redesain Halaman Beranda: Show/Hide Saldo, Header Periode, Kartu Terpadu & Swipe', () {
    late Database db;
    late WalletRepository walletRepo;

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
      await LedgerOverviewRepository(DatabaseHelper.instance).seedDemoData();
      await walletRepo.completeOnboarding(initialCashBalance: 500000);
    });

    tearDown(() async {
      await db.close();
    });

    test('1. DateFormatter.shortMonthYear mendukung Bahasa Indonesia (id) dan Inggris (en)', () {
      expect(
        DateFormatter.shortMonthYear(DateTime(2026, 8, 1), localeCode: 'id'),
        'Agu 2026',
      );
      expect(
        DateFormatter.shortMonthYear(DateTime(2026, 8, 1), localeCode: 'en'),
        'Aug 2026',
      );
      expect(
        DateFormatter.shortMonthYear(DateTime(2026, 12, 1), localeCode: 'id'),
        'Des 2026',
      );
      expect(
        DateFormatter.shortMonthYear(DateTime(2026, 12, 1), localeCode: 'en'),
        'Dec 2026',
      );
    });

    test('2. Persistensi status show/hide kartu saldo tersimpan di app_settings', () async {
      final AppSecurityService service = AppSecurityService(DatabaseHelper.instance);
      expect(await service.loadHomeBalanceCardVisible(), isTrue);

      await service.saveHomeBalanceCardVisible(false);
      expect(await service.loadHomeBalanceCardVisible(), isFalse);
      final startupHidden = await service.loadStartupSettings();
      expect(startupHidden.homeBalanceCardVisible, isFalse);

      await service.saveHomeBalanceCardVisible(true);
      expect(await service.loadHomeBalanceCardVisible(), isTrue);
    });

    testWidgets(
      '3. Show/Hide kartu saldo, Header filter periode sejajar KasKita, Kartu terpadu & Swipe ganti bulan',
      (WidgetTester tester) async {
        // Uji pada layar sempit (360x800 dp) untuk memastikan zero RenderFlex overflow
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final DateTime initialMonth = DateTime(2026, 11, 1);
        final ProviderContainer container = ProviderContainer(
          overrides: <Override>[
            selectedPeriodProvider.overrideWith((Ref ref) => initialMonth),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const KasKitaApp(),
          ),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          await container.read(ledgerOverviewProvider.future);
          await container.read(transactionsProvider.future);
        });
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 250));

        // 1. Header AppBar menampilkan KasKita sejajar dengan HomeAppBarActions ('Nov 2026')
        expect(find.text('KasKita'), findsOneWidget);
        expect(find.byType(HomeAppBarActions), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('Nov 2026'),
          ),
          findsOneWidget,
        );

        // 2. Kartu saldo awalnya tampil
        expect(find.byType(UnifiedLedgerSummaryCard), findsOneWidget);
        expect(find.text('Dana Aman Siap Pakai'), findsOneWidget);
        expect(find.text('Kekayaan Bersih'), findsOneWidget);

        // Tekan tombol show/hide -> menyembunyikan seluruh kartu saldo
        await tester.tap(find.byKey(const Key('home_toggle_balance_card_btn')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 260));

        expect(container.read(homeBalanceCardVisibleProvider), isFalse);
        expect(find.byType(UnifiedLedgerSummaryCard), findsNothing);
        expect(find.text('Dana Aman Siap Pakai'), findsNothing);
        expect(find.text('Kekayaan Bersih'), findsNothing);

        // Tekan lagi -> tampil kembali
        await tester.tap(find.byKey(const Key('home_toggle_balance_card_btn')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 260));
        expect(container.read(homeBalanceCardVisibleProvider), isTrue);
        expect(find.byType(UnifiedLedgerSummaryCard), findsOneWidget);

        // 3. Verifikasi tampilan Full Flat (tanpa TactileCard) + Sticky Header
        expect(find.byType(PeriodLedgerPager), findsOneWidget);
        expect(find.byType(SliverPersistentHeader), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(UnifiedLedgerSummaryCard),
            matching: find.byType(TactileCard),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(PeriodLedgerPager),
            matching: find.byType(TactileCard),
          ),
          findsNothing,
        );
        expect(find.text('Pemasukan'), findsOneWidget);
        expect(find.text('Konsumsi Murni'), findsOneWidget);
        expect(find.text('Selisih Bersih'), findsOneWidget);

        // 3b. Pastikan selama drag horizontal pada list catatan, bagian atas (kartu saldo & sub-tab) tetap diam
        final double summaryDxBefore =
            tester.getTopLeft(find.byType(UnifiedLedgerSummaryCard)).dx;
        final double subTabDxBefore =
            tester.getTopLeft(find.byType(PeriodSubTabBar)).dx;
        final TestGesture dragGesture = await tester.startGesture(
          tester.getTopLeft(find.byKey(const Key('period_swipe_area'))) +
              const Offset(240, 80),
        );
        await dragGesture.moveBy(const Offset(-90, 0));
        await tester.pump();
        expect(
          tester.getTopLeft(find.byType(UnifiedLedgerSummaryCard)).dx,
          summaryDxBefore,
        );
        expect(
          tester.getTopLeft(find.byType(PeriodSubTabBar)).dx,
          subTabDxBefore,
        );
        await dragGesture.cancel();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 280));

        // 4. Swipe ke kiri pada list catatan -> bulan berikutnya (Des 2026)
        final Offset swipeStart =
            tester.getTopLeft(find.byKey(const Key('period_swipe_area'))) +
                const Offset(280, 80);
        await tester.flingFrom(swipeStart, const Offset(-260, 0), 900);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(container.read(selectedPeriodProvider), DateTime(2026, 12, 1));
        expect(find.text('Des 2026'), findsOneWidget);

        // 5. Swipe ke kanan pada list catatan -> kembali ke bulan sebelumnya (Nov 2026)
        await tester.flingFrom(
          tester.getTopLeft(find.byKey(const Key('period_swipe_area'))) +
              const Offset(40, 80),
          const Offset(260, 0),
          900,
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(container.read(selectedPeriodProvider), DateTime(2026, 11, 1));
        expect(find.text('Nov 2026'), findsOneWidget);

        // 6. Tombol < dan > di AppBar juga menggeser periode
        await tester.tap(find.byKey(const Key('home_prev_period_btn')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(container.read(selectedPeriodProvider), DateTime(2026, 10, 1));
        expect(find.text('Okt 2026'), findsOneWidget);

        // 7. Pindah ke sub-tab Bulanan -> AppBar menampilkan tahun & swipe menggeser tahun
        await tester.tap(find.text('Bulanan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 260));
        expect(find.text('2026'), findsOneWidget);

        await tester.flingFrom(
          tester.getTopLeft(find.byKey(const Key('period_swipe_area'))) +
              const Offset(280, 80),
          const Offset(-260, 0),
          900,
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(container.read(selectedPeriodProvider).year, 2027);
        expect(find.text('2027'), findsOneWidget);

        // 8. Pindah ke Tab Buku Hutang -> HomeAppBarActions tidak ditampilkan
        await tester.tap(find.byIcon(LucideIcons.bookUser));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(HomeAppBarActions), findsNothing);
        expect(tester.takeException(), isNull);

        // Bersihkan pohon widget dan selesaikan watchdog sqflite
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 11));
      },
    );

    testWidgets(
      '4. Berpindah sub-tab Harian -> Kalender -> Bulanan -> Harian tetap menampilkan daftar catatan tanpa error',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // Catat 1 transaksi nyata pada 13 Nov 2026 agar daftar tidak kosong
        await tester.runAsync(() async {
          final TransactionRepository trxRepo =
              TransactionRepository(DatabaseHelper.instance);
          await trxRepo.recordTransaction(
            trxType: 'EXPENSE',
            walletId: 1,
            totalWalletAmount: 25000,
            trxDate: DateTime(2026, 11, 13),
            categoryId: 1,
            note: 'Kopi Susu Gula Aren',
          );
        });

        final DateTime initialMonth = DateTime(2026, 11, 1);
        final ProviderContainer container = ProviderContainer(
          overrides: <Override>[
            selectedPeriodProvider.overrideWith((Ref ref) => initialMonth),
            selectedCalendarDayProvider
                .overrideWith((Ref ref) => DateTime(2026, 11, 13)),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const KasKitaApp(),
          ),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          await container.read(transactionsProvider.future);
        });
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 250));

        // 1. Awalnya di Harian: transaksi tampil
        expect(find.byType(DailyTransactionGroupCard), findsOneWidget);
        expect(find.text('Kopi Susu Gula Aren'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2. Tap Kalender -> TableCalendar dan transaksi tanggal terpilih tampil tanpa exception
        await tester.tap(find.text('Kalender'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.byType(CalendarLedgerView), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(CalendarLedgerView),
            matching: find.text('-25rb'),
          ),
          findsOneWidget,
        );
        expect(find.text('Kopi Susu Gula Aren'), findsOneWidget);

        // 2b. Pilih tanggal 1 (tanpa transaksi) dan pastikan kotak sel memenuhi lebar kolom (tidak menyempit)
        final Finder dayOneInCalendar = find.descendant(
          of: find.byType(CalendarLedgerView),
          matching: find.text('1'),
        ).first;
        await tester.tap(dayOneInCalendar);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          container.read(selectedLedgerSubTabProvider),
          LedgerViewSubTab.calendar,
        );
        expect(container.read(selectedPeriodProvider), DateTime(2026, 11, 1));
        expect(find.byType(CalendarLedgerView), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(CalendarLedgerView),
            matching: find.text('1'),
          ),
          findsWidgets,
        );
        final Finder selectedCellContainer = find.ancestor(
          of: dayOneInCalendar,
          matching: find.byType(Container),
        ).first;
        final Size selectedCellSize = tester.getSize(selectedCellContainer);
        expect(selectedCellSize.width, greaterThanOrEqualTo(36));

        // 2c. Ketuk kembali tanggal 13 -> transaksi 13 Nov 2026 tampil lagi di bawah kalender
        final Finder dayThirteenInCalendar = find.descendant(
          of: find.byType(CalendarLedgerView),
          matching: find.text('13'),
        ).first;
        await tester.tap(dayThirteenInCalendar);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          container.read(selectedCalendarDayProvider),
          DateTime(2026, 11, 13),
        );
        expect(find.text('Kopi Susu Gula Aren'), findsOneWidget);

        // 3. Tap Bulanan -> daftar bulan tampil tanpa exception
        await tester.tap(find.text('Bulanan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.byType(MonthlyLedgerView), findsOneWidget);
        expect(find.text('Desember 2026'), findsOneWidget);
        expect(find.text('November 2026'), findsOneWidget);

        // 3b. Tap Kalender langsung dari Bulanan -> transaksi pada sel kalender & bawah kalender tetap tampil
        await tester.tap(find.text('Kalender'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.byType(CalendarLedgerView), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(CalendarLedgerView),
            matching: find.text('-25rb'),
          ),
          findsOneWidget,
        );

        // 4. Tap Harian kembali -> daftar harian tampil kembali tanpa exception
        await tester.tap(find.text('Harian'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.byType(DailyTransactionGroupCard), findsOneWidget);
        expect(find.text('Kopi Susu Gula Aren'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 11));
      },
    );

    testWidgets(
      '5. Tombol tunggal + Speed Dial membuka opsi Manual, Scan, Suara dan menutup via scrim',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const KasKitaApp(),
          ),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          await container.read(ledgerOverviewProvider.future);
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        // Hanya ada 1 FAB (+) di kanan bawah, opsi Speed Dial belum tampil
        expect(find.byKey(const Key('primary_quick_record_fab')), findsOneWidget);
        expect(find.byKey(const Key('speed_dial_manual_btn')), findsNothing);
        expect(find.byKey(const Key('speed_dial_scan_btn')), findsNothing);
        expect(find.byKey(const Key('speed_dial_voice_btn')), findsNothing);

        // Ketuk FAB (+) -> 3 opsi muncul
        await tester.tap(find.byKey(const Key('primary_quick_record_fab')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 260));
        expect(find.text('Catat Manual'), findsOneWidget);
        expect(find.text('Scan Struk'), findsOneWidget);
        expect(find.text('Catat Suara'), findsOneWidget);

        // Ketuk scrim -> menu tertutup
        await tester.tapAt(const Offset(40, 200));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 260));
        expect(find.byKey(const Key('speed_dial_manual_btn')), findsNothing);

        // Buka lagi lalu ketuk Catat Manual -> form terbuka
        await tester.tap(find.byKey(const Key('primary_quick_record_fab')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 260));
        await tester.tap(find.byKey(const Key('speed_dial_manual_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Catat Transaksi'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 11));
      },
    );

    testWidgets(
      '6. Klik header tanggal di list catatan & tanggal kosong di Kalender membuka form sesuai tanggal terpilih',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.runAsync(() async {
          final TransactionRepository trxRepo =
              TransactionRepository(DatabaseHelper.instance);
          await trxRepo.recordTransaction(
            trxType: 'EXPENSE',
            walletId: 1,
            totalWalletAmount: 18000,
            trxDate: DateTime(2026, 11, 13),
            categoryId: 1,
            note: 'Es Teh Manis',
          );
        });

        final DateTime initialMonth = DateTime(2026, 11, 1);
        final ProviderContainer container = ProviderContainer(
          overrides: <Override>[
            selectedPeriodProvider.overrideWith((Ref ref) => initialMonth),
            selectedCalendarDayProvider
                .overrideWith((Ref ref) => DateTime(2026, 11, 13)),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const KasKitaApp(),
          ),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          await container.read(transactionsProvider.future);
        });
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 250));

        // 1. Klik header tanggal 13 Nov 2026 di list harian -> Form terbuka dengan tanggal 13 Nov 2026
        final Finder headerFinder =
            find.byKey(const Key('daily_group_header_2026-11-13'));
        expect(headerFinder, findsOneWidget);
        await tester.tap(headerFinder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Catat Transaksi'), findsOneWidget);
        expect(find.text('13 Nov 2026'), findsOneWidget);

        // Pastikan tombol Tambah deskripsi langsung terlihat di viewport tanpa perlu scroll
        final Finder addDescBtn =
            find.byKey(const Key('add_description_toggle_btn'));
        expect(addDescBtn, findsOneWidget);
        final Rect descRect = tester.getRect(addDescBtn);
        final Rect scrollRect = tester.getRect(
          find.byType(SingleChildScrollView).first,
        );
        expect(descRect.bottom, lessThanOrEqualTo(scrollRect.bottom));

        // Tutup form kembali ke Beranda
        Navigator.of(tester.element(find.text('Catat Transaksi'))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // 2. Pindah ke sub-tab Kalender -> pilih tanggal 1 (kosong) -> klik Catat Transaksi -> Form terbuka dengan 01 Nov 2026
        await tester.tap(find.text('Kalender'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final Finder dayOneInCalendar = find.descendant(
          of: find.byType(CalendarLedgerView),
          matching: find.text('1'),
        ).first;
        await tester.tap(dayOneInCalendar);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final Finder emptyRecordBtn = find.descendant(
          of: find.byType(CalendarLedgerView),
          matching: find.text('Catat Transaksi'),
        );
        await tester.ensureVisible(emptyRecordBtn);
        await tester.pump();
        expect(emptyRecordBtn, findsOneWidget);
        await tester.tap(emptyRecordBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('01 Nov 2026'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 11));
      },
    );

    testWidgets(
      'Filter bulan di header AppBar tidak terpotong di bagian bawah pada skala teks 1.0x dan 2.0x',
      (WidgetTester tester) async {
        for (final double scale in <double>[1.0, 2.0]) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: <Override>[
                selectedPeriodProvider.overrideWith(
                  (Ref ref) => DateTime(2026, 12, 1),
                ),
              ],
              child: MaterialApp(
                locale: const Locale('id'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: AppTheme.darkTheme,
                builder: (BuildContext context, Widget? child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: child!,
                ),
                home: Scaffold(
                  appBar: AppBar(
                    title: const Text('KasKita'),
                    actions: const <Widget>[HomeAppBarActions()],
                  ),
                  body: const SizedBox.shrink(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          final Rect appBarRect = tester.getRect(find.byType(AppBar));
          final Rect pillRect = tester.getRect(
            find.byKey(const Key('home_period_filter_pill')),
          );

          // Pill harus memiliki jarak aman atas & bawah (tidak menabrak border bawah AppBar 1px)
          expect(pillRect.top, greaterThanOrEqualTo(appBarRect.top + 4.0));
          expect(pillRect.bottom, lessThanOrEqualTo(appBarRect.bottom - 4.0));
        }
      },
    );
  });
}
