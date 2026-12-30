import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/services/home_widget_sync_service.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/features/settings/data/app_security_service.dart';
import 'package:kaskita/features/settings/data/release_notes_service.dart';
import 'package:kaskita/features/settings/models/settings_models.dart';
import 'package:kaskita/features/settings/presentation/widgets/security_and_reminders_card.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database testDb;

  setUp(() async {
    testDb = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        singleInstance: false,
        version: AppConstants.dbVersion,
        onConfigure: (Database db) async {
          await db.execute('PRAGMA foreign_keys = ON;');
        },
        onCreate: DatabaseHelper.createSchemaAndSeed,
        onUpgrade: DatabaseHelper.onUpgradeDatabase,
      ),
    );
    DatabaseHelper.overrideForTest(testDb);
  });

  tearDown(() async {
    await testDb.close();
  });

  group('HomeWidgetSyncService payload & privacy', () {
    test('formats wallet & safe-to-spend balances in ID and EN', () {
      final Map<String, String> idPayload = HomeWidgetSyncService.buildPayload(
        walletBalance: 1250000,
        safeToSpend: 950000,
        appLockEnabled: false,
        languageCode: 'id',
      );
      expect(idPayload['title'], 'KASKITA • SALDO DOMPET');
      expect(idPayload['balance'], 'Rp 1.250.000');
      expect(idPayload['safeText'], 'Dana Aman: Rp 950.000');
      expect(idPayload['quickAddLabel'], '+ Catat');

      final Map<String, String> enPayload = HomeWidgetSyncService.buildPayload(
        walletBalance: 500000,
        safeToSpend: 500000,
        appLockEnabled: false,
        languageCode: 'en',
      );
      expect(enPayload['title'], 'KASKITA • WALLET BALANCE');
      expect(enPayload['safeText'], 'Safe Funds: Rp 500.000');
      expect(enPayload['quickAddLabel'], '+ Record');
    });

    test('redacts raw balance when PIN lock is enabled', () {
      final Map<String, String> locked = HomeWidgetSyncService.buildPayload(
        walletBalance: 9999999,
        safeToSpend: 9999999,
        appLockEnabled: true,
        languageCode: 'id',
      );
      expect(locked['balance'], 'Terkunci (PIN)');
      expect(locked['safeText'], isNot(contains('9.999.999')));
    });
  });

  group('Quick Notification Shortcut & Release Notes v1.11.0', () {
    test('persists quickShortcutEnabled in app_settings', () async {
      final AppSecurityService service =
          AppSecurityService(DatabaseHelper.instance);
      final AppSecurityConfigModel initial = await service.getSecurityConfig();
      expect(initial.quickShortcutEnabled, isFalse);

      await service.saveQuickShortcutEnabled(true);
      final AppSecurityConfigModel updated = await service.getSecurityConfig();
      expect(updated.quickShortcutEnabled, isTrue);
    });

    testWidgets('SecurityAndRemindersCard displays Quick Shortcut toggle',
        (WidgetTester tester) async {
      const AppSecurityConfigModel config = AppSecurityConfigModel(
        appLockEnabled: false,
        hasPinConfigured: false,
        dueRemindersEnabled: true,
        quickShortcutEnabled: true,
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: SecurityAndRemindersCard(
                  config: config,
                  isBusy: false,
                  langCode: 'id',
                  runWithFeedback: (_, Future<void> Function() action) =>
                      action(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('quick_shortcut_notification_switch')),
        findsOneWidget,
      );
      expect(find.text('Pintasan Notifikasi Cepat'), findsOneWidget);
    });

    test('ReleaseNotesService includes current appVersion release notes', () {
      final ReleaseNotesService notes =
          ReleaseNotesService(DatabaseHelper.instance);
      final AppReleaseNoteEntry current = notes.currentReleaseNote();
      expect(current.version, AppConstants.appVersion);
      expect(current.highlightsFor('id').length, greaterThanOrEqualTo(4));
      expect(current.highlightsFor('en').length, greaterThanOrEqualTo(4));
    });
  });
}
