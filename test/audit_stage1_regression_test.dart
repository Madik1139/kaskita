import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/features/debts/data/debt_repository.dart';
import 'package:kaskita/features/debts/models/debt_models.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';
import 'package:kaskita/features/wallets/presentation/widgets/wallet_transfer_sheet.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Audit Tahap 1 Regression Tests (Integritas Keuangan & Mutasi Saldo)', () {
    late Database db;
    late WalletRepository walletRepo;
    late TransactionRepository trxRepo;
    late TransactionQueryRepository queryRepo;
    late DebtRepository debtRepo;

    setUp(() async {
      db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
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

      await walletRepo.completeOnboarding(initialCashBalance: 1000000);
    });

    tearDown(() async {
      await db.close();
    });

    test('CRITICAL-03: updateTransaction menolak TRANSFER & validasi categoryId',
        () async {
      final WalletModel bca = await walletRepo.createWallet(
        name: 'BCA',
        type: 'BANK',
        initialBalance: 500000,
      );

      await walletRepo.transferBetweenWallets(
        sourceWalletId: 1,
        targetWalletId: bca.id,
        amount: 200000,
        date: DateTime(2026, 12, 1),
      );

      final List<TransactionItemModel> trxs =
          await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
      final int transferId =
          trxs.firstWhere((TransactionItemModel t) => t.trxType == 'TRANSFER').id;

      await expectLater(
        () => trxRepo.updateTransaction(
          transactionId: transferId,
          walletId: 1,
          totalWalletAmount: 200000,
          trxDate: DateTime(2026, 12, 1),
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.transactionLockedHasInstallments,
          ),
        ),
      );

      // Pastikan saldo kedua dompet tidak berubah (800rb & 700rb)
      final List<WalletModel> wallets = await walletRepo.getActiveWallets();
      expect(wallets.firstWhere((WalletModel w) => w.id == 1).currentBalance, 800000);
      expect(
        wallets.firstWhere((WalletModel w) => w.id == bca.id).currentBalance,
        700000,
      );

      // Edit EXPENSE dengan categoryId null wajib ditolak
      final int expId = await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 50000,
        trxDate: DateTime(2026, 12, 2),
      );
      await expectLater(
        () => trxRepo.updateTransaction(
          transactionId: expId,
          walletId: 1,
          categoryId: null,
          totalWalletAmount: 50000,
          trxDate: DateTime(2026, 12, 2),
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.categoryRequired,
          ),
        ),
      );
    });

    test(
      'CRITICAL-04: archiveWallet menolak dompet bersaldo non-nol & mutasi ke dompet arsip ditolak',
      () async {
        final WalletModel gopay = await walletRepo.createWallet(
          name: 'GoPay',
          type: 'EWALLET',
          initialBalance: 250000,
        );

        // Arsipkan GoPay saat saldo masih 250rb -> wajib ditolak
        await expectLater(
          () => walletRepo.archiveWallet(gopay.id),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.cannotArchiveNonZeroWallet,
            ),
          ),
        );

        // Pindahkan seluruh saldo GoPay ke Dompet Tunai lalu arsipkan -> sukses
        await walletRepo.transferBetweenWallets(
          sourceWalletId: gopay.id,
          targetWalletId: 1,
          amount: 250000,
          date: DateTime(2026, 12, 1),
        );
        await walletRepo.archiveWallet(gopay.id);

        // Transaksi baru ke dompet yang sudah diarsipkan wajib ditolak
        await expectLater(
          () => trxRepo.recordTransaction(
            trxType: 'INCOME',
            walletId: gopay.id,
            categoryId: 7,
            totalWalletAmount: 50000,
            trxDate: DateTime(2026, 12, 2),
          ),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.walletRequired,
            ),
          ),
        );
      },
    );

    test(
      'CRITICAL-06: specificDebtId memvalidasi debtType & ITEM_TREAT resolve categoryId dinamis tanpa FK crash',
      () async {
        await trxRepo.recordTransaction(
          trxType: 'DEBT_IN',
          walletId: 1,
          totalWalletAmount: 100000,
          trxDate: DateTime(2026, 12, 1),
          note: 'Pinjam dari Budi',
          newContactName: 'Budi',
        );
        final ContactSummaryModel budi = (await debtRepo.getContactsSummary()).first;
        final ContactDetailStateModel detail =
            await debtRepo.getContactDetail(budi.id);
        final int payableId = detail.activeDebts.first.id;

        // Coba lunasi PAYABLE dengan debtType RECEIVABLE -> wajib ditolak
        await expectLater(
          () => debtRepo.settleDebts(
            contactId: budi.id,
            debtType: 'RECEIVABLE',
            amount: 50000,
            settlementMethod: 'CASH',
            walletId: 1,
            specificDebtId: payableId,
            paymentDate: DateTime(2026, 12, 2),
          ),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.overpaymentExceedsRemaining,
            ),
          ),
        );

        // ITEM_TREAT dengan categoryId tidak valid (99999) tetap aman (fallback dinamis)
        await debtRepo.settleDebts(
          contactId: budi.id,
          debtType: 'PAYABLE',
          amount: 100000,
          settlementMethod: 'ITEM_TREAT',
          specificDebtId: payableId,
          paymentDate: DateTime(2026, 12, 3),
          recordTreatAsPersonalExpense: true,
          treatExpenseCategoryId: 99999,
          note: 'Bayar dengan traktir makan',
        );

        final ContactDetailStateModel afterTreat =
            await debtRepo.getContactDetail(budi.id);
        expect(afterTreat.contact.netBalance, 0);
      },
    );

    test(
      'HIGH-01: Edit catatan/nominal INCOME tetap berhasil meski saldo dompet saat ini < nominal INCOME awal',
      () async {
        // Awal 1jt + Gaji 5jt = 6jt
        final int salaryId = await trxRepo.recordTransaction(
          trxType: 'INCOME',
          walletId: 1,
          categoryId: 7,
          totalWalletAmount: 5000000,
          trxDate: DateTime(2026, 12, 1),
          note: 'Gaji Des',
        );
        // Belanja 4,5jt -> sisa saldo 1,5jt (< 5jt)
        await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: 1,
          categoryId: 1,
          totalWalletAmount: 4500000,
          trxDate: DateTime(2026, 12, 2),
          note: 'Sewa & Kebutuhan',
        );

        // Edit catatan & kurangi sedikit nominal gaji jadi 4,8jt -> saldo akhir 1,3jt >= 0 -> SUKSES
        await trxRepo.updateTransaction(
          transactionId: salaryId,
          walletId: 1,
          categoryId: 7,
          totalWalletAmount: 4800000,
          trxDate: DateTime(2026, 12, 1),
          note: 'Gaji Desember (Revisi)',
        );
        expect(
          (await walletRepo.calculateIndicators()).totalWalletBalance,
          1300000,
        );

        // Kurangi gaji jadi 3jt -> saldo akhir -500rb < 0 -> WAJIB DITOLAK & saldo tetap 1,3jt
        await expectLater(
          () => trxRepo.updateTransaction(
            transactionId: salaryId,
            walletId: 1,
            categoryId: 7,
            totalWalletAmount: 3000000,
            trxDate: DateTime(2026, 12, 1),
            note: 'Gaji Kurang',
          ),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.insufficientWalletBalance,
            ),
          ),
        );
        expect(
          (await walletRepo.calculateIndicators()).totalWalletBalance,
          1300000,
        );
      },
    );

    testWidgets(
      'HIGH-03: Tombol Swap di WalletTransferSheet memperbarui tampilan dropdown secara reaktif',
      (WidgetTester tester) async {
        const List<WalletModel> sampleWallets = <WalletModel>[
          WalletModel(
            id: 1,
            name: 'Dompet Tunai',
            type: 'CASH',
            initialBalance: 500000,
            currentBalance: 500000,
          ),
          WalletModel(
            id: 2,
            name: 'BCA',
            type: 'BANK',
            initialBalance: 1000000,
            currentBalance: 1000000,
          ),
        ];

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              locale: Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: WalletTransferSheet(
                  wallets: sampleWallets,
                  initialSourceWalletId: 1,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final List<DropdownButtonFormField<int>> beforeSwap = tester
            .widgetList<DropdownButtonFormField<int>>(
              find.byType(DropdownButtonFormField<int>),
            )
            .toList();
        expect(beforeSwap[0].initialValue, 1);
        expect(beforeSwap[1].initialValue, 2);

        // Tekan tombol Swap (ikon arrowLeftRight di dalam IconButton)
        await tester.tap(find.widgetWithIcon(IconButton, LucideIcons.arrowLeftRight));
        await tester.pumpAndSettle();

        final List<DropdownButtonFormField<int>> afterSwap = tester
            .widgetList<DropdownButtonFormField<int>>(
              find.byType(DropdownButtonFormField<int>),
            )
            .toList();
        expect(afterSwap[0].initialValue, 2);
        expect(afterSwap[1].initialValue, 1);
      },
    );
  });
}
