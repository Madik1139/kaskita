import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/data/ledger_overview_repository.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/providers/app_preferences_provider.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/core/widgets/status_badge.dart';
import 'package:kaskita/features/settings/data/ai_config_service.dart';
import 'package:kaskita/features/settings/data/app_security_service.dart';
import 'package:kaskita/features/settings/data/backup_restore_service.dart';
import 'package:kaskita/features/settings/models/settings_models.dart';
import 'package:kaskita/features/settings/presentation/settings_tab_view.dart';
import 'package:kaskita/features/settings/providers/ai_config_provider.dart';
import 'package:kaskita/features/settings/providers/settings_provider.dart';
import 'package:kaskita/features/transactions/data/recurring_repository.dart';
import 'package:kaskita/features/transactions/data/template_repository.dart';
import 'package:kaskita/features/transactions/models/recurring_transaction_model.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/transactions/models/transaction_template_model.dart';
import 'package:kaskita/features/transactions/presentation/widgets/daily_transaction_group_card.dart';
import 'package:kaskita/features/transactions/presentation/widgets/transaction_form_sheet.dart';
import 'package:kaskita/features/wallets/data/category_repository.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/features/wallets/models/category_model.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';
import 'package:kaskita/features/wallets/presentation/widgets/wallet_management_sheet.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _StubSettingsNotifier extends SettingsNotifier {
  @override
  Future<AppSecurityConfigModel> build() async => const AppSecurityConfigModel(
        appLockEnabled: false,
        hasPinConfigured: false,
        dueRemindersEnabled: false,
        dailyReminderEnabled: false,
        dailyReminderMiddayEnabled: false,
        dailyReminderEveningEnabled: false,
      );
}

class _StubAiConfigService extends AiConfigService {
  _StubAiConfigService(super.dbHelper);

  @override
  Future<AiConfigModel> loadConfig() async => const AiConfigModel(
        enabled: false,
        hasApiKey: false,
        maskedApiKey: '',
        model: 'gemini-2.5-flash',
      );
}

