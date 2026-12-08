import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/core/utils/category_icon_mapper.dart';
import 'package:kaskita/core/widgets/custom_numpad.dart';
import 'package:kaskita/features/debts/data/debt_repository.dart';
import 'package:kaskita/features/settings/data/backup_db_validator.dart';
import 'package:kaskita/features/settings/data/backup_restore_service.dart';
import 'package:kaskita/features/settings/models/settings_models.dart';
import 'package:kaskita/features/transactions/data/transaction_repository.dart';
import 'package:kaskita/features/wallets/data/wallet_repository.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  Future<Database> openFreshInMemoryDb() async {
    final Database db = await databaseFactory.openDatabase(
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
    return db;
  }

  group('High Audit Fixes Regression Tests (H-01..H-17)', () {
    test('H-08: updateWallet allows editing overdraft (negative balance) wallet',
        () async {
      final Database db = await openFreshInMemoryDb();
      addTearDown(db.close);

      final WalletRepository walletRepo = WalletRepository(DatabaseHelper.instance);
      final TransactionRepository trxRepo =
          TransactionRepository(DatabaseHelper.instance);

      // Buat pengeluaran melebihi saldo 0 -> saldo menjadi -50000
      await trxRepo.recordTransaction(
        trxType: 'EXPENSE',
        walletId: 1,
        categoryId: 1,
        totalWalletAmount: 50000,
        trxDate: DateTime(2026, 12, 8),
        note: 'Overdraft test',
      );

      // Harus bisa mengganti nama & tipe dompet meski saldo negatif
      await walletRepo.updateWallet(
        id: 1,
        name: 'Dompet Tunai Utama',
        type: 'CASH',
        currentBalance: -50000,
      );

      final wallets = await walletRepo.getActiveWallets();
      expect(wallets.first.name, 'Dompet Tunai Utama');
      expect(wallets.first.currentBalance, -50000);
    });

    test('H-09: late_count recalculated deterministically on multi-installment cancel',
        () async {
      final Database db = await openFreshInMemoryDb();
      addTearDown(db.close);

      final TransactionRepository trxRepo =
          TransactionRepository(DatabaseHelper.instance);
      final DebtRepository debtRepo = DebtRepository(DatabaseHelper.instance);

      // Catat piutang Rp 100.000 dengan jatuh tempo 2026-11-10
      await trxRepo.recordTransaction(
        trxType: 'RECEIVABLE_OUT',
        walletId: 1,
        totalWalletAmount: 100000,
        trxDate: DateTime(2026, 11, 1),
        newContactName: 'Andi',
        dueDate: DateTime(2026, 11, 10),
        note: 'Pinjam Andi',
      );

      final contacts = await debtRepo.getContactsSummary();
      final int andiId = contacts.first.id;

      // Cicilan 1 (tepat waktu: 2026-11-05) Rp 40.000
      await debtRepo.settleDebts(
        contactId: andiId,
        debtType: 'RECEIVABLE',
        amount: 40000,
        settlementMethod: 'CASH',
        paymentDate: DateTime(2026, 11, 5),
        walletId: 1,
      );

      // Cicilan 2 (telat: 2026-11-15) Rp 60.000 -> PAID, late_count = 1
      await debtRepo.settleDebts(
        contactId: andiId,
        debtType: 'RECEIVABLE',
        amount: 60000,
        settlementMethod: 'CASH',
        paymentDate: DateTime(2026, 11, 15),
        walletId: 1,
      );
      var detail = await debtRepo.getContactDetail(andiId);
      expect(detail.contact.lateCount, 1);

      // Batalkan Cicilan 1 (yang tepat waktu) -> hutang kembali PARTIAL -> late_count HARUS 0
      final int onTimePaymentId = detail.paymentHistory
          .firstWhere((p) => p.amountPaid == 40000)
          .id;
      await debtRepo.cancelDebtPayment(onTimePaymentId);

      detail = await debtRepo.getContactDetail(andiId);
      expect(detail.contact.lateCount, 0);

      // Lunasi lagi sisanya telat -> late_count menjadi tepat 1 (tidak double-count jadi 2)
      await debtRepo.settleDebts(
        contactId: andiId,
        debtType: 'RECEIVABLE',
        amount: 40000,
        settlementMethod: 'CASH',
        paymentDate: DateTime(2026, 11, 20),
        walletId: 1,
      );
      detail = await debtRepo.getContactDetail(andiId);
      expect(detail.contact.lateCount, 1);
    });

    test('H-11: updateTransaction preserves debts.id and debts.created_at (FIFO)',
        () async {
      final Database db = await openFreshInMemoryDb();
      addTearDown(db.close);

      final TransactionRepository trxRepo =
          TransactionRepository(DatabaseHelper.instance);

      final int trx1 = await trxRepo.recordTransaction(
        trxType: 'RECEIVABLE_OUT',
        walletId: 1,
        totalWalletAmount: 50000,
        trxDate: DateTime(2026, 11, 1),
        newContactName: 'Siti',
        note: 'Pinjam lama typo',
      );
      final List<Map<String, Object?>> before = await db.query(
        'debts',
        where: 'source_transaction_id = ?',
        whereArgs: <Object>[trx1],
      );
      final int originalDebtId = before.first['id']! as int;
      final String originalCreatedAt = before.first['created_at']! as String;
      final int contactId = before.first['contact_id']! as int;

      await trxRepo.updateTransaction(
        transactionId: trx1,
        walletId: 1,
        totalWalletAmount: 50000,
        trxDate: DateTime(2026, 11, 1),
        contactId: contactId,
        note: 'Pinjam lama diperbaiki',
      );

      final List<Map<String, Object?>> after = await db.query(
        'debts',
        where: 'source_transaction_id = ?',
        whereArgs: <Object>[trx1],
      );
      expect(after.first['id'], originalDebtId);
      expect(after.first['created_at'], originalCreatedAt);
      expect(after.first['note'], 'Pinjam lama diperbaiki');
    });

    test('H-14 & H-15: BackupDbValidator rejects trigger/view & cleans stale temp files',
        () async {
      final Directory tempDir = await Directory.systemTemp.createTemp('kaskita_h15_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      // Buat .db dengan trigger berbahaya -> wajib ditolak
      final String evilDbPath = p.join(tempDir.path, 'evil.db');
      final Database evilDb = await databaseFactory.openDatabase(
        evilDbPath,
        options: OpenDatabaseOptions(
          version: AppConstants.dbVersion,
          onCreate: DatabaseHelper.createSchemaAndSeed,
        ),
      );
      await evilDb.execute('''
        CREATE TRIGGER evil_trigger AFTER INSERT ON wallets
        BEGIN SELECT 1; END;
      ''');
      await evilDb.close();

      await expectLater(
        BackupDbValidator.validateDbFile(File(evilDbPath)),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.backupRestoreFailed,
          ),
        ),
      );

      // Uji cleanupStaleTempFiles
      final File staleBackup = File(p.join(tempDir.path, 'kaskita_backup_old.json'));
      await staleBackup.writeAsString('{}');
      final File unrelated = File(p.join(tempDir.path, 'other_file.txt'));
      await unrelated.writeAsString('keep');

      final int deleted = await BackupRestoreService.cleanupStaleTempFiles(
        maxAge: Duration.zero,
        directoryOverride: tempDir,
      );
      expect(deleted, 1);
      expect(await staleBackup.exists(), isFalse);
      expect(await unrelated.exists(), isTrue);
    });

    test('H-17: SemVer pre-release parsing and version sync', () {
      final String pubspec = File('pubspec.yaml').readAsStringSync();
      final RegExpMatch? match =
          RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)', multiLine: true)
              .firstMatch(pubspec);
      expect(match, isNotNull);
      expect(AppConstants.appVersion, match!.group(1));
      expect(OtaReleaseCheckResult.isNewerVersion('v1.2.0-rc2', '1.2.0'), isFalse);
      expect(OtaReleaseCheckResult.isNewerVersion('v1.2.0-rc2', '1.2.1'), isFalse);
      expect(OtaReleaseCheckResult.isNewerVersion('v1.2.0', '1.2.0-rc2'), isTrue);
      expect(OtaReleaseCheckResult.isNewerVersion('v1.2.1', '1.2.0'), isTrue);
    });

    testWidgets('H-02 & H-04 & H-08: Adaptive dark colors, EN quick chips, negative numpad',
        (WidgetTester tester) async {
      int currentAmount = -50000;
      late Color darkResolved;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          themeMode: ThemeMode.dark,
          darkTheme: ThemeData.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                darkResolved = CategoryIconMapper.resolveAdaptiveColor(
                  context,
                  '#0F5247',
                );
                return StatefulBuilder(
                  builder: (BuildContext ctx, StateSetter setState) {
                    return CustomNumpad(
                      amount: currentAmount,
                      onAmountChanged: (int v) =>
                          setState(() => currentAmount = v),
                      onSubmit: () {},
                    );
                  },
                );
              },
            ),
          ),
        ),
      );

      // H-02: Dark mode adaptive color must have boosted lightness >= 0.65
      expect(HSLColor.fromColor(darkResolved).lightness, greaterThanOrEqualTo(0.65));

      // H-04: EN locale must show '+10k', not '+10rb'
      expect(find.text('+10k'), findsOneWidget);
      expect(find.text('+10rb'), findsNothing);

      // H-08: Backspace on -50000 must become -5000 (not 0!)
      await tester.tap(find.byTooltip('Backspace'));
      await tester.pump();
      expect(currentAmount, -5000);
    });
  });
}
