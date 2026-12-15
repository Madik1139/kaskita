import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/transactions/presentation/widgets/split_expense_section.dart';
import 'package:kaskita/features/transactions/presentation/widgets/transaction_form_sheet.dart';
import 'package:kaskita/features/transactions/presentation/widgets/transaction_note_field.dart';
import 'package:kaskita/features/transactions/providers/transaction_provider.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/features/wallets/models/category_model.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';
import 'package:kaskita/features/wallets/providers/category_provider.dart';
import 'package:kaskita/features/wallets/providers/wallet_provider.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kaskita/core/constants/app_constants.dart';

class _FakeWalletsNotifier extends WalletsNotifier {
  @override
  Future<WalletsState> build() async => const WalletsState(
        wallets: <WalletModel>[
          WalletModel(
            id: 1,
            name: 'Dompet Tunai',
            type: 'CASH',
            initialBalance: 500000,
            currentBalance: 500000,
            isArchived: false,
            createdAt: '2026-12-01',
          ),
        ],
        indicators: FinancialIndicatorsModel(
          totalWalletBalance: 500000,
          displayedWalletBalance: 500000,
          activeReceivables: 0,
          activePayables: 0,
        ),
        isOnboardingCompleted: true,
      );
}

class _FakeCategoriesNotifier extends CategoriesNotifier {
  @override
  Future<List<CategoryModel>> build() async => const <CategoryModel>[
        CategoryModel(
          id: 1,
          name: 'Makan & Minum',
          type: 'EXPENSE',
          iconName: 'utensils',
          colorHex: '#C83349',
          isDefault: true,
        ),
        CategoryModel(
          id: 2,
          name: 'Transport & BBM',
          type: 'EXPENSE',
          iconName: 'car',
          colorHex: '#1D4ED8',
          isDefault: true,
        ),
      ];
}

class _FakeTransactionsNotifier extends TransactionsNotifier {
  @override
  Future<TransactionsPeriodState> build() async => TransactionsPeriodState(
        activePeriod: DateTime(2026, 12, 1),
        monthTransactions: const <TransactionItemModel>[],
        dailyGroups: const <DailyTransactionGroupModel>[],
        yearlySummaries: const <MonthlySummaryModel>[],
        contacts: const <ContactOptionModel>[],
        monthTotalIncome: 0,
        monthTotalPureExpense: 0,
      );
}