Future<void> _settleFfi(WidgetTester tester, {int rounds = 12}) async {
  for (int i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
}

Future<void> _drainSqfliteTimers(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 11));
  await tester.pump();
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

  group('SQLite v6 -> v7 migration & Backup/Restore compatibility', () {
    test('upgrades a v6 database to v7 without losing data', () async {
      final Database v6Db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          singleInstance: false,
          version: 6,
          onConfigure: (Database db) async {
            await db.execute('PRAGMA foreign_keys = ON;');
          },
          onCreate: (Database db, int version) async {
            await db.execute('''
              CREATE TABLE wallets (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                type TEXT NOT NULL,
                initial_balance INTEGER NOT NULL DEFAULT 0,
                current_balance INTEGER NOT NULL DEFAULT 0,
                is_archived INTEGER NOT NULL DEFAULT 0,
                created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
              );
            ''');
            await db.execute('''
              CREATE TABLE categories (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                type TEXT NOT NULL,
                icon_name TEXT NOT NULL,
                color_hex TEXT NOT NULL,
                is_default INTEGER NOT NULL DEFAULT 0
              );
            ''');
            await db.execute('''
              CREATE TABLE contacts (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL UNIQUE
              );
            ''');
            await db.insert('wallets', <String, Object?>{
              'name': 'Dompet Lama',
              'type': 'CASH',
              'initial_balance': 50000,
              'current_balance': 50000,
            });
            await db.insert('categories', <String, Object?>{
              'name': 'Makan & Minum',
              'type': 'EXPENSE',
              'icon_name': 'utensils',
              'color_hex': '#C83349',
              'is_default': 1,
            });
          },
        ),
      );

      await DatabaseHelper.onUpgradeDatabase(v6Db, 6, 7);

      final List<Map<String, Object?>> wallets = await v6Db.query('wallets');
      expect(wallets.length, 1);
      expect(wallets.first['exclude_from_total'], 0);

      final List<Map<String, Object?>> cats = await v6Db.query('categories');
      expect(cats.length, 1);
      expect(cats.first['sort_order'], cats.first['id']);

      final int tplId = await v6Db.insert(
        'transaction_templates',
        <String, Object?>{
          'title': 'Kopi Pagi',
          'trx_type': 'EXPENSE',
          'amount': 20000,
        },
      );
      expect(tplId, greaterThan(0));
      await v6Db.close();
    });

    test('JSON backup & restore preserves v7 fields and templates', () async {
      final WalletRepository walletRepo =
          WalletRepository(DatabaseHelper.instance);
      final CategoryRepository catRepo =
          CategoryRepository(DatabaseHelper.instance);
      final TemplateRepository tplRepo =
          TemplateRepository(DatabaseHelper.instance);
      final BackupRestoreService backup =
          BackupRestoreService(DatabaseHelper.instance);

      final WalletModel emergency = await walletRepo.createWallet(
        name: 'Dana Darurat',
        type: 'BANK',
        initialBalance: 1000000,
        excludeFromTotal: true,
      );
      final List<CategoryModel> expCats =
          await catRepo.getCategoriesByType('EXPENSE');
      await catRepo.updateCategory(
        id: expCats.first.id,
        name: 'Kuliner',
        iconName: 'coffee',
        colorHex: '#1D4ED8',
      );
      await catRepo.reorderCategories(
        <int>[expCats.last.id, ...expCats.take(expCats.length - 1).map((CategoryModel c) => c.id)],
      );
      await tplRepo.create(
        title: 'Kopi Pagi',
        trxType: 'EXPENSE',
        walletId: emergency.id,
        categoryId: expCats.first.id,
        amount: 25000,
        note: 'Kopi susu',
      );

      final String jsonBackup = await backup.buildJsonBackupString();
      await DatabaseHelper.instance.resetAllData();
      expect((await tplRepo.getAll()).isEmpty, isTrue);

      await backup.restoreFromJsonString(jsonBackup);

      final List<WalletModel> restoredWallets =
          await walletRepo.getActiveWallets();
      final WalletModel restoredEmergency = restoredWallets
          .firstWhere((WalletModel w) => w.name == 'Dana Darurat');
      expect(restoredEmergency.excludeFromTotal, isTrue);

      final List<CategoryModel> restoredCats =
          await catRepo.getCategoriesByType('EXPENSE');
      expect(restoredCats.first.id, expCats.last.id);
      expect(
        restoredCats.any(
          (CategoryModel c) =>
              c.name == 'Kuliner' &&
              c.iconName == 'coffee' &&
              c.colorHex == '#1D4ED8',
        ),
        isTrue,
      );

      final List<TransactionTemplateModel> restoredTemplates =
          await tplRepo.getAll();
      expect(restoredTemplates.length, 1);
      expect(restoredTemplates.first.title, 'Kopi Pagi');
      expect(restoredTemplates.first.amount, 25000);
    });
  });

  group('Category Pro: Edit Icon/Color/Name & Reorder', () {
    test('updates default category and persists custom sort order', () async {
      final CategoryRepository repo =
          CategoryRepository(DatabaseHelper.instance);
      final List<CategoryModel> before =
          await repo.getCategoriesByType('EXPENSE');
      expect(before.length, greaterThanOrEqualTo(3));

      await repo.updateCategory(
        id: before[0].id,
        name: 'Makan Siang',
        iconName: 'fuel',
        colorHex: '#0284C7',
      );

      final List<int> newOrder = <int>[
        before[2].id,
        before[0].id,
        before[1].id,
        ...before.skip(3).map((CategoryModel c) => c.id),
      ];
      await repo.reorderCategories(newOrder);

      final List<CategoryModel> after =
          await repo.getCategoriesByType('EXPENSE');
      expect(after[0].id, before[2].id);
      expect(after[1].id, before[0].id);
      expect(after[1].name, 'Makan Siang');
      expect(after[1].iconName, 'fuel');
      expect(after[1].colorHex, '#0284C7');
    });
  });

  group('Wallet Pro: Exclude From Total, Unarchive, & Grouping UI', () {
    test('excluded wallet does not affect total balance, safeToSpend, or netWorth',
        () async {
      final WalletRepository walletRepo =
          WalletRepository(DatabaseHelper.instance);
      final LedgerOverviewRepository overviewRepo =
          LedgerOverviewRepository(DatabaseHelper.instance);

      await walletRepo.completeOnboarding(initialCashBalance: 200000);
      final WalletModel savings = await walletRepo.createWallet(
        name: 'Tabungan Terkunci',
        type: 'BANK',
        initialBalance: 5000000,
        excludeFromTotal: true,
      );

      final FinancialIndicatorsModel allIndicators =
          await walletRepo.calculateIndicators();
      expect(allIndicators.totalWalletBalance, 200000);
      expect(allIndicators.displayedWalletBalance, 200000);
      expect(allIndicators.safeToSpend, 200000);
      expect(allIndicators.netWorth, 200000);

      // Saat dompet yang dikecualikan dipilih secara spesifik, saldonya tetap ditampilkan.
      final FinancialIndicatorsModel selectedIndicators =
          await walletRepo.calculateIndicators(selectedWalletId: savings.id);
      expect(selectedIndicators.displayedWalletBalance, 5000000);
      expect(selectedIndicators.totalWalletBalance, 200000);

      final overview = await overviewRepo.fetchOverview();
      expect(overview.walletBalance, 200000);
      expect(overview.netWorth, 200000);
    });

    test('archives and unarchives wallet cleanly', () async {
      final WalletRepository walletRepo =
          WalletRepository(DatabaseHelper.instance);
      final WalletModel bca = await walletRepo.createWallet(
        name: 'BCA',
        type: 'BANK',
        initialBalance: 0,
      );

      await walletRepo.archiveWallet(bca.id);
      expect(
        (await walletRepo.getActiveWallets()).any((WalletModel w) => w.id == bca.id),
        isFalse,
      );
      expect(
        (await walletRepo.getArchivedWallets()).any((WalletModel w) => w.id == bca.id),
        isTrue,
      );

      await walletRepo.unarchiveWallet(bca.id);
      expect(
        (await walletRepo.getActiveWallets()).any((WalletModel w) => w.id == bca.id),
        isTrue,
      );
      expect((await walletRepo.getArchivedWallets()).isEmpty, isTrue);
    });

    testWidgets('WalletManagementSheet groups wallets & restores archived wallet',
        (WidgetTester tester) async {
      final WalletRepository walletRepo =
          WalletRepository(DatabaseHelper.instance);
      late WalletModel bca;
      await tester.runAsync(() async {
        bca = await walletRepo.createWallet(
          name: 'BCA Cadangan',
          type: 'BANK',
          initialBalance: 0,
        );
        await walletRepo.archiveWallet(bca.id);
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: WalletManagementSheet()),
          ),
        ),
      );
      await _settleFfi(tester);

      expect(find.byKey(const Key('archived_wallets_toggle')), findsOneWidget);
      await tester.tap(find.byKey(const Key('archived_wallets_toggle')));
      await tester.pumpAndSettle();

      expect(find.text('BCA Cadangan'), findsOneWidget);
      await tester.tap(find.byKey(Key('restore_wallet_btn_${bca.id}')));
      await _settleFfi(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('archived_wallets_toggle')), findsNothing);
      expect(find.text('BCA Cadangan'), findsOneWidget);
      await _drainSqfliteTimers(tester);
    });
  });

  group('Preferences, Settings Cleanup, Weekend Badges, & Form Enhancements', () {
    test('persists defaultHomeSubTab and calendarStartDay on startup', () async {
      final AppSecurityService service =
          AppSecurityService(DatabaseHelper.instance);
      await service.saveDefaultHomeSubTab('calendar');
      await service.saveCalendarStartDay('sunday');

      final startup = await service.loadStartupSettings();
      expect(startup.defaultHomeSubTab, 'calendar');
      expect(startup.calendarStartDay, 'sunday');
    });

    testWidgets('SettingsTabView hides Reset Data and shows new Home/Calendar prefs',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            settingsProvider.overrideWith(_StubSettingsNotifier.new),
            aiConfigServiceProvider.overrideWithValue(
              _StubAiConfigService(DatabaseHelper.instance),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: SettingsTabView()),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pref_home_tab_calendar')), findsOneWidget);
      expect(find.byKey(const Key('pref_cal_start_sunday')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_whats_new_tile')),
        250,
      );
      await tester.pumpAndSettle();

      // Menu Reset Data harus sudah tidak ada di layar Pengaturan.
      expect(find.text('Reset Data'), findsNothing);
      expect(find.text('Reset Semua Data'), findsNothing);
    });

    testWidgets('DailyTransactionGroupCard color-codes Saturday and Sunday badges',
        (WidgetTester tester) async {
      final DailyTransactionGroupModel satGroup = DailyTransactionGroupModel(
        isoDate: '2026-12-05',
        date: DateTime(2026, 12, 5), // Saturday
        items: const <TransactionItemModel>[],
        totalIncome: 0,
        totalPureExpense: 10000,
      );
      final DailyTransactionGroupModel sunGroup = DailyTransactionGroupModel(
        isoDate: '2026-12-06',
        date: DateTime(2026, 12, 6), // Sunday
        items: const <TransactionItemModel>[],
        totalIncome: 0,
        totalPureExpense: 15000,
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Column(
                children: <Widget>[
                  DailyTransactionGroupCard(group: satGroup),
                  DailyTransactionGroupCard(group: sunGroup),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final List<StatusBadge> badges = tester
          .widgetList<StatusBadge>(find.byType(StatusBadge))
          .toList();
      expect(badges.length, 2);
      expect(badges[0].variant, BadgeVariant.mutation);
      expect(badges[1].variant, BadgeVariant.negative);
    });

    testWidgets(
      'TransactionFormSheet supports Save & Continue and Make Recurring toggle',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2200);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              settingsProvider.overrideWith(_StubSettingsNotifier.new),
              calendarStartDayProvider
                  .overrideWith((Ref ref) => CalendarStartDay.monday),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const TransactionFormSheet(),
            ),
          ),
        );
        await _settleFfi(tester);

        // Tap +10rb quick chip
        await tester.tap(find.text('+10rb'));
        await tester.pumpAndSettle();

        // Toggle Berulang Bulanan
        await tester.tap(find.byKey(const Key('trx_form_make_recurring_btn')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('trx_form_recurring_banner')),
          findsOneWidget,
        );

        // Tap Simpan & Lanjut -> form tetap terbuka, nominal kembali ke 0
        await tester.tap(
          find.byKey(const Key('trx_form_save_and_continue_btn')),
        );
        await _settleFfi(tester, rounds: 18);
        await tester.pumpAndSettle();

        expect(find.byType(TransactionFormSheet), findsOneWidget);
        expect(find.byKey(const Key('trx_form_recurring_banner')), findsNothing);

        late List<RecurringTransactionModel> recurrings;
        await tester.runAsync(() async {
          recurrings =
              await RecurringRepository(DatabaseHelper.instance).getAll();
        });
        expect(recurrings.length, 1);
        expect(recurrings.first.amount, 10000);
        expect(
          recurrings.first.lastRecordedYm,
          RecurringTransactionModel.formatYm(DateTime.now()),
        );
        await _drainSqfliteTimers(tester);
      },
    );
  });
}
