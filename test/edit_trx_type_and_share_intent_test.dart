import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/core/providers/share_intent_provider.dart';
import 'package:kaskita/features/debts/data/debt_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Edit Tipe Catatan & Penerima Share Gambar', () {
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
      'updateTransaction mendukung ubah tipe EXPENSE -> RECEIVABLE_OUT -> INCOME secara atomik',
      () async {
        final DateTime now = DateTime(2026, 12, 15, 10, 30);
        final int trxId = await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: 1,
          totalWalletAmount: 100000,
          trxDate: now,
          categoryId: 1,
          note: 'Makan Siang',
        );

        FinancialIndicatorsModel indicators =
            await walletRepo.calculateIndicators();
        expect(indicators.totalWalletBalance, 400000);

        // Ubah ke Piutang (RECEIVABLE_OUT) -> saldo tetap 400.000, pureConsumption = 0, debts terbuat
        await trxRepo.updateTransaction(
          transactionId: trxId,
          trxType: 'RECEIVABLE_OUT',
          walletId: 1,
          totalWalletAmount: 100000,
          trxDate: now,
          newContactName: 'Riko',
          note: 'Talangan Riko',
        );

        indicators = await walletRepo.calculateIndicators();
        expect(indicators.totalWalletBalance, 400000);
        final List<Map<String, Object?>> debtsAfterReceivable = await db.query(
          'debts',
          where: 'source_transaction_id = ?',
          whereArgs: <Object>[trxId],
        );
        expect(debtsAfterReceivable.length, 1);
        expect(debtsAfterReceivable.first['debt_type'], 'RECEIVABLE');

        // Ubah ke Pemasukan (INCOME) -> saldo 500.000 + 100.000 = 600.000, debts terhapus
        final List<TransactionItemModel> items =
            await queryRepo.getTransactionsByMonth(year: 2026, month: 12);
        final TransactionItemModel edited =
            items.firstWhere((TransactionItemModel t) => t.id == trxId);
        expect(edited.trxType, 'RECEIVABLE_OUT');
        expect(edited.pureConsumptionAmount, 0);

        await trxRepo.updateTransaction(
          transactionId: trxId,
          trxType: 'INCOME',
          walletId: 1,
          totalWalletAmount: 100000,
          trxDate: now,
          categoryId: 6,
          note: 'Bonus',
        );

        indicators = await walletRepo.calculateIndicators();
        expect(indicators.totalWalletBalance, 600000);
        final List<Map<String, Object?>> debtsAfterIncome = await db.query(
          'debts',
          where: 'source_transaction_id = ?',
          whereArgs: <Object>[trxId],
        );
        expect(debtsAfterIncome, isEmpty);
      },
    );

    test(
      'updateTransaction tetap mengunci perubahan tipe jika hutang sudah punya cicilan',
      () async {
        final DateTime now = DateTime(2026, 12, 15, 11, 0);
        final int trxId = await trxRepo.recordTransaction(
          trxType: 'RECEIVABLE_OUT',
          walletId: 1,
          totalWalletAmount: 200000,
          trxDate: now,
          newContactName: 'Budi',
          note: 'Pinjam Tunai',
        );

        final List<Map<String, Object?>> contacts = await db.query(
          'contacts',
          where: 'name = ?',
          whereArgs: <Object>['Budi'],
          limit: 1,
        );
        final int contactId = contacts.first['id'] as int;

        await debtRepo.settleDebts(
          contactId: contactId,
          debtType: 'RECEIVABLE',
          amount: 50000,
          settlementMethod: 'CASH',
          paymentDate: now,
          walletId: 1,
        );

        expect(
          () => trxRepo.updateTransaction(
            transactionId: trxId,
            trxType: 'EXPENSE',
            walletId: 1,
            totalWalletAmount: 200000,
            trxDate: now,
            categoryId: 1,
            note: 'Ubah ke Pengeluaran',
          ),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.transactionLockedHasInstallments,
            ),
          ),
        );
      },
    );

    test(
      'ShareIntentService mengambil pending image saat startup dan menerima onSharedImage',
      () async {
        const MethodChannel channel =
            MethodChannel('id.kaskita.app/share_intent');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
          if (call.method == 'consumePendingSharedImage') {
            return '/tmp/shared_cold_start.jpg';
          }
          return null;
        });

        final List<String> received = <String>[];
        await ShareIntentService.initialize(received.add);
        expect(received, <String>['/tmp/shared_cold_start.jpg']);

        final ByteData message = const StandardMethodCodec().encodeMethodCall(
          const MethodCall('onSharedImage', '/tmp/shared_warm_start.png'),
        );
        await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
          'id.kaskita.app/share_intent',
          message,
          (ByteData? _) {},
        );
        expect(received, <String>[
          '/tmp/shared_cold_start.jpg',
          '/tmp/shared_warm_start.png',
        ]);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      },
    );
  });
}
