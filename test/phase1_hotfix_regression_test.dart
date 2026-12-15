import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/widgets/custom_numpad.dart';
import 'package:kaskita/features/debts/models/debt_models.dart';
import 'package:kaskita/features/settings/data/app_security_service.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/transactions/providers/transaction_selection_provider.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Fase 1 Hotfix Regressions', () {
    test('C3: Overdue PAYABLE is flagged overdue without penalizing friend Trust Badge', () {
      final DateTime refDate = DateTime(2026, 12, 15);
      final ContactSummaryModel payableOverdue = ContactSummaryModel.fromJoinedMap(
        <String, Object?>{
          'id': 1,
          'name': 'Rina',
          'phone_note': '',
          'net_balance': -50000,
          'trust_badge': 'GOOD',
          'late_count': 0,
          'open_debts_count': 1,
          'total_debts_count': 1,
          'earliest_due_date': '2026-12-10',
          'earliest_receivable_due_date': null,
        },
        referenceDate: refDate,
      );

      expect(payableOverdue.isOverdue, isTrue);
      expect(payableOverdue.maxOverdueDays, 5);
      expect(payableOverdue.trustBadge, 'GOOD');

      final ContactSummaryModel receivableOverdue = ContactSummaryModel.fromJoinedMap(
        <String, Object?>{
          'id': 2,
          'name': 'Budi',
          'phone_note': '',
          'net_balance': 50000,
          'trust_badge': 'GOOD',
          'late_count': 0,
          'open_debts_count': 1,
          'total_debts_count': 2,
          'earliest_due_date': '2026-12-10',
          'earliest_receivable_due_date': '2026-12-10',
        },
        referenceDate: refDate,
      );

      expect(receivableOverdue.isOverdue, isTrue);
      expect(receivableOverdue.trustBadge, 'LATE');
      expect(receivableOverdue.totalDebtsCount, 2);
    });

    test('C5: Locked transactions with installments are excluded from bulk selection & edit', () {
      const TransactionItemModel lockedExpense = TransactionItemModel(
        id: 10,
        walletId: 1,
        walletName: 'Dompet Tunai',
        trxType: 'EXPENSE',
        totalWalletAmount: 100000,
        pureConsumptionAmount: 50000,
        note: 'Makan',
        trxDate: '2026-12-15',
        hasInstallments: true,
      );
      const TransactionItemModel normalExpense = TransactionItemModel(
        id: 11,
        walletId: 1,
        walletName: 'Dompet Tunai',
        trxType: 'EXPENSE',
        totalWalletAmount: 50000,
        pureConsumptionAmount: 50000,
        note: 'Kopi',
        trxDate: '2026-12-15',
        hasInstallments: false,
      );

      expect(TransactionSelectionNotifier.isSelectable(lockedExpense), isFalse);
      expect(TransactionSelectionNotifier.isBulkEditable(lockedExpense), isFalse);
      expect(TransactionSelectionNotifier.isSelectable(normalExpense), isTrue);
      expect(TransactionSelectionNotifier.isBulkEditable(normalExpense), isTrue);
    });

    testWidgets('C6: CustomNumpad allowNegative toggles sign and preserves negative value in calculator', (WidgetTester tester) async {
      int currentAmount = -50000;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) => CustomNumpad(
                amount: currentAmount,
                allowNegative: true,
                onAmountChanged: (int val) => setState(() => currentAmount = val),
                onSubmit: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open calculator on -50000 -> should preserve magnitude 50.000 (not reset to 0)
      await tester.tap(find.byKey(const ValueKey<String>('numpad_open_calculator_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('50.000'), findsWidgets);

      // Apply without changing -> stays -50000
      await tester.tap(find.byKey(const ValueKey<String>('calc_apply_btn')));
      await tester.pumpAndSettle();
      expect(currentAmount, -50000);

      // Toggle sign via +/- chip -> becomes +50000
      await tester.tap(find.text('+/-'));
      await tester.pumpAndSettle();
      expect(currentAmount, 50000);
    });

    test('PIN Auto-Lock Grace Period persists valid values and defaults safely', () async {
      final Database db = await openDatabase(
        inMemoryDatabasePath,
        version: AppConstants.dbVersion,
        onCreate: DatabaseHelper.createSchemaAndSeed,
      );
      addTearDown(db.close);
      DatabaseHelper.overrideForTest(db);

      final AppSecurityService service = AppSecurityService(
        DatabaseHelper.instance,
        allowSqliteFallbackForTest: true,
      );

      final initialConfig = await service.getSecurityConfig();
      expect(
        initialConfig.autoLockGraceSeconds,
        AppConstants.defaultAppLockGraceSeconds,
      );

      await service.saveAutoLockGraceSeconds(60);
      expect((await service.getSecurityConfig()).autoLockGraceSeconds, 60);

      await service.saveAutoLockGraceSeconds(0);
      expect((await service.getSecurityConfig()).autoLockGraceSeconds, 0);

      // Invalid value falls back to default (30s)
      await service.saveAutoLockGraceSeconds(999);
      expect(
        (await service.getSecurityConfig()).autoLockGraceSeconds,
        AppConstants.defaultAppLockGraceSeconds,
      );
    });
  });
}
