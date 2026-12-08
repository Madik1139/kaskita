import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/core/utils/app_motion.dart';
import 'package:kaskita/features/settings/data/backup_restore_service.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/transactions/presentation/widgets/daily_transaction_group_card.dart';
import 'package:kaskita/features/transactions/presentation/widgets/transaction_note_field.dart';
import 'package:kaskita/features/transactions/providers/transaction_provider.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('SQLite v5 Migration, Description Persistence & Backup Compatibility', () {
    late Database db;
    late TransactionRepository trxRepo;
    late TransactionQueryRepository queryRepo;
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
          onUpgrade: DatabaseHelper.onUpgradeDatabase,
        ),
      );
      DatabaseHelper.overrideForTest(db);
      trxRepo = TransactionRepository(DatabaseHelper.instance);
      queryRepo = TransactionQueryRepository(DatabaseHelper.instance);
      backupService = BackupRestoreService(DatabaseHelper.instance);
    });

    tearDown(() async {
      await db.close();
    });

    test('Migrasi v4 -> v5 menambahkan kolom description secara idempotent', () async {
      final Database v4Db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 4,
          singleInstance: false,
          onCreate: (Database d, int version) async {
            await d.execute('''
              CREATE TABLE transactions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                wallet_id INTEGER,
                target_wallet_id INTEGER,
                category_id INTEGER,
                trx_type TEXT NOT NULL,
                total_wallet_amount INTEGER NOT NULL DEFAULT 0,
                pure_consumption_amount INTEGER NOT NULL DEFAULT 0,
                note TEXT,
                receipt_image_path TEXT,
                trx_date TEXT NOT NULL,
                created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
              );
            ''');
            await d.insert('transactions', <String, Object?>{
              'trx_type': 'EXPENSE',
              'total_wallet_amount': 25000,
              'pure_consumption_amount': 25000,
              'note': 'Makan Siang Lama',
              'trx_date': '2026-12-01',
            });
          },
        ),
      );
      addTearDown(v4Db.close);

      await DatabaseHelper.onUpgradeDatabase(v4Db, 4, 5);
      // Panggil ulang untuk memastikan idempotensi
      await DatabaseHelper.onUpgradeDatabase(v4Db, 4, 5);

      final List<Map<String, Object?>> cols =
          await v4Db.rawQuery('PRAGMA table_info(transactions);');
      expect(
        cols.any((Map<String, Object?> c) => c['name'] == 'description'),
        isTrue,
      );

      final List<Map<String, Object?>> rows = await v4Db.query('transactions');
      expect(rows.length, 1);
      expect(rows.first['note'], 'Makan Siang Lama');
      expect(rows.first['description'], isNull);
    });

    test(
      'Simpan, baca (termasuk categoryColor), ubah, hapus deskripsi & ekspor CSV',
      () async {
        await db.update(
          'wallets',
          <String, Object?>{'current_balance': 500000, 'initial_balance': 500000},
          where: 'id = 1',
        );

        final int trxId = await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: 1,
          categoryId: 1,
          totalWalletAmount: 45000,
          trxDate: DateTime(2026, 12, 8),
          note: 'Servis Motor',
          description: 'Ganti oli mesin + cek rem depan di bengkel Pak Budi',
        );

        List<TransactionItemModel> items = await queryRepo.getTransactionsByMonth(
          year: 2026,
          month: 12,
        );
        expect(items.length, 1);
        expect(items.first.id, trxId);
        expect(items.first.note, 'Servis Motor');
        expect(items.first.hasDescription, isTrue);
        expect(
          items.first.description,
          'Ganti oli mesin + cek rem depan di bengkel Pak Budi',
        );
        expect(items.first.categoryIcon, 'utensils');
        expect(items.first.categoryColor, '#C83349');

        // Verifikasi ekspor CSV menyertakan kolom Deskripsi
        final String csvId =
            await backupService.buildTransactionsCsv(languageCode: 'id');
        expect(csvId, contains('Deskripsi'));
        expect(csvId, contains('Ganti oli mesin'));

        // Edit deskripsi menjadi kosong -> tersimpan sebagai null
        await trxRepo.updateTransaction(
          transactionId: trxId,
          walletId: 1,
          categoryId: 1,
          totalWalletAmount: 45000,
          trxDate: DateTime(2026, 12, 8),
          note: 'Servis Motor',
          description: '   ',
        );

        items = await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
        expect(items.first.hasDescription, isFalse);
        expect(items.first.description, isNull);
      },
    );

    test('Restore JSON backup v4 tanpa kolom description tetap sukses', () async {
      final String rawJson = await backupService.buildJsonBackupString();
      final Map<String, dynamic> parsed =
          jsonDecode(rawJson) as Map<String, dynamic>;
      parsed['schema_version'] = 4;
      final List<dynamic> trxList =
          (parsed['tables'] as Map<String, dynamic>)['transactions']
              as List<dynamic>;
      trxList.add(<String, dynamic>{
        'id': 1,
        'wallet_id': 1,
        'target_wallet_id': null,
        'category_id': 1,
        'trx_type': 'EXPENSE',
        'total_wallet_amount': 20000,
        'pure_consumption_amount': 20000,
        'note': 'Backup Lama v4',
        'receipt_image_path': null,
        'trx_date': '2026-12-05',
      });

      await backupService.restoreFromJsonString(jsonEncode(parsed));
      final List<TransactionItemModel> items =
          await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
      expect(items.length, 1);
      expect(items.first.note, 'Backup Lama v4');
      expect(items.first.hasDescription, isFalse);
    });

    test(
      'Normalisasi trx_date ber-timestamp pada groupTransactionsByDay & groupForDate kalender',
      () {
        final List<DailyTransactionGroupModel> groups =
            TransactionQueryRepository.groupTransactionsByDay(
          const <TransactionItemModel>[
            TransactionItemModel(
              id: 10,
              trxType: 'EXPENSE',
              totalWalletAmount: 35000,
              pureConsumptionAmount: 35000,
              note: 'Makan Siang',
              trxDate: '2026-12-08T14:25:00',
            ),
          ],
        );
        expect(groups.length, 1);
        expect(groups.first.isoDate, '2026-12-08');

        final TransactionsPeriodState periodState = TransactionsPeriodState(
          activePeriod: DateTime(2026, 12, 1),
          monthTransactions: groups.first.items,
          dailyGroups: groups,
          yearlySummaries: const <MonthlySummaryModel>[],
          contacts: const <ContactOptionModel>[],
          monthTotalIncome: 0,
          monthTotalPureExpense: 35000,
        );
        expect(
          periodState.groupForDate(DateTime.utc(2026, 12, 8))?.items.first.note,
          'Makan Siang',
        );
      },
    );
  });

  group('UI Tests: Ikon Kategori, Deskripsi Terlipat, & AppMotion', () {
    testWidgets(
      'DailyTransactionGroupCard menampilkan ikon kategori & indikator deskripsi tanpa overflow di layar sempit',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final DailyTransactionGroupModel group = DailyTransactionGroupModel(
          date: DateTime(2026, 12, 8),
          isoDate: '2026-12-08',
          totalIncome: 0,
          totalPureExpense: 75000,
          items: const <TransactionItemModel>[
            TransactionItemModel(
              id: 1,
              trxType: 'EXPENSE',
              totalWalletAmount: 45000,
              pureConsumptionAmount: 45000,
              note: 'Nasi Padang Komplit',
              description: 'Beli untuk makan siang bersama keluarga',
              trxDate: '2026-12-08',
              walletId: 1,
              walletName: 'Dompet Tunai',
              categoryId: 1,
              categoryName: 'Makan & Minum',
              categoryIcon: 'utensils',
              categoryColor: '#C83349',
            ),
            TransactionItemModel(
              id: 2,
              trxType: 'EXPENSE',
              totalWalletAmount: 30000,
              pureConsumptionAmount: 30000,
              note: 'Isi Pertamax',
              trxDate: '2026-12-08',
              walletId: 1,
              walletName: 'Dompet Tunai',
              categoryId: 2,
              categoryName: 'Transport & BBM',
              categoryIcon: 'car',
              categoryColor: '#D97706',
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MediaQuery(
                  data: const MediaQueryData(
                    size: Size(320, 640),
                    textScaler: TextScaler.linear(1.25),
                  ),
                  child: SingleChildScrollView(
                    child: DailyTransactionGroupCard(group: group),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(LucideIcons.utensils), findsOneWidget);
        expect(find.byIcon(LucideIcons.car), findsOneWidget);
        expect(find.byIcon(LucideIcons.alignLeft), findsOneWidget);
        expect(find.byIcon(LucideIcons.plus), findsNothing);
        expect(find.text('Nasi Padang Komplit'), findsOneWidget);
        expect(find.text('Isi Pertamax'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'TransactionDescriptionField default terlipat dan meluas mulus saat diketuk',
      (WidgetTester tester) async {
        final TextEditingController controller = TextEditingController();
        final FocusNode focusNode = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: TransactionDescriptionField(
                  controller: controller,
                  focusNode: focusNode,
                ),
              ),
            ),
          ),
        );

        expect(find.byKey(const Key('add_description_toggle_btn')), findsOneWidget);
        expect(find.byKey(const Key('transaction_description_input')), findsNothing);

        await tester.tap(find.byKey(const Key('add_description_toggle_btn')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('transaction_description_input')),
          findsOneWidget,
        );
        await tester.enterText(
          find.byKey(const Key('transaction_description_input')),
          'Detail tambahan',
        );
        expect(controller.text, 'Detail tambahan');
      },
    );

    testWidgets(
      'AppMotion.showSmoothDialog & showSmoothBottomSheet terbuka dan tertutup mulus',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (BuildContext context) => Scaffold(
                body: Column(
                  children: <Widget>[
                    ElevatedButton(
                      onPressed: () => AppMotion.showSmoothDialog<void>(
                        context: context,
                        builder: (BuildContext ctx) => AlertDialog(
                          title: const Text('Dialog Smooth'),
                          actions: <Widget>[
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      ),
                      child: const Text('Buka Dialog'),
                    ),
                    ElevatedButton(
                      onPressed: () => AppMotion.showSmoothBottomSheet<void>(
                        context: context,
                        builder: (BuildContext ctx) => const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('Sheet Smooth'),
                        ),
                      ),
                      child: const Text('Buka Sheet'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Dialog'));
        await tester.pumpAndSettle();
        expect(find.text('Dialog Smooth'), findsOneWidget);

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.text('Dialog Smooth'), findsNothing);

        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();
        expect(find.text('Sheet Smooth'), findsOneWidget);
      },
    );
  });
}
