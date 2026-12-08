import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/core/utils/pin_hash_helper.dart';
import 'package:kaskita/features/settings/data/app_security_service.dart';
import 'package:kaskita/features/settings/data/backup_restore_service.dart';
import 'package:kaskita/features/settings/data/ota_update_service.dart';
import 'package:kaskita/features/settings/providers/settings_provider.dart';
import 'package:local_auth/local_auth.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _InMemorySecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _store = <String, String>{};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      _store[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }
}

class _MockLocalAuth extends Fake implements LocalAuthentication {
  bool supported = true;
  bool canCheck = true;
  bool authResult = true;

  @override
  Future<bool> isDeviceSupported() async => supported;

  @override
  Future<bool> get canCheckBiometrics async => canCheck;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = false,
    bool persistAcrossBackgrounding = false,
    bool sensitiveTransaction = true,
    Iterable<Object> authMessages = const <Object>[],
  }) async =>
      authResult;
}

class _FakeHttpHeaders extends Fake implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpClientResponse(this.statusCode, this._body);

  @override
  final int statusCode;
  final String _body;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable(<List<int>>[utf8.encode(_body)])
        .listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientRequest extends Fake implements HttpClientRequest {
  _FakeHttpClientRequest(this._response);

  final HttpClientResponse _response;
  final HttpHeaders _headers = _FakeHttpHeaders();

  @override
  HttpHeaders get headers => _headers;

  @override
  Future<HttpClientResponse> close() async => _response;
}

class _FakeHttpClient extends Fake implements HttpClient {
  _FakeHttpClient(this._statusCode, this._body);

