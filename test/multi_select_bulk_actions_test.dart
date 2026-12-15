import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/features/debts/data/debt_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/transactions/providers/transaction_selection_provider.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Multi-Select & Bulk Edit/Delete Catatan', () {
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

    test('bulkDeleteTransactions menghapus banyak catatan & rollback saldo', () async {
      final int bcaId = (await walletRepo.createWallet(
        name: 'BCA',
        type: 'BANK',
        initialBalance: 300000,
      ))
          .id;

      final int id1 = await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        totalWalletAmount: 50000,
        trxDate: DateTime(2026, 12, 10, 10, 0),
        categoryId: 1,
        note: 'Makan',
      );
      final int id2 = await trxRepo.recordTransaction(
        trxType: 'INCOME',
        walletId: bcaId,
        totalWalletAmount: 100000,
        trxDate: DateTime(2026, 12, 11, 14, 0),
        categoryId: 10,
        note: 'Bonus',
      );
      final int id3 = await trxRepo.recordTransaction(
        trxType: 'RECEIVABLE_OUT',
        walletId: 1,
        totalWalletAmount: 40000,
        trxDate: DateTime(2026, 12, 12, 9, 0),
        newContactName: 'Riko',
        note: 'Pinjamkan',
      );

      await trxRepo.bulkDeleteTransactions(<int>[id1, id2, id3]);

      final List<WalletModel> wallets = await walletRepo.getActiveWallets();
      final WalletModel cash = wallets.firstWhere((WalletModel w) => w.id == 1);
      final WalletModel bca =
          wallets.firstWhere((WalletModel w) => w.id == bcaId);
      expect(cash.currentBalance, 500000);
      expect(bca.currentBalance, 300000);

      final List<TransactionItemModel> remaining =
          await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
      expect(remaining, isEmpty);

      final List<ContactOptionModel> contacts = await trxRepo.getContacts();
      expect(contacts.first.netBalance, 0);
    });

    test('bulkDeleteTransactions membatalkan semua jika ada transaksi terkunci cicilan', () async {
      final int idExp = await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        totalWalletAmount: 25000,
        trxDate: DateTime(2026, 12, 10, 12, 0),
        categoryId: 1,
        note: 'Kopi',
      );
      final int idDebt = await trxRepo.recordTransaction(
        trxType: 'RECEIVABLE_OUT',
        walletId: 1,
        totalWalletAmount: 100000,
        trxDate: DateTime(2026, 12, 10, 13, 0),
        newContactName: 'Budi',
        note: 'Talangan',
      );

      final List<ContactOptionModel> contacts = await trxRepo.getContacts();
      final int budiId = contacts.first.id;
      await debtRepo.settleDebts(
        contactId: budiId,
        debtType: 'RECEIVABLE',
        amount: 20000,
        settlementMethod: 'CASH',
        paymentDate: DateTime(2026, 12, 11),
        walletId: 1,
      );

      await expectLater(
        () => trxRepo.bulkDeleteTransactions(<int>[idExp, idDebt]),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.transactionLockedHasInstallments,
          ),
        ),
      );

      // Pastikan idExp tidak ikut terhapus (atomic rollback)
      final List<TransactionItemModel> items =
          await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
      expect(items.any((TransactionItemModel e) => e.id == idExp), isTrue);
      expect(items.any((TransactionItemModel e) => e.id == idDebt), isTrue);
    });

    test('bulkUpdateTransactions mengubah tanggal (jam tetap), dompet, & kategori', () async {
      final int bcaId = (await walletRepo.createWallet(
        name: 'BCA',
        type: 'BANK',
        initialBalance: 200000,
      ))
          .id;

      final int id1 = await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        totalWalletAmount: 30000,
        trxDate: DateTime(2026, 12, 5, 18, 45),
        includeTime: true,
        categoryId: 1,
        note: 'Snack',
      );
      final int id2 = await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        totalWalletAmount: 70000,
        trxDate: DateTime(2026, 12, 6),
        includeTime: false,
        categoryId: 1,
        note: 'Bensin',
      );

      await trxRepo.bulkUpdateTransactions(
        transactionIds: <int>[id1, id2],
        newDate: DateTime(2026, 12, 15),
        newWalletId: bcaId,
        newCategoryId: 2,
      );

      final List<WalletModel> wallets = await walletRepo.getActiveWallets();
      final WalletModel cash = wallets.firstWhere((WalletModel w) => w.id == 1);
      final WalletModel bca =
          wallets.firstWhere((WalletModel w) => w.id == bcaId);
      expect(cash.currentBalance, 500000);
      expect(bca.currentBalance, 100000);

      final List<TransactionItemModel> items =
          await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
      final TransactionItemModel item1 =
          items.firstWhere((TransactionItemModel e) => e.id == id1);
      final TransactionItemModel item2 =
          items.firstWhere((TransactionItemModel e) => e.id == id2);

      expect(item1.trxDate, '2026-12-15 18:45');
      expect(item2.trxDate, '2026-12-15');
      expect(item1.walletId, bcaId);
      expect(item2.walletId, bcaId);
      expect(item1.categoryId, 2);
      expect(item2.categoryId, 2);
    });

    test('TransactionSelectionNotifier mengelola seleksi dan filter tipe', () {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);

      final TransactionSelectionNotifier notifier =
          container.read(transactionSelectionProvider.notifier);

      expect(container.read(transactionSelectionProvider), isEmpty);
      notifier.enterWith(10);
      expect(container.read(transactionSelectionProvider), <int>{10});
      notifier.toggle(20);
      expect(container.read(transactionSelectionProvider), <int>{10, 20});
      notifier.toggle(10);
      expect(container.read(transactionSelectionProvider), <int>{20});
      notifier.selectAll(<int>[1, 2, 3]);
      expect(container.read(transactionSelectionProvider), <int>{1, 2, 3});
      notifier.clear();
      expect(container.read(transactionSelectionProvider), isEmpty);

      const TransactionItemModel paymentItem = TransactionItemModel(
        id: 1,
        trxType: 'RECEIVABLE_SETTLE',
        totalWalletAmount: 10000,
        pureConsumptionAmount: 0,
        note: 'Pelunasan',
        trxDate: '2026-12-10',
        isPaymentTransaction: true,
      );
      const TransactionItemModel transferItem = TransactionItemModel(
        id: 2,
        trxType: 'TRANSFER',
        totalWalletAmount: 10000,
        pureConsumptionAmount: 0,
        note: 'Transfer',
        trxDate: '2026-12-10',
        walletId: 1,
        targetWalletId: 2,
      );
      const TransactionItemModel expenseItem = TransactionItemModel(
        id: 3,
        trxType: 'EXPENSE',
        totalWalletAmount: 10000,
        pureConsumptionAmount: 10000,
        note: 'Makan',
        trxDate: '2026-12-10',
        walletId: 1,
      );

      expect(TransactionSelectionNotifier.isSelectable(paymentItem), isFalse);
      expect(TransactionSelectionNotifier.isSelectable(transferItem), isTrue);
      expect(TransactionSelectionNotifier.isBulkEditable(transferItem), isFalse);
      expect(TransactionSelectionNotifier.isBulkEditable(expenseItem), isTrue);
    });
  });
}
