import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/core/widgets/export_destination_sheet.dart';
import 'package:kaskita/features/reports/presentation/widgets/monthly_statement_sheet.dart';
import 'package:kaskita/features/settings/data/ai_config_service.dart';
import 'package:kaskita/features/settings/data/ota_update_service.dart';
import 'package:kaskita/features/settings/models/settings_models.dart';
import 'package:kaskita/features/settings/presentation/widgets/ai_settings_card.dart';
import 'package:kaskita/features/settings/providers/ai_config_provider.dart';
import 'package:kaskita/features/transactions/data/gemini_transaction_ai_service.dart';
import 'package:kaskita/features/transactions/data/receipt_ocr_service.dart';
import 'package:kaskita/features/transactions/models/smart_input_result.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/transactions/presentation/widgets/receipt_scan_sheet.dart';
import 'package:kaskita/features/transactions/providers/smart_input_provider.dart';
import 'package:kaskita/features/wallets/models/category_model.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeAiConfigService extends AiConfigService {
  _FakeAiConfigService(super.dbHelper, this._fakeKey);

  final String? _fakeKey;

  @override
  Future<String?> getApiKey() async => _fakeKey;

  @override
  Future<AiConfigModel> loadConfig() async => AiConfigModel(
        enabled: _fakeKey != null,
        hasApiKey: _fakeKey != null,
        maskedApiKey: AiConfigService.maskApiKey(_fakeKey),
        model: AppConstants.defaultGeminiModel,
      );
}

class _FailingGeminiAiService extends GeminiTransactionAiService {
  const _FailingGeminiAiService(this._error);

  final Object _error;

  @override
  Future<SmartInputResult> parseReceiptImage({
    required String apiKey,
    required String model,
    required String imagePath,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required List<ContactOptionModel> contacts,
    required DateTime referenceDate,
    bool savePhoto = false,
    String languageCode = 'id',
  }) async {
    throw _error;
  }
}

class _EmptyOcrService extends ReceiptOcrService {
  @override
  Future<String> recognizeTextFromFile(String imagePath) async => '';
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('OtaUpdateService.selectBestApkDownloadUrl', () {
    const List<Map<String, Object?>> splitAssets = <Map<String, Object?>>[
      <String, Object?>{
        'name': 'kaskita-arm64-v8a.apk',
        'browser_download_url':
            'https://github.com/Madik1139/kaskita/releases/download/v1.9.1/kaskita-arm64-v8a.apk',
      },
      <String, Object?>{
        'name': 'kaskita-armeabi-v7a.apk',
        'browser_download_url':
            'https://github.com/Madik1139/kaskita/releases/download/v1.9.1/kaskita-armeabi-v7a.apk',
      },
      <String, Object?>{
        'name': 'Panduan_Pengguna_KasKita.pdf',
        'browser_download_url':
            'https://github.com/Madik1139/kaskita/releases/download/v1.9.1/Panduan_Pengguna_KasKita.pdf',
      },
    ];

    test('selects arm64-v8a APK on 64-bit Android devices', () {
      final String? url = OtaUpdateService.selectBestApkDownloadUrl(
        splitAssets,
        supportedAbis: const <String>['arm64-v8a', 'armeabi-v7a'],
      );
      expect(url, endsWith('kaskita-arm64-v8a.apk'));
    });

    test('selects armeabi-v7a APK on 32-bit Android devices', () {
      final String? url = OtaUpdateService.selectBestApkDownloadUrl(
        splitAssets,
        supportedAbis: const <String>['armeabi-v7a', 'armeabi'],
      );
      expect(url, endsWith('kaskita-armeabi-v7a.apk'));
    });

    test('falls back to arm64-v8a when ABI list is empty', () {
      final String? url = OtaUpdateService.selectBestApkDownloadUrl(
        splitAssets,
      );
      expect(url, endsWith('kaskita-arm64-v8a.apk'));
    });
  });

  group('GeminiTransactionAiService helpers', () {
    test('skips thought parts and returns non-thought JSON text', () {
      final List<Map<String, Object?>> parts = <Map<String, Object?>>[
        <String, Object?>{
          'thought': true,
          'text': 'Let me analyze this receipt carefully...',
        },
        <String, Object?>{
          'text': '{"trx_type":"EXPENSE","amount":45000,"note":"Indomaret"}',
        },
      ];
      final String extracted =
          GeminiTransactionAiService.extractTextFromParts(parts);
      expect(
        extracted,
        '{"trx_type":"EXPENSE","amount":45000,"note":"Indomaret"}',
      );
    });

    test('detects AQ. auth key format for Vertex AI Express Mode fallback', () {
      expect(
        GeminiTransactionAiService.isAuthKeyFormat('AQ.Ab8RN6JuKOnr03SVXAX2W2'),
        isTrue,
      );
      expect(
        GeminiTransactionAiService.isAuthKeyFormat('AIzaSyDummyKey1234567890'),
        isFalse,
      );
    });
  });