  final int _statusCode;
  final String _body;

  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _FakeHttpClientRequest(_FakeHttpClientResponse(_statusCode, _body));

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Audit Medium M-10..M-16: KDF PBKDF2, Mock Keystore/Biometrik, OTA, CSV & SettingsNotifier', () {
    late Database db;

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
    });

    tearDown(() async {
      await db.close();
    });

    test('M-10: PinHashHelper PBKDF2-HMAC-SHA256 v2 format & legacy plaintext upgrade via mock secure storage', () async {
      final _InMemorySecureStorage storage = _InMemorySecureStorage();
      final _MockLocalAuth auth = _MockLocalAuth();
      final AppSecurityService service = AppSecurityService(
        DatabaseHelper.instance,
        secureStorage: storage,
        localAuth: auth,
        allowSqliteFallbackForTest: false,
      );

      // Simulasikan PIN plaintext lama di secure storage
      await storage.write(key: AppConstants.secureKeyAppPin, value: '246810');
      await db.insert(
        'app_settings',
        <String, Object?>{
          'setting_key': AppConstants.keyAppLockEnabled,
          'setting_value': '1',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      expect(await service.verifyPin('246810'), isTrue);
      final String? upgraded =
          await storage.read(key: AppConstants.secureKeyAppPin);
      expect(upgraded, isNotNull);
      expect(PinHashHelper.isLatestHash(upgraded!), isTrue);
      expect(upgraded.startsWith('v2:'), isTrue);

      // Verifikasi lockout setelah 5x salah memblokir PIN & biometrik
      for (int i = 0; i < 4; i++) {
        await expectLater(
          service.verifyPin('000000'),
          throwsA(
            isA<AppException>()
                .having((AppException e) => e.code, 'code', AppErrorCode.pinInvalid),
          ),
        );
      }
      await expectLater(
        service.verifyPin('000000'),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.pinLockedTooManyAttempts,
          ),
        ),
      );
      await expectLater(
        service.authenticateWithBiometrics(reason: 'test'),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.pinLockedTooManyAttempts,
          ),
        ),
      );
    });

    test('M-11 & M-16: OtaUpdateService URL allowlist & HTTP 200/403/404 handling', () async {
      expect(
        OtaUpdateService.isTrustedReleaseUrl(
          'https://github.com/Madik1139/kaskita/releases/tag/v1.3.0',
        ),
        isTrue,
      );
      expect(
        OtaUpdateService.isTrustedReleaseUrl(
          'https://objects.githubusercontent.com/release-123/kaskita.apk',
        ),
        isTrue,
      );
      expect(
        OtaUpdateService.isTrustedReleaseUrl(
          'https://github.com/otheruser/evil/releases/tag/v9.9.9',
        ),
        isFalse,
      );
      expect(
        OtaUpdateService.isTrustedReleaseUrl(
          'https://evil.github.com/Madik1139/kaskita/releases',
        ),
        isFalse,
      );

      final OtaUpdateService okService = OtaUpdateService(
        httpClientFactory: () => _FakeHttpClient(
          200,
          jsonEncode(<String, Object?>{
            'tag_name': 'v1.3.0',
            'html_url':
                'https://github.com/Madik1139/kaskita/releases/tag/v1.3.0',
            'body': 'Release notes',
            'assets': <Map<String, Object?>>[
              <String, Object?>{
                'name': 'kaskita-release.apk',
                'browser_download_url':
                    'https://github.com/Madik1139/kaskita/releases/download/v1.3.0/kaskita-release.apk',
              },
            ],
          }),
        ),
        versionProvider: () async => '1.2.0',
        urlLauncher: (_) async => false,
      );

      final result = await okService.checkLatestRelease();
      expect(result.hasUpdate, isTrue);
      expect(result.latestVersion, 'v1.3.0');
      expect(result.downloadUrl, endsWith('.apk'));

      await expectLater(
        okService.openReleaseUrl(result.releaseUrl),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.otaCheckFailed,
          ),
        ),
      );

      final OtaUpdateService rateLimitService = OtaUpdateService(
        httpClientFactory: () => _FakeHttpClient(403, '{}'),
        versionProvider: () async => '1.2.0',
      );
      await expectLater(
        rateLimitService.checkLatestRelease(),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.otaRateLimited,
          ),
        ),
      );

      final OtaUpdateService notFoundService = OtaUpdateService(
        httpClientFactory: () => _FakeHttpClient(404, '{}'),
        versionProvider: () async => '1.2.0',
      );
      await expectLater(
        notFoundService.checkLatestRelease(),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.otaNoReleaseFound,
          ),
        ),
      );
    });

    test('M-14: CSV formula sanitization with leading whitespace & JSON column allowlist', () async {
      expect(BackupRestoreService.sanitizeCsvCell(' =CMD()'), "' =CMD()");
      expect(BackupRestoreService.sanitizeCsvCell('\n+1+1'), "'\n+1+1");
      expect(BackupRestoreService.sanitizeCsvCell('Normal Note'), 'Normal Note');

      final BackupRestoreService backup =
          BackupRestoreService(DatabaseHelper.instance);
      final String enCsv = await backup.buildTransactionsCsv(languageCode: 'en');
      expect(enCsv, contains('Transaction Type'));
      expect(enCsv, contains('Source Wallet'));

      final String maliciousJson = jsonEncode(<String, Object?>{
        'app': AppConstants.appName,
        'schema_version': AppConstants.dbVersion,
        'tables': <String, Object?>{
          'wallets': <Object?>[
            <String, Object?>{'id': 1, 'unknown_injected_col': 'bad'},
          ],
          'categories': <Object?>[],
          'contacts': <Object?>[],
          'transactions': <Object?>[],
          'debts': <Object?>[],
          'debt_payments': <Object?>[],
          'app_settings': <Object?>[],
        },
      });
      await expectLater(
        backup.restoreFromJsonString(maliciousJson),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.backupRestoreFailed,
          ),
        ),
      );
    });

    test('M-16: SettingsNotifier unlockWithPin, unlockWithBiometrics, setAndSyncReminders & resetAllFinancialData', () async {
      final _InMemorySecureStorage storage = _InMemorySecureStorage();
      final _MockLocalAuth auth = _MockLocalAuth();
      final AppSecurityService mockSecurity = AppSecurityService(
        DatabaseHelper.instance,
        secureStorage: storage,
        localAuth: auth,
        allowSqliteFallbackForTest: false,
      );

      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          appSecurityServiceProvider.overrideWithValue(mockSecurity),
        ],
      );
      addTearDown(container.dispose);

      await container.read(settingsProvider.future);
      await container.read(settingsProvider.notifier).enablePinLock('135790');
      expect(container.read(isAppLockedProvider), isFalse);

      container.read(isAppLockedProvider.notifier).state = true;
      final bool pinOk = await container
          .read(settingsProvider.notifier)
          .unlockWithPin('135790');
      expect(pinOk, isTrue);
      expect(container.read(isAppLockedProvider), isFalse);

      container.read(isAppLockedProvider.notifier).state = true;
      final bool bioOk = await container
          .read(settingsProvider.notifier)
          .unlockWithBiometrics('test');
      expect(bioOk, isTrue);
      expect(container.read(isAppLockedProvider), isFalse);

      final int count = await container
          .read(settingsProvider.notifier)
          .setAndSyncReminders(true, 'en');
      expect(count, greaterThanOrEqualTo(0));

      await container.read(settingsProvider.notifier).resetAllFinancialData();
      expect(container.read(isAppLockedProvider), isFalse);
      final String? pinAfterReset =
          await storage.read(key: AppConstants.secureKeyAppPin);
      expect(pinAfterReset, isNull);
    });
  });
}
