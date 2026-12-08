import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/data/ledger_overview_repository.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/core/models/ledger_summary_model.dart';
import 'package:kaskita/features/debts/data/debt_repository.dart';
import 'package:kaskita/features/debts/models/debt_models.dart';
import 'package:kaskita/features/reports/data/report_repository.dart';
import 'package:kaskita/features/reports/models/report_models.dart';
import 'package:kaskita/features/settings/data/app_security_service.dart';
import 'package:kaskita/features/settings/data/notification_reminder_service.dart';
import 'package:kaskita/features/settings/data/ota_update_service.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/wallets/data/category_repository.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/features/wallets/models/category_model.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kaskita/core/constants/app_constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Audit Tahap 3 Regression Tests (Logika Pendukung, Notifikasi, Laporan & OTA)', () {
    late Database db;
    late WalletRepository walletRepo;
    late CategoryRepository categoryRepo;
    late TransactionRepository trxRepo;
    late DebtRepository debtRepo;
    late ReportRepository reportRepo;
    late LedgerOverviewRepository overviewRepo;
    late NotificationReminderService reminderService;
    late AppSecurityService securityService;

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
      categoryRepo = CategoryRepository(DatabaseHelper.instance);
      trxRepo = TransactionRepository(DatabaseHelper.instance);
      debtRepo = DebtRepository(DatabaseHelper.instance);
      reportRepo = ReportRepository(DatabaseHelper.instance);
      overviewRepo = LedgerOverviewRepository(DatabaseHelper.instance);
      reminderService = NotificationReminderService(DatabaseHelper.instance);
      securityService = AppSecurityService(DatabaseHelper.instance);

      await walletRepo.completeOnboarding(initialCashBalance: 1000000);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'HIGH-02: late_count hanya bertambah saat PAID (bukan tiap cicilan), konsisten di Auto-Netting, & trust_badge SQLite tersinkron',
      () async {
        // Buat piutang jatuh tempo 10 hari lalu -> trust_badge di SQLite harus langsung WARNING
        final DateTime tenDaysAgo =
            DateTime.now().subtract(const Duration(days: 10));
        await trxRepo.recordTransaction(
          trxType: 'RECEIVABLE_OUT',
          walletId: 1,
          totalWalletAmount: 100000,
          trxDate: tenDaysAgo.subtract(const Duration(days: 5)),
          dueDate: tenDaysAgo,
          note: 'Pinjam Budi',
          newContactName: 'Budi',
        );

        final List<ContactOptionModel> rawContacts = await trxRepo.getContacts();
        expect(rawContacts.first.trustBadge, 'WARNING');
        final int budiId = rawContacts.first.id;

        // Cicil 3 kali secara parsial melewati jatuh tempo (30rb, 30rb, 40rb)
        await debtRepo.settleDebts(
          contactId: budiId,
          debtType: 'RECEIVABLE',
          amount: 30000,
          settlementMethod: 'CASH',
          walletId: 1,
          paymentDate: DateTime.now(),
        );
        expect((await debtRepo.getContactDetail(budiId)).contact.lateCount, 0);

        await debtRepo.settleDebts(
          contactId: budiId,
          debtType: 'RECEIVABLE',
          amount: 30000,
          settlementMethod: 'CASH',
          walletId: 1,
          paymentDate: DateTime.now(),
        );
        expect((await debtRepo.getContactDetail(budiId)).contact.lateCount, 0);

        // Cicilan ke-3 melunasi (PAID) -> late_count bertambah tepat +1 (bukan +3!)
        await debtRepo.settleDebts(
          contactId: budiId,
          debtType: 'RECEIVABLE',
          amount: 40000,
          settlementMethod: 'CASH',
          walletId: 1,
          paymentDate: DateTime.now(),
        );
        final ContactDetailStateModel afterPaid =
            await debtRepo.getContactDetail(budiId);
        expect(afterPaid.contact.lateCount, 1);
        // Karena sudah tidak ada piutang overdue & late_count <= 2 -> trust_badge di SQLite kembali GOOD
        expect((await trxRepo.getContacts()).first.trustBadge, 'GOOD');

        // Batalkan cicilan pelunasan terakhir -> late_count kembali 0
        final int lastPayId = afterPaid.paymentHistory.first.id;
        await debtRepo.cancelDebtPayment(lastPayId);
        expect((await debtRepo.getContactDetail(budiId)).contact.lateCount, 0);

        // Lunasi sisa 40rb lewat AUTO_NETTING -> late_count bertambah +1 secara konsisten
        await debtRepo.recordDebtWithAutoNetting(
          contactId: budiId,
          newDebtType: 'PAYABLE',
          amount: 40000,
          date: DateTime.now(),
        );
        expect((await debtRepo.getContactDetail(budiId)).contact.lateCount, 1);
      },
    );

    test(
      'HIGH-04: NotificationReminderService.syncIfEnabled menghormati toggle pengingat & menjadwalkan H-1/Hari-H',
      () async {
        final DateTime futureDue = DateTime.now().add(const Duration(days: 5));
        await trxRepo.recordTransaction(
          trxType: 'RECEIVABLE_OUT',
          walletId: 1,
          totalWalletAmount: 50000,
          trxDate: DateTime.now(),
          dueDate: futureDue,
          newContactName: 'Riko',
        );

        // Saat aktif: 2 jadwal (H-1 & Hari-H)
        await securityService.setDueRemindersEnabled(true);
        final int scheduled =
            await reminderService.syncIfEnabled(languageCode: 'id');
        expect(scheduled, 2);

        // Saat dimatikan: tidak menjadwalkan (0) & membatalkan pengingat
        await securityService.setDueRemindersEnabled(false);
        final int afterOff =
            await reminderService.syncIfEnabled(languageCode: 'id');
        expect(afterOff, 0);
      },
    );

    test(
      'HIGH-05: safeToSpend tetap konsisten memakai totalWalletBalance - activePayables saat filter 1 dompet',
      () async {
        // Dompet Tunai: 100rb (edit dari 1jt), BCA: 5jt, Hutang aktif: 500rb
        await walletRepo.updateWallet(
          id: 1,
          name: 'Dompet Tunai',
          type: 'CASH',
          currentBalance: 100000,
        );
        await walletRepo.createWallet(
          name: 'BCA',
          type: 'BANK',
          initialBalance: 5000000,
        );
        await trxRepo.recordTransaction(
          trxType: 'DEBT_IN',
          walletId: 2,
          totalWalletAmount: 500000,
          trxDate: DateTime(2026, 12, 1),
          newContactName: 'Andi',
        );

        // Total dompet = 100rb + 5,5jt = 5,6jt; Hutang = 500rb -> D_aman = 5,1jt
        final FinancialIndicatorsModel filtered =
            await walletRepo.calculateIndicators(selectedWalletId: 1);
        expect(filtered.displayedWalletBalance, 100000);
        expect(filtered.safeToSpend, 5100000);
        expect(filtered.netWorth, 5100000);

        final LedgerOverviewState overview =
            await overviewRepo.fetchOverview(selectedWalletId: 1);
        expect(overview.walletBalance, 100000);
        expect(overview.safeToSpend, 5100000);
        expect(overview.netWorth, 5100000);
      },
    );

    test(
      'MEDIUM-02: ReportRepository tidak menduplikasi baris Lainnya setelah kategori kustom dihapus',
      () async {
        final CategoryModel customCat = await categoryRepo.createCustomCategory(
          name: 'Kopi Spesial',
          type: 'EXPENSE',
        );
        final List<CategoryModel> expCats =
            await categoryRepo.getCategoriesByType('EXPENSE');
        final CategoryModel lainnyaCat = expCats.firstWhere(
          (CategoryModel c) => c.name == 'Lainnya',
        );

        await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: 1,
          categoryId: lainnyaCat.id,
          totalWalletAmount: 20000,
          trxDate: DateTime(2026, 12, 5),
        );
        await trxRepo.recordTransaction(
          trxType: 'EXPENSE',
          walletId: 1,
          categoryId: customCat.id,
          totalWalletAmount: 30000,
          trxDate: DateTime(2026, 12, 6),
        );

        // Hapus kategori kustom -> transaksi lama menjadi category_id = NULL
        await categoryRepo.deleteCustomCategory(customCat.id);

        final List<CategoryBreakdownItem> breakdown =
            await reportRepo.getCategoryBreakdown(year: 2026, month: 12);
        expect(breakdown.length, 1);
        expect(breakdown.first.categoryName, 'Lainnya');
        expect(breakdown.first.totalAmount, 50000);
        expect(breakdown.first.percentage, closeTo(100.0, 0.01));
      },
    );

    test(
      'MEDIUM-03: OtaUpdateService hanya mengizinkan URL rilis HTTPS GitHub resmi',
      () async {
        expect(
          OtaUpdateService.isTrustedReleaseUrl(
            'https://github.com/Madik1139/kaskita/releases/tag/v1.2.0',
          ),
          isTrue,
        );
        expect(
          OtaUpdateService.isTrustedReleaseUrl(
            'https://objects.githubusercontent.com/github-production-release-asset/app.apk',
          ),
          isTrue,
        );
        expect(
          OtaUpdateService.isTrustedReleaseUrl(
            'http://github.com/Madik1139/kaskita/releases',
          ),
          isFalse,
        );
        expect(
          OtaUpdateService.isTrustedReleaseUrl(
            'https://evil.example.com/kaskita.apk',
          ),
          isFalse,
        );

        const OtaUpdateService ota = OtaUpdateService();
        await expectLater(
          () => ota.openReleaseUrl('https://evil.example.com/kaskita.apk'),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.code,
              'code',
              AppErrorCode.otaCheckFailed,
            ),
          ),
        );
      },
    );
  });
}