  group('ExportDestinationSheet, MonthlyStatementSheet & AI UI', () {
    late Database db;

    setUp(() async {
      db = await openDatabase(
        inMemoryDatabasePath,
        version: AppConstants.dbVersion,
        onCreate: DatabaseHelper.createSchemaAndSeed,
      );
      DatabaseHelper.overrideForTest(db);
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('ExportDestinationSheet returns saveToDevice on tap',
        (WidgetTester tester) async {
      ExportDestination? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  selected = await ExportDestinationSheet.show(
                    context,
                    title: 'Backup ZIP',
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('export_destination_save_tile')), findsOneWidget);
      expect(find.byKey(const Key('export_destination_share_tile')), findsOneWidget);

      await tester.tap(find.byKey(const Key('export_destination_save_tile')));
      await tester.pumpAndSettle();
      expect(selected, ExportDestination.saveToDevice);
    });

    testWidgets(
      'MonthlyStatementSheet switches wallets smoothly and displays Save & Share buttons',
      (WidgetTester tester) async {
        await tester.runAsync(() async {
          await db.insert('wallets', <String, Object?>{
            'name': 'BCA',
            'type': 'BANK',
            'initial_balance': 500000,
            'current_balance': 500000,
            'is_archived': 0,
            'created_at': '2026-12-01T00:00:00',
          });
        });

        await tester.pumpWidget(
          ProviderScope(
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

        Future<void> waitForIdle() async {
          for (int i = 0; i < 15; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump();
            if (find.byType(CircularProgressIndicator).evaluate().isEmpty &&
                find.text('BCA').evaluate().isNotEmpty) {
              break;
            }
          }
          await tester.pumpAndSettle();
        }

        await waitForIdle();

        expect(find.byKey(const Key('statement_save_device_btn')), findsOneWidget);
        expect(find.byKey(const Key('statement_export_submit_btn')), findsOneWidget);

        expect(find.text('BCA'), findsOneWidget);
        await tester.tap(find.text('BCA'));
        await tester.pump();
        await waitForIdle();

        await tester.tap(find.byKey(const ValueKey<String>('statement_wallet_all')));
        await tester.pump();
        await waitForIdle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('statement_save_device_btn')), findsOneWidget);
      },
    );

    testWidgets(
      'ReceiptScanPreviewSheet shows specific AI error and non-overflowing retry button on 320px width',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final _FakeAiConfigService fakeAiConfigService = _FakeAiConfigService(
          DatabaseHelper.instance,
          'AIzaSyFakeKey123456789012345',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              aiConfigServiceProvider.overrideWithValue(fakeAiConfigService),
              geminiTransactionAiServiceProvider.overrideWithValue(
                const _FailingGeminiAiService(
                  AppException(AppErrorCode.aiApiKeyInvalid),
                ),
              ),
              receiptOcrServiceProvider.overrideWithValue(_EmptyOcrService()),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(
                body: ReceiptScanPreviewSheet(
                  imagePath: 'non_existent_test.jpg',
                  wallets: <WalletModel>[],
                  categories: <CategoryModel>[],
                  contacts: <ContactOptionModel>[],
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.textContaining('Gemini API Key tidak valid'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('receipt_retry_btn')), findsOneWidget);
        expect(find.byKey(const Key('receipt_apply_btn')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AiSettingsCard and AiApiKeySetupSheet clearly indicate whether API key is set or missing',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              aiConfigServiceProvider.overrideWithValue(
                _FakeAiConfigService(DatabaseHelper.instance, null),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: AiSettingsCard()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('ai_key_status_badge')), findsOneWidget);
        expect(find.text('Belum Diatur'), findsOneWidget);

        await tester.tap(find.byKey(const Key('ai_byok_setup_tile')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('ai_setup_status_banner')), findsOneWidget);
        expect(find.text('API Key Belum Ditambahkan'), findsOneWidget);

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('saved_ai_scope'),
            overrides: <Override>[
              aiConfigServiceProvider.overrideWithValue(
                _FakeAiConfigService(
                  DatabaseHelper.instance,
                  'AIzaSyDummyKey1234567890ABCD',
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: AiSettingsCard()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tersimpan'), findsOneWidget);
        await tester.tap(find.byKey(const Key('ai_byok_setup_tile')));
        await tester.pumpAndSettle();
        expect(find.text('API Key Sudah Tersimpan'), findsOneWidget);
        expect(find.textContaining('AIza••••••••ABCD'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
