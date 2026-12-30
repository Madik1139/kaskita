import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/features/reports/data/monthly_statement_pdf_builder.dart';
import 'package:kaskita/features/reports/data/monthly_statement_service.dart';
import 'package:kaskita/features/reports/models/monthly_statement_model.dart';
import 'package:kaskita/features/reports/models/report_models.dart';
import 'package:kaskita/features/reports/presentation/widgets/monthly_statement_sheet.dart';
import 'package:kaskita/features/reports/providers/report_provider.dart';
import 'package:kaskita/features/settings/data/ai_config_service.dart';
import 'package:kaskita/features/settings/data/ota_update_service.dart';
import 'package:kaskita/features/settings/data/release_notes_service.dart';
import 'package:kaskita/features/settings/models/settings_models.dart';
import 'package:kaskita/features/settings/presentation/help_center_screen.dart';
import 'package:kaskita/features/settings/presentation/settings_tab_view.dart';
import 'package:kaskita/features/settings/presentation/widgets/ota_update_dialog.dart';
import 'package:kaskita/features/settings/presentation/widgets/whats_new_sheet.dart';
import 'package:kaskita/features/settings/providers/ai_config_provider.dart';
import 'package:kaskita/features/settings/providers/settings_provider.dart';
import 'package:kaskita/features/transactions/data/transaction_query_repository.dart';
import 'package:kaskita/features/wallets/presentation/widgets/welcome_tour_sheet.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FailingSaveStatementService extends MonthlyStatementService {
  const _FailingSaveStatementService(
    super.dbHelper,
    super.transactionQueryRepository,
  );

  @override
  Future<MonthlyStatementData> buildStatementDataForRange({
    required StatementPeriodType periodType,
    required DateTime startDate,
    required DateTime endDateInclusive,
    int? walletId,
    required String languageCode,
  }) async {
    return MonthlyStatementData(
      year: startDate.year,
      month: startDate.month,
      walletName: 'Semua Dompet',
      generatedAt: DateTime(2026, 12, 16, 10, 0),
      openingBalance: 100000,
      closingBalance: 100000,
      totalCashIn: 0,
      totalCashOut: 0,
      totalIncome: 0,
      totalPureExpense: 0,
      totalReceivableLent: 0,
      categoryBreakdown: const <CategoryBreakdownItem>[],
      entries: const <StatementEntryItem>[],
      periodType: periodType,
      startDate: startDate,
      endDate: endDateInclusive,
    );
  }

  @override
  Future<bool> saveStatementToDevice({
    required int year,
    required int month,
    StatementPeriodType periodType = StatementPeriodType.monthly,
    DateTime? startDate,
    DateTime? endDateInclusive,
    int? walletId,
    required StatementExportFormat format,
    required String languageCode,
  }) async {
    throw const AppException(AppErrorCode.backupRestoreFailed);
  }
}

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

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('e-Statement multi-page PDF & Annual/Custom regression', () {
    test(
      'generates multi-page PDF cleanly with 90 entries without TooManyPagesException',
      () async {
        final List<StatementEntryItem> entries = List<StatementEntryItem>.generate(
          90,
          (int i) => StatementEntryItem(
            id: i + 1,
            trxDate: '2026-12-${((i % 28) + 1).toString().padLeft(2, '0')}',
            trxType: 'EXPENSE',
            typeLabel: 'Pengeluaran',
            categoryLabel: 'Makan & Minum',
            walletLabel: 'Dompet Tunai',
            note: 'Transaksi Harian #${i + 1}',
            cashIn: 0,
            cashOut: 25000,
            pureAmount: 25000,
            runningBalance: 5000000 - ((i + 1) * 25000),
          ),
        );

        final MonthlyStatementData data = MonthlyStatementData(
          year: 2026,
          month: 12,
          walletName: 'Semua Dompet',
          generatedAt: DateTime(2026, 12, 16, 10, 30),
          openingBalance: 5000000,
          closingBalance: 2750000,
          totalCashIn: 0,
          totalCashOut: 2250000,
          totalIncome: 0,
          totalPureExpense: 2250000,
          totalReceivableLent: 0,
          categoryBreakdown: const <CategoryBreakdownItem>[
            CategoryBreakdownItem(
              categoryName: 'Makan & Minum',
              iconName: 'utensils',
              colorHex: '#C83349',
              totalAmount: 2250000,
              percentage: 100.0,
              transactionCount: 90,
            ),
          ],
          entries: entries,
        );

        final Uint8List pdfBytes = await MonthlyStatementPdfBuilder.build(
          data,
          languageCode: 'id',
        );
        expect(pdfBytes.length, greaterThan(1000));
        expect(utf8.decode(pdfBytes.sublist(0, 5)), '%PDF-');
      },
    );

    test(
      'generates Annual & Custom e-Statement PDF and CSV accurately',
      () async {
        final MonthlyStatementService service = MonthlyStatementService(
          DatabaseHelper.instance,
          TransactionQueryRepository(DatabaseHelper.instance),
        );

        final MonthlyStatementData annualData = MonthlyStatementData(
          year: 2026,
          month: 1,
          walletName: 'Semua Dompet',
          generatedAt: DateTime(2026, 12, 16, 11, 0),
          openingBalance: 1000000,
          closingBalance: 3500000,
          totalCashIn: 5000000,
          totalCashOut: 2500000,
          totalIncome: 5000000,
          totalPureExpense: 2500000,
          totalReceivableLent: 0,
          categoryBreakdown: const <CategoryBreakdownItem>[],
          entries: const <StatementEntryItem>[],
          periodType: StatementPeriodType.annual,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2026, 12, 31),
          monthlyBreakdown: List<StatementMonthlySummaryItem>.generate(
            12,
            (int idx) => StatementMonthlySummaryItem(
              month: idx + 1,
              cashIn: idx == 0 ? 5000000 : 0,
              cashOut: idx == 0 ? 2500000 : 0,
              income: idx == 0 ? 5000000 : 0,
              pureExpense: idx == 0 ? 2500000 : 0,
              transactionCount: idx == 0 ? 2 : 0,
            ),
          ),
        );

        final Uint8List annualPdf = await MonthlyStatementPdfBuilder.build(
          annualData,
          languageCode: 'id',
        );
        expect(utf8.decode(annualPdf.sublist(0, 5)), '%PDF-');

        final String annualCsv = service.buildMonthlyCsv(
          annualData,
          languageCode: 'id',
        );
        expect(annualCsv, contains('KasKita e-Statement Tahunan'));
        expect(annualCsv, contains('2026'));

        final MonthlyStatementData customData = MonthlyStatementData(
          year: 2026,
          month: 10,
          walletName: 'BCA',
          generatedAt: DateTime(2026, 12, 16, 11, 0),
          openingBalance: 500000,
          closingBalance: 500000,
          totalCashIn: 0,
          totalCashOut: 0,
          totalIncome: 0,
          totalPureExpense: 0,
          totalReceivableLent: 0,
          categoryBreakdown: const <CategoryBreakdownItem>[],
          entries: const <StatementEntryItem>[],
          periodType: StatementPeriodType.custom,
          startDate: DateTime(2026, 10, 1),
          endDate: DateTime(2026, 12, 15),
        );
        final String customCsv = service.buildMonthlyCsv(
          customData,
          languageCode: 'en',
        );
        expect(customCsv, contains('KasKita Custom e-Statement'));
        expect(customCsv, contains('2026-10-01_2026-12-15'));
      },
    );
  });

  group('MonthlyStatementSheet & Settings Sub-menus UI', () {
    testWidgets(
      'MonthlyStatementSheet switches Monthly/Annual/Custom and shows inline error banner on failure',
      (WidgetTester tester) async {
        final _FailingSaveStatementService failingService =
            _FailingSaveStatementService(
          DatabaseHelper.instance,
          TransactionQueryRepository(DatabaseHelper.instance),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              monthlyStatementServiceProvider.overrideWithValue(failingService),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(
                body: MonthlyStatementSheet(
                  initialYear: 2026,
                  initialMonth: 12,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('statement_period_monthly')), findsOneWidget);
        expect(find.byKey(const Key('statement_period_annual')), findsOneWidget);
        expect(find.byKey(const Key('statement_period_custom')), findsOneWidget);

        await tester.tap(find.byKey(const Key('statement_period_annual')));
        await tester.pumpAndSettle();
        expect(find.text('2026'), findsOneWidget);

        await tester.tap(find.byKey(const Key('statement_period_custom')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('statement_custom_range_btn')), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('statement_save_device_btn')),
        );
        await tester.tap(find.byKey(const Key('statement_save_device_btn')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('statement_inline_feedback_banner')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'SettingsTabView opens Backup, Export, Help Center, and Feedback sub-menus',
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
        await tester.pumpAndSettle();

        // Scroll to Backup & Export section
        final Finder backupTile =
            find.byKey(const Key('settings_backup_submenu_tile'));
        await tester.scrollUntilVisible(backupTile, 250);
        expect(backupTile, findsOneWidget);

        // Open Backup & Restore Sub-menu
        await tester.tap(backupTile);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('backup_zip_tile')), findsOneWidget);
        expect(find.byKey(const Key('backup_json_tile')), findsOneWidget);
        expect(find.byKey(const Key('backup_db_tile')), findsOneWidget);
        expect(find.byKey(const Key('backup_restore_tile')), findsOneWidget);
        Navigator.of(tester.element(find.byKey(const Key('backup_zip_tile'))))
            .pop();
        await tester.pumpAndSettle();

        // Open Export Center Sub-menu
        final Finder exportTile =
            find.byKey(const Key('settings_export_submenu_tile'));
        await tester.scrollUntilVisible(exportTile, 200);
        await tester.tap(exportTile);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('export_monthly_statement_tile')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('export_annual_statement_tile')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('export_custom_statement_tile')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('export_all_csv_tile')), findsOneWidget);
        Navigator.of(
          tester.element(find.byKey(const Key('export_all_csv_tile'))),
        ).pop();
        await tester.pumpAndSettle();

        // Open Help Center
        final Finder helpTile =
            find.byKey(const Key('settings_help_center_tile'));
        await tester.scrollUntilVisible(helpTile, 250);
        await tester.tap(helpTile);
        await tester.pumpAndSettle();
        expect(find.byType(HelpCenterScreen), findsOneWidget);
        expect(find.text('Dana Aman Siap Pakai'), findsOneWidget);
        Navigator.of(tester.element(find.byType(HelpCenterScreen))).pop();
        await tester.pumpAndSettle();

        // Open Feedback Sheet
        final Finder feedbackTile =
            find.byKey(const Key('settings_feedback_tile'));
        await tester.scrollUntilVisible(feedbackTile, 200);
        await tester.tap(feedbackTile);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('feedback_github_tile')), findsOneWidget);
        expect(find.byKey(const Key('feedback_email_tile')), findsOneWidget);
        expect(
          find.byKey(const Key('feedback_copy_version_btn')),
          findsOneWidget,
        );
      },
    );

    test(
      'ReleaseNotesService detects version update only after onboarding and marks version seen',
      () async {
        final Database db = await openDatabase(
          inMemoryDatabasePath,
          version: 1,
          onCreate: (Database d, int v) async {
            await d.execute(
              'CREATE TABLE app_settings (setting_key TEXT PRIMARY KEY, setting_value TEXT)',
            );
          },
        );
        DatabaseHelper.overrideForTest(db);
        addTearDown(() async => db.close());

        final ReleaseNotesService service =
            ReleaseNotesService(DatabaseHelper.instance);

        // Fresh install: onboarding not completed -> should NOT show What's New
        await db.insert(
          'app_settings',
          <String, Object?>{
            'setting_key': AppConstants.keyOnboardingPromptShown,
            'setting_value': '0',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await db.delete(
          'app_settings',
          where: 'setting_key = ?',
          whereArgs: <Object>[AppConstants.keyLastSeenAppVersion],
        );
        expect(await service.shouldShowWhatsNew(currentVersion: '1.9.1'), isFalse);

        // Existing user upgraded from 1.9.0 -> 1.9.1 -> SHOULD show What's New
        await db.insert(
          'app_settings',
          <String, Object?>{
            'setting_key': AppConstants.keyOnboardingPromptShown,
            'setting_value': '1',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await db.insert(
          'app_settings',
          <String, Object?>{
            'setting_key': AppConstants.keyLastSeenAppVersion,
            'setting_value': '1.9.0',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        expect(await service.shouldShowWhatsNew(currentVersion: '1.9.1'), isTrue);

        // After marking seen -> should NOT show again for same version
        await service.markVersionSeen(version: '1.9.1');
        expect(await service.shouldShowWhatsNew(currentVersion: '1.9.1'), isFalse);
      },
    );

    testWidgets(
      'WelcomeTourSheet advances through all 3 slides and WhatsNewSheet renders release highlights',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: WelcomeTourSheet()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lanjut'), findsOneWidget);
        await tester.tap(find.byKey(const Key('welcome_tour_next_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('welcome_tour_next_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Mulai Atur Saldo'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: WhatsNewSheet(showPreviousVersions: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final AppReleaseNoteEntry currentNote =
            ReleaseNotesService(DatabaseHelper.instance).currentReleaseNote();
        expect(find.byKey(const Key('whats_new_title')), findsOneWidget);
        expect(
          find.byKey(const Key('whats_new_open_guide_btn')),
          currentNote.hasGuide ? findsOneWidget : findsNothing,
        );
        expect(find.byKey(const Key('whats_new_got_it_btn')), findsOneWidget);
        expect(find.text('VERSI SEBELUMNYA'), findsOneWidget);
      },
    );

    test('OtaUpdateService.parseMandatoryPolicy parses force & min_version directives cleanly', () {
      final ({bool isMandatory, String? minVersion, String cleanedNotes}) forceRes =
          OtaUpdateService.parseMandatoryPolicy(
        '[FORCE_UPDATE]\nPerbaikan penting saldo.',
        '1.9.1',
      );
      expect(forceRes.isMandatory, isTrue);
      expect(forceRes.cleanedNotes, 'Perbaikan penting saldo.');

      final ({bool isMandatory, String? minVersion, String cleanedNotes}) minBelow =
          OtaUpdateService.parseMandatoryPolicy(
        'min_version: 1.9.5\nMigrasi database.',
        '1.9.1',
      );
      expect(minBelow.isMandatory, isTrue);
      expect(minBelow.minVersion, '1.9.5');
      expect(minBelow.cleanedNotes, 'Migrasi database.');

      final ({bool isMandatory, String? minVersion, String cleanedNotes}) minMet =
          OtaUpdateService.parseMandatoryPolicy(
        'min_version: 1.9.0\nFitur baru.',
        '1.9.1',
      );
      expect(minMet.isMandatory, isFalse);
      expect(minMet.cleanedNotes, 'Fitur baru.');
    });

    testWidgets(
      'OtaUpdateDialog shows Ignore for optional update and blocks dismiss for mandatory update',
      (WidgetTester tester) async {
        const OtaReleaseCheckResult optionalRelease = OtaReleaseCheckResult(
          currentVersion: '1.9.1',
          latestVersion: 'v1.9.2',
          releaseUrl: 'https://github.com/Madik1139/kaskita/releases/tag/v1.9.2',
          hasUpdate: true,
          releaseNotes: 'Peningkatan performa.',
          isMandatory: false,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: OtaUpdateDialog(
                release: optionalRelease,
                showIgnoreOption: true,
                onDownload: () async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('ota_ignore_btn')), findsOneWidget);
        expect(find.byKey(const Key('ota_download_btn')), findsOneWidget);
        expect(find.byKey(const Key('ota_mandatory_badge')), findsNothing);

        const OtaReleaseCheckResult mandatoryRelease = OtaReleaseCheckResult(
          currentVersion: '1.9.1',
          latestVersion: 'v2.0.0',
          releaseUrl: 'https://github.com/Madik1139/kaskita/releases/tag/v2.0.0',
          hasUpdate: true,
          releaseNotes: 'Perbaikan kritis.',
          isMandatory: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: OtaUpdateDialog(
                release: mandatoryRelease,
                showIgnoreOption: true,
                onDownload: () async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('ota_mandatory_badge')), findsOneWidget);
        expect(find.byKey(const Key('ota_download_btn')), findsOneWidget);
        expect(find.byKey(const Key('ota_ignore_btn')), findsNothing);
        expect(find.byKey(const Key('ota_close_btn')), findsNothing);
      },
    );
  });
}
