import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/widgets/overdraft_confirm_dialog.dart';
import 'package:kaskita/features/debts/data/debt_repository.dart';
import 'package:kaskita/features/debts/models/debt_models.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kaskita/core/constants/app_constants.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Overdraft / Negative Wallet Balance', () {
    late Database db;
    late WalletRepository walletRepo;
    late TransactionRepository trxRepo;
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
      debtRepo = DebtRepository(DatabaseHelper.instance);
      // Saldo awal dompet tunai = 0
      await walletRepo.completeOnboarding(initialCashBalance: 0);
    });

    tearDown(() async {
      await db.close();
    });

    test('EXPENSE dan RECEIVABLE_OUT bisa dicatat saat saldo dompet 0', () async {
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 50000,
        trxDate: DateTime(2026, 12, 7),
        note: 'Makan Siang',
      );

      await trxRepo.recordTransaction(
        trxType: 'RECEIVABLE_OUT',
        walletId: 1,
        totalWalletAmount: 30000,
        trxDate: DateTime(2026, 12, 7),
        newContactName: 'Budi',
        note: 'Pinjam Budi',
      );

      final FinancialIndicatorsModel ind =
          await walletRepo.calculateIndicators();
      expect(ind.totalWalletBalance, -80000);
      expect(ind.activeReceivables, 30000);
      // Kekayaan bersih = -80.000 + 30.000 = -50.000 (konsumsi murni)
      expect(ind.netWorth, -50000);
    });

    test('TRANSFER dan PAYABLE_SETTLE bisa dicatat saat saldo dompet 0', () async {
      final WalletModel bankWallet = await walletRepo.createWallet(
        name: 'BCA',
        type: 'BANK',
        initialBalance: 0,
      );
      final int bankId = bankWallet.id;

      await walletRepo.transferBetweenWallets(
        sourceWalletId: 1,
        targetWalletId: bankId,
        amount: 100000,
        date: DateTime(2026, 12, 7),
      );

      final List<WalletModel> wallets = await walletRepo.getActiveWallets();
      final WalletModel cash = wallets.firstWhere((WalletModel w) => w.id == 1);
      final WalletModel bank =
          wallets.firstWhere((WalletModel w) => w.id == bankId);
      expect(cash.currentBalance, -100000);
      expect(bank.currentBalance, 100000);

      // Catat hutang 75rb ke bankId, lalu bayar dari cash (saldo -100rb -> -175rb)
      final ContactSummaryModel contact =
          await debtRepo.createContact(name: 'Riko');
      await trxRepo.recordTransaction(
        trxType: 'DEBT_IN',
        walletId: bankId,
        totalWalletAmount: 75000,
        trxDate: DateTime(2026, 12, 7),
        contactId: contact.id,
      );
      await debtRepo.settleDebts(
        contactId: contact.id,
        debtType: 'PAYABLE',
        amount: 75000,
        settlementMethod: 'CASH',
        paymentDate: DateTime(2026, 12, 7),
        walletId: 1,
      );

      final List<WalletModel> updated = await walletRepo.getActiveWallets();
      expect(
        updated.firstWhere((WalletModel w) => w.id == 1).currentBalance,
        -175000,
      );
    });

    testWidgets(
      'showOverdraftConfirmDialog menampilkan saldo saat ini, perkiraan minus, dan tombol aksi',
      (WidgetTester tester) async {
        bool? dialogResult;
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (BuildContext context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    dialogResult = await showOverdraftConfirmDialog(
                      context,
                      impacts: const <OverdraftWalletImpact>[
                        OverdraftWalletImpact(
                          walletName: 'Dompet Tunai',
                          currentBalance: 0,
                          projectedBalance: -50000,
                        ),
                      ],
                    );
                  },
                  child: const Text('Trigger'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Trigger'));
        await tester.pumpAndSettle();

        expect(find.text('Saldo Dompet Akan Minus'), findsOneWidget);
        expect(find.text('Dompet Tunai'), findsOneWidget);
        expect(find.text('-Rp 50.000'), findsOneWidget);

        await tester.tap(find.text('Tetap Simpan'));
        await tester.pumpAndSettle();

        expect(dialogResult, isTrue);
      },
    );
  });
}
