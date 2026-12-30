import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/features/settings/data/ai_config_service.dart';
import 'package:kaskita/features/settings/data/backup_restore_service.dart';
import 'package:kaskita/features/settings/models/settings_models.dart';
import 'package:kaskita/features/settings/presentation/settings_tab_view.dart';
import 'package:kaskita/features/settings/providers/ai_config_provider.dart';
import 'package:kaskita/features/settings/providers/settings_provider.dart';
import 'package:kaskita/features/transactions/data/gemini_transaction_ai_service.dart';
import 'package:kaskita/features/transactions/models/smart_input_result.dart';
import 'package:kaskita/features/transactions/models/tag_model.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/transactions/providers/tag_provider.dart';
import 'package:kaskita/features/wallets/models/category_model.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';
import 'package:kaskita/features/wallets/providers/category_provider.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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

class _StubCategoriesNotifier extends CategoriesNotifier {
  @override
  Future<List<CategoryModel>> build() async => const <CategoryModel>[];
}

class _StubTagsNotifier extends TagsNotifier {
  @override
  Future<List<TagModel>> build() async => const <TagModel>[];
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

class _SpyBackupRestoreService extends BackupRestoreService {
  _SpyBackupRestoreService(super.dbHelper);

  int jsonSaveCalls = 0;
  int dbSaveCalls = 0;
  int csvSaveCalls = 0;

  @override
  Future<bool> saveJsonBackupToDevice() async {
    jsonSaveCalls++;
    return true;
  }

  @override
  Future<bool> saveDbBackupToDevice() async {
    dbSaveCalls++;
    return true;
  }

  @override
  Future<bool> saveCsvReportToDevice({String languageCode = 'id'}) async {
    csvSaveCalls++;
    return true;
  }
}

/// Fake `HttpClient` yang merekam payload JSON permintaan Gemini dan
/// mensimulasikan respons sukses/error untuk memverifikasi `inlineData` & fallback.
class _FakeGeminiHttpClient implements HttpClient {
  _FakeGeminiHttpClient({
    required this.handler,
  });

  final ({int statusCode, String body}) Function(
    Uri uri,
    Map<String, dynamic> body,
  ) handler;