Widget _wrapWithApp(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('id'),
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const <Locale>[Locale('id'), Locale('en')],
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Note Suggestions Repository (SQLite)', () {
    late Database db;
    late WalletRepository walletRepo;
    late TransactionRepository trxRepo;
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
        ),
      );
      DatabaseHelper.overrideForTest(db);
      walletRepo = WalletRepository(DatabaseHelper.instance);
      trxRepo = TransactionRepository(DatabaseHelper.instance);
      queryRepo = TransactionQueryRepository(DatabaseHelper.instance);
      await walletRepo.completeOnboarding(initialCashBalance: 1000000);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'getNoteSuggestions memprioritaskan kategori terpilih, urut frekuensi & terbaru, serta fallback jika kosong',
      () async {
        await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: 1,
          categoryId: 1,
          totalWalletAmount: 25000,
          trxDate: DateTime(2026, 12, 1),
          note: '  nasi padang  ',
        );
        await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: 1,
          categoryId: 1,
          totalWalletAmount: 18000,
          trxDate: DateTime(2026, 12, 2),
          note: 'Kopi Susu',
        );
        await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: 1,
          categoryId: 1,
          totalWalletAmount: 26000,
          trxDate: DateTime(2026, 12, 3),
          note: 'Nasi Padang',
        );
        await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: 1,
          categoryId: 1,
          totalWalletAmount: 10000,
          trxDate: DateTime(2026, 12, 4),
          note: '   ',
        );

        final List<String> cat1Notes = await queryRepo.getNoteSuggestions(
          trxType: 'EXPENSE',
          categoryId: 1,
        );
        expect(cat1Notes, <String>['Nasi Padang', 'Kopi Susu']);

        final List<String> cat2Fallback = await queryRepo.getNoteSuggestions(
          trxType: 'EXPENSE',
          categoryId: 2,
        );
        expect(cat2Fallback, <String>['Nasi Padang', 'Kopi Susu']);

        final List<String> incomeFallback = await queryRepo.getNoteSuggestions(
          trxType: 'INCOME',
          categoryId: 7,
        );
        expect(incomeFallback, <String>['Nasi Padang', 'Kopi Susu']);
      },
    );
  });

  group('Note Autocomplete Widget & Form Flow', () {
    testWidgets(
      'TransactionNoteField menampilkan dropdown vertikal saat fokus, memfilter saat diketik, dan mengisi saat diklik',
      (WidgetTester tester) async {
        final TextEditingController controller = TextEditingController();
        final FocusNode focusNode = FocusNode();
        String? selectedValue;

        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          _wrapWithApp(
            Padding(
              padding: const EdgeInsets.all(16),
              child: TransactionNoteField(
                controller: controller,
                focusNode: focusNode,
                suggestions: const <String>[
                  'Nasi Padang',
                  'Kopi Susu',
                  'Beli Nasi Goreng',
                ],
                onSelectSuggestion: (String value) {
                  selectedValue = value;
                  focusNode.unfocus();
                },
              ),
            ),
          ),
        );

        expect(find.text('Nasi Padang'), findsNothing);

        // Fokus tanpa mengetik -> dropdown BELUM muncul
        focusNode.requestFocus();
        await tester.pumpAndSettle();
        expect(find.text('Nasi Padang'), findsNothing);
        expect(find.text('Kopi Susu'), findsNothing);

        // Ketik "nasi" -> hanya yang sesuai dengan ketikan yang muncul
        await tester.enterText(find.byType(TextField), 'nasi');
        await tester.pumpAndSettle();
        expect(find.text('Nasi Padang'), findsOneWidget);
        expect(find.text('Beli Nasi Goreng'), findsOneWidget);
        expect(find.text('Kopi Susu'), findsNothing);

        await tester.tap(find.text('Nasi Padang'));
        await tester.pumpAndSettle();
        expect(controller.text, 'Nasi Padang');
        expect(selectedValue, 'Nasi Padang');
        expect(focusNode.hasFocus, isFalse);
      },
    );

    testWidgets(
      'TransactionFormSheet tidak memaksa fokus Catatan setelah memilih kategori, menampilkan rekomendasi saat Catatan diketik, dan langsung siap Simpan',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              walletsProvider.overrideWith(_FakeWalletsNotifier.new),
              categoriesProvider.overrideWith(_FakeCategoriesNotifier.new),
              transactionsProvider.overrideWith(_FakeTransactionsNotifier.new),
              transactionNoteSuggestionsProvider.overrideWith(
                (Ref ref, NoteSuggestionQuery query) async =>
                    query.categoryId == 1
                        ? const <String>['Sarapan Bubur Ayam', 'Nasi Padang']
                        : const <String>['Isi Pertamax'],
              ),
            ],
            child: const MaterialApp(
              locale: Locale('id'),
              localizationsDelegates: <LocalizationsDelegate<dynamic>>[
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: <Locale>[Locale('id'), Locale('en')],
              home: TransactionFormSheet(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Default dompet & kategori sudah valid -> tombol langsung berlabel Simpan (bukan Lanjut)
        expect(find.text('Simpan'), findsWidgets);
        expect(find.text('Lanjut'), findsNothing);

        // Buka panel Kategori dengan mengetuk field Kategori
        await tester.tap(find.text('KATEGORI'));
        await tester.pumpAndSettle();

        // Pilih kategori "Makan & Minum" dari grid panel bawah
        await tester.tap(find.text('Makan & Minum').last);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        // Kolom Catatan TIDAK dipaksa fokus agar keyboard OS tidak memicu layout shift / loop
        final TextField noteFieldBeforeTap = tester.widget<TextField>(
          find.byType(TextField).first,
        );
        expect(noteFieldBeforeTap.focusNode?.hasFocus, isFalse);
        expect(find.text('Sarapan Bubur Ayam'), findsNothing);

        // Saat pengguna mengetuk kolom Catatan & mengetik "sar", rekomendasi muncul
        await tester.ensureVisible(find.byType(TextField).first);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(TextField).first);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'sar');
        await tester.pumpAndSettle();
        expect(find.text('Sarapan Bubur Ayam'), findsOneWidget);
        expect(find.text('Nasi Padang'), findsNothing);

        // Klik rekomendasi -> teks terisi otomatis dan fokus ditutup
        await tester.ensureVisible(find.text('Sarapan Bubur Ayam'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sarapan Bubur Ayam'));
        await tester.pumpAndSettle();

        final TextField noteField = tester.widget<TextField>(
          find.byType(TextField).first,
        );
        expect(noteField.controller?.text, 'Sarapan Bubur Ayam');
        expect(noteField.focusNode?.hasFocus, isFalse);
      },
    );

    testWidgets(
      'SplitExpenseSection menggunakan dropdown kontak tanpa chip di atasnya dan memiliki opsi Tambah Kontak',
      (WidgetTester tester) async {
        int? selectedId;
        String selectedName = '';
        int? addContactIndex;

        await tester.pumpWidget(
          _wrapWithApp(
            Padding(
              padding: const EdgeInsets.all(16),
              child: SplitExpenseSection(
                enabled: true,
                onToggle: (_) {},
                totalWalletAmount: 60000,
                splitShares: <SplitShareItemModel>[
                  SplitShareItemModel(
                    contactId: selectedId,
                    contactName: selectedName,
                    amount: 30000,
                  ),
                ],
                activeSplitIndex: null,
                onSelectSplitAmountInput: (_) {},
                onSelectSplitContact: (_, int? id, String name) {
                  selectedId = id;
                  selectedName = name;
                },
                onAddSplitRow: () {},
                onRemoveSplitRow: (_) {},
                onSplitEqualWithMe: () {},
                onSplitEqualFriendsOnly: () {},
                contacts: const <ContactOptionModel>[
                  ContactOptionModel(
                    id: 1,
                    name: 'Riko',
                    netBalance: 0,
                    trustBadge: 'GOOD',
                  ),
                  ContactOptionModel(
                    id: 2,
                    name: 'Budi',
                    netBalance: 0,
                    trustBadge: 'GOOD',
                  ),
                ],
                onAddContactForIndex: (int idx) => addContactIndex = idx,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tidak ada ChoiceChip kontak di atas field
        expect(find.byType(ChoiceChip), findsNothing);
        expect(find.byType(DropdownButton<int>), findsOneWidget);

        // Buka dropdown -> pilih Riko
        await tester.tap(find.byType(DropdownButton<int>));
        await tester.pumpAndSettle();
        expect(find.text('Riko').last, findsOneWidget);
        expect(find.text('Tambah Kontak Teman').last, findsOneWidget);

        await tester.tap(find.text('Riko').last);
        await tester.pumpAndSettle();
        expect(selectedId, 1);
        expect(selectedName, 'Riko');

        // Buka dropdown -> pilih Tambah Kontak Teman
        await tester.tap(find.byType(DropdownButton<int>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tambah Kontak Teman').last);
        await tester.pumpAndSettle();
        expect(addContactIndex, 0);
      },
    );
  });
}