  final List<({Uri uri, Map<String, dynamic> body})> recordedRequests =
      <({Uri uri, Map<String, dynamic> body})>[];

  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> postUrl(Uri url) async =>
      _FakeHttpClientRequest(url, this);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientRequest implements HttpClientRequest {
  _FakeHttpClientRequest(this._uri, this._client);

  final Uri _uri;
  final _FakeGeminiHttpClient _client;
  final _FakeHttpHeaders _headers = _FakeHttpHeaders();
  final List<int> _buffer = <int>[];

  @override
  HttpHeaders get headers => _headers;

  @override
  void add(List<int> data) => _buffer.addAll(data);

  @override
  Future<HttpClientResponse> close() async {
    final Map<String, dynamic> decoded =
        jsonDecode(utf8.decode(_buffer)) as Map<String, dynamic>;
    _client.recordedRequests.add((uri: _uri, body: decoded));
    final ({int statusCode, String body}) res = _client.handler(_uri, decoded);
    return _FakeHttpClientResponse(res.statusCode, res.body);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
  final Map<String, Object> _map = <String, Object>{};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _map[name.toLowerCase()] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpClientResponse(this._statusCode, this._body);

  final int _statusCode;
  final String _body;

  @override
  int get statusCode => _statusCode;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(utf8.encode(_body)).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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

  group('Bugfix 1: Ekspor JSON / DB / CSV tidak lagi error disposed ref', () {
    testWidgets(
      'BackupRestoreSubmenuSheet exports JSON & DB cleanly after popping sheet',
      (WidgetTester tester) async {
        final _SpyBackupRestoreService spy =
            _SpyBackupRestoreService(DatabaseHelper.instance);

        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              settingsProvider.overrideWith(_StubSettingsNotifier.new),
              categoriesProvider.overrideWith(_StubCategoriesNotifier.new),
              tagsProvider.overrideWith(_StubTagsNotifier.new),
              aiConfigServiceProvider.overrideWithValue(
                _StubAiConfigService(DatabaseHelper.instance),
              ),
              backupRestoreServiceProvider.overrideWithValue(spy),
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

        // 1. Uji Ekspor JSON dari sub-menu Cadangkan & Pulihkan
        final Finder backupTile =
            find.byKey(const Key('settings_backup_submenu_tile'));
        await tester.scrollUntilVisible(backupTile, 250);
        await tester.tap(backupTile);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('backup_json_tile')));
        await tester.pumpAndSettle();

        // Pilih "Simpan ke Perangkat" pada ExportDestinationSheet
        await tester.tap(find.byKey(const Key('export_destination_save_tile')));
        await tester.pumpAndSettle();
        expect(spy.jsonSaveCalls, 1);

        // 2. Uji Ekspor DB dari sub-menu Cadangkan & Pulihkan
        await tester.tap(backupTile);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('backup_db_tile')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('export_destination_save_tile')));
        await tester.pumpAndSettle();
        expect(spy.dbSaveCalls, 1);

        // 3. Uji Ekspor CSV semua transaksi dari sub-menu Ekspor
        final Finder exportTile =
            find.byKey(const Key('settings_export_submenu_tile'));
        await tester.scrollUntilVisible(exportTile, 200);
        await tester.tap(exportTile);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('export_all_csv_tile')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('export_destination_save_tile')));
        await tester.pumpAndSettle();
        expect(spy.csvSaveCalls, 1);
      },
    );
  });

  group('Bugfix 2: Scan Struk AI Gemini pakai inlineData camelCase & fallback Vertex',
      () {
    test('sends camelCase inlineData/mimeType and succeeds via Vertex AI fallback for AQ. keys',
        () async {
      final Directory tmp = await Directory.systemTemp.createTemp('kaskita_ai_');
      final File imgFile = File('${tmp.path}/receipt.jpg');
      await imgFile.writeAsBytes(<int>[0xFF, 0xD8, 0xFF, 0xD9]);
      addTearDown(() async {
        if (await tmp.exists()) {
          await tmp.delete(recursive: true);
        }
      });

      final List<({Uri uri, Map<String, dynamic> body})> calls =
          <({Uri uri, Map<String, dynamic> body})>[];

      final GeminiTransactionAiService service = GeminiTransactionAiService(
        httpClientFactory: () => _FakeGeminiHttpClient(
          handler: (Uri uri, Map<String, dynamic> body) {
            calls.add((uri: uri, body: body));
            if (uri.host == 'generativelanguage.googleapis.com') {
              return (
                statusCode: 400,
                body: '{"error":{"message":"API key not valid"}}',
              );
            }
            // Vertex AI Express Mode menolak snake_case inline_data
            final List<dynamic> parts = ((body['contents'] as List<dynamic>)
                .first as Map<String, dynamic>)['parts'] as List<dynamic>;
            final Map<String, dynamic> imagePart =
                parts[1] as Map<String, dynamic>;
            if (!imagePart.containsKey('inlineData')) {
              return (
                statusCode: 400,
                body: '{"error":{"message":"Unknown name inline_data"}}',
              );
            }
            return (
              statusCode: 200,
              body: jsonEncode(<String, Object?>{
                'candidates': <Object?>[
                  <String, Object?>{
                    'content': <String, Object?>{
                      'parts': <Object?>[
                        <String, Object?>{
                          'text':
                              '{"trx_type":"EXPENSE","amount":38500,"note":"Indomaret","category_name":"Belanja Harian"}',
                        },
                      ],
                    },
                  },
                ],
              }),
            );
          },
        ),
      );

      final SmartInputResult result = await service.parseReceiptImage(
        apiKey: 'AQ.Ab8RN6JuKOnr03SVXAX2W2aZUFk1234567890',
        model: 'gemini-2.5-flash',
        imagePath: imgFile.path,
        wallets: const <WalletModel>[
          WalletModel(
            id: 1,
            name: 'Dompet Tunai',
            type: 'CASH',
            initialBalance: 0,
            currentBalance: 100000,
          ),
        ],
        categories: const <CategoryModel>[
          CategoryModel(
            id: 3,
            name: 'Belanja Harian',
            type: 'EXPENSE',
            iconName: 'shopping_bag',
            colorHex: '#0F5247',
            isDefault: true,
          ),
        ],
        contacts: const <ContactOptionModel>[],
        referenceDate: DateTime(2026, 12, 30),
      );

      expect(result.parsedByAi, isTrue);
      expect(result.amount, 38500);
      expect(result.note, 'Indomaret');
      expect(result.matchedCategoryId, 3);
      expect(calls.length, 2);
      expect(calls.first.uri.host, 'generativelanguage.googleapis.com');
      expect(calls.last.uri.host, 'aiplatform.googleapis.com');

      final Map<String, dynamic> sentImagePart =
          (((calls.last.body['contents'] as List<dynamic>).first
              as Map<String, dynamic>)['parts'] as List<dynamic>)[1]
              as Map<String, dynamic>;
      expect(sentImagePart.containsKey('inlineData'), isTrue);
      expect(sentImagePart.containsKey('inline_data'), isFalse);
      expect(
        (sentImagePart['inlineData'] as Map<String, dynamic>)['mimeType'],
        'image/jpeg',
      );
    });

    test('retries with minimal generationConfig when extended config returns 400',
        () async {
      final Directory tmp = await Directory.systemTemp.createTemp('kaskita_ai2_');
      final File imgFile = File('${tmp.path}/receipt.png');
      await imgFile.writeAsBytes(<int>[0x89, 0x50, 0x4E, 0x47]);
      addTearDown(() async {
        if (await tmp.exists()) {
          await tmp.delete(recursive: true);
        }
      });

      int attempt = 0;
      final GeminiTransactionAiService service = GeminiTransactionAiService(
        httpClientFactory: () => _FakeGeminiHttpClient(
          handler: (Uri uri, Map<String, dynamic> body) {
            attempt++;
            final Map<String, dynamic> genCfg =
                body['generationConfig'] as Map<String, dynamic>;
            if (genCfg.containsKey('thinkingConfig')) {
              return (
                statusCode: 400,
                body: '{"error":{"message":"Unknown field thinkingConfig"}}',
              );
            }
            return (
              statusCode: 200,
              body: jsonEncode(<String, Object?>{
                'candidates': <Object?>[
                  <String, Object?>{
                    'content': <String, Object?>{
                      'parts': <Object?>[
                        <String, Object?>{
                          'text':
                              'Hasil struk:\n{"trx_type":"EXPENSE","amount":22000,"note":"Alfamart"}',
                        },
                      ],
                    },
                  },
                ],
              }),
            );
          },
        ),
      );

      final SmartInputResult result = await service.parseReceiptImage(
        apiKey: 'AIzaSyDummyKey1234567890ABCD',
        model: 'gemini-2.5-flash',
        imagePath: imgFile.path,
        wallets: const <WalletModel>[],
        categories: const <CategoryModel>[],
        contacts: const <ContactOptionModel>[],
        referenceDate: DateTime(2026, 12, 30),
      );

      expect(attempt, 2);
      expect(result.parsedByAi, isTrue);
      expect(result.amount, 22000);
      expect(result.note, 'Alfamart');
    });
  });
}
