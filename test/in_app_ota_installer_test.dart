import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/features/settings/data/ota_apk_installer_service.dart';
import 'package:kaskita/features/settings/data/ota_update_service.dart';
import 'package:kaskita/features/settings/models/settings_models.dart';
import 'package:kaskita/features/settings/presentation/widgets/ota_update_dialog.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:path/path.dart' as p;

class _FakeHttpHeaders extends Fake implements HttpHeaders {
  final Map<String, String> _values = <String, String>{};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _values[name.toLowerCase()] = value.toString();
  }

  @override
  String? value(String name) => _values[name.toLowerCase()];
}

class _FakeHttpResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpResponse({
    required this.statusCode,
    required this.chunks,
    int? contentLength,
    Map<String, String> headersMap = const <String, String>{},
  }) : contentLength = contentLength ??
            chunks.fold<int>(0, (int sum, List<int> c) => sum + c.length) {
    headersMap.forEach((String k, String v) => _headers.set(k, v));
  }

  @override
  final int statusCode;
  final List<List<int>> chunks;
  @override
  final int contentLength;
  final _FakeHttpHeaders _headers = _FakeHttpHeaders();

  @override
  HttpHeaders get headers => _headers;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable(chunks).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpRequest extends Fake implements HttpClientRequest {
  _FakeHttpRequest(this._response);

  final HttpClientResponse _response;
  final _FakeHttpHeaders _headers = _FakeHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  HttpHeaders get headers => _headers;

  @override
  Future<HttpClientResponse> close() async => _response;
}

class _FakeHttpClient extends Fake implements HttpClient {
  _FakeHttpClient(this._handler);

  final HttpClientResponse Function(Uri uri) _handler;

  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    return _FakeHttpRequest(_handler(url));
  }

  @override
  void close({bool force = false}) {}
}

class _MockInAppInstaller extends OtaApkInstallerService {
  _MockInAppInstaller({
    required this.onDownloadApk,
    required this.onInstallApk,
    this.onCanRequestInstalls,
    this.onOpenSettings,
  }) : super(isAndroidOverride: true);

  final Future<String> Function(
    String url,
    String version,
    void Function(OtaDownloadProgress progress)? onProgress,
    OtaDownloadCancelToken? cancelToken,
  ) onDownloadApk;
  final Future<OtaInstallLaunchResult> Function(String filePath) onInstallApk;
  final Future<bool> Function()? onCanRequestInstalls;
  final Future<bool> Function()? onOpenSettings;

  @override
  Future<String> downloadApk({
    required String downloadUrl,
    required String version,
    void Function(OtaDownloadProgress progress)? onProgress,
    OtaDownloadCancelToken? cancelToken,
  }) {
    return onDownloadApk(downloadUrl, version, onProgress, cancelToken);
  }

  @override
  Future<OtaInstallLaunchResult> installApk(String filePath) =>
      onInstallApk(filePath);

  @override
  Future<bool> canRequestPackageInstalls() async =>
      onCanRequestInstalls != null ? await onCanRequestInstalls!() : true;

  @override
  Future<bool> openUnknownAppSourcesSettings() async =>
      onOpenSettings != null ? await onOpenSettings!() : true;
}

void main() {
  const String validArm64Url =
      'https://github.com/Madik1139/kaskita/releases/download/v1.12.0/KasKita-v1.12.0-arm64-v8a.apk';
  const String validArm32Url =
      'https://github.com/Madik1139/kaskita/releases/download/v1.12.0/KasKita-v1.12.0-armeabi-v7a.apk';
  const String releaseTagUrl =
      'https://github.com/Madik1139/kaskita/releases/tag/v1.12.0';

  group('APK file naming & ABI selection', () {
    test('buildApkFileName formats clear versioned KasKita APK filenames', () {
      expect(
        OtaApkInstallerService.buildApkFileName(
          version: '1.12.0',
          downloadUrl: validArm64Url,
        ),
        'KasKita-v1.12.0-arm64-v8a.apk',
      );
      expect(
        OtaApkInstallerService.buildApkFileName(
          version: 'v1.12.0',
          downloadUrl: validArm32Url,
        ),
        'KasKita-v1.12.0-armeabi-v7a.apk',
      );
      expect(
        OtaApkInstallerService.buildApkFileName(
          version: 'v1.12.0',
          downloadUrl:
              'https://github.com/Madik1139/kaskita/releases/download/v1.12.0/app-release.apk',
        ),
        'KasKita-v1.12.0.apk',
      );
    });

    test('selectBestApkDownloadUrl matches new KasKita-v{ver}-{abi}.apk names',
        () {
      const List<Map<String, Object?>> assets = <Map<String, Object?>>[
        <String, Object?>{
          'name': 'KasKita-v1.12.0-arm64-v8a.apk',
          'browser_download_url': validArm64Url,
        },
        <String, Object?>{
          'name': 'KasKita-v1.12.0-armeabi-v7a.apk',
          'browser_download_url': validArm32Url,
        },
        <String, Object?>{
          'name': 'Panduan_Pengguna_KasKita.pdf',
          'browser_download_url':
              'https://github.com/Madik1139/kaskita/releases/download/v1.12.0/Panduan_Pengguna_KasKita.pdf',
        },
      ];

      expect(
        OtaUpdateService.selectBestApkDownloadUrl(
          assets,
          supportedAbis: const <String>['arm64-v8a', 'armeabi-v7a'],
        ),
        validArm64Url,
      );
      expect(
        OtaUpdateService.selectBestApkDownloadUrl(
          assets,
          supportedAbis: const <String>['armeabi-v7a'],
        ),
        validArm32Url,
      );
    });

    test('supportsInAppApkInstall requires Android + trusted .apk URL', () {
      const OtaReleaseCheckResult apkRelease = OtaReleaseCheckResult(
        currentVersion: '1.11.0',
        latestVersion: 'v1.12.0',
        releaseUrl: releaseTagUrl,
        hasUpdate: true,
        downloadUrl: validArm64Url,
      );
      const OtaReleaseCheckResult webOnlyRelease = OtaReleaseCheckResult(
        currentVersion: '1.11.0',
        latestVersion: 'v1.12.0',
        releaseUrl: releaseTagUrl,
        hasUpdate: true,
        downloadUrl: releaseTagUrl,
      );

      const OtaApkInstallerService androidService =
          OtaApkInstallerService(isAndroidOverride: true);
      const OtaApkInstallerService iosService =
          OtaApkInstallerService(isAndroidOverride: false);

      expect(androidService.supportsInAppApkInstall(apkRelease), isTrue);
      expect(androidService.supportsInAppApkInstall(webOnlyRelease), isFalse);
      expect(iosService.supportsInAppApkInstall(apkRelease), isFalse);
    });
  });

  group('OtaApkInstallerService.downloadApk', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('kaskita_ota_test_');
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('follows trusted redirect, cleans old APKs, and saves versioned APK',
        () async {
      final Directory updatesDir = Directory(p.join(tempDir.path, 'ota_updates'));
      await updatesDir.create(recursive: true);
      final File staleApk =
          File(p.join(updatesDir.path, 'KasKita-v1.10.0-arm64-v8a.apk'));
      await staleApk.writeAsBytes(<int>[0x50, 0x4B, 0x03, 0x04, 0x00]);

      final List<int> validApkPayload = <int>[
        0x50, 0x4B, 0x03, 0x04, // PK\x03\x04 ZIP header
        ...List<int>.filled(128, 0x41),
      ];

      final OtaApkInstallerService service = OtaApkInstallerService(
        isAndroidOverride: true,
        tempDirectoryProvider: () async => tempDir,
        httpClientFactory: () => _FakeHttpClient((Uri uri) {
          if (uri.host == 'github.com') {
            return _FakeHttpResponse(
              statusCode: HttpStatus.found,
              chunks: const <List<int>>[],
              headersMap: const <String, String>{
                'location':
                    'https://objects.githubusercontent.com/assets/KasKita-v1.12.0-arm64-v8a.apk',
              },
            );
          }
          return _FakeHttpResponse(
            statusCode: HttpStatus.ok,
            chunks: <List<int>>[
              validApkPayload.sublist(0, 32),
              validApkPayload.sublist(32),
            ],
            contentLength: validApkPayload.length,
          );
        }),
      );

      final List<OtaDownloadProgress> progressEvents = <OtaDownloadProgress>[];
      final String savedPath = await service.downloadApk(
        downloadUrl: validArm64Url,
        version: 'v1.12.0',
        onProgress: progressEvents.add,
      );

      expect(p.basename(savedPath), 'KasKita-v1.12.0-arm64-v8a.apk');
      expect(File(savedPath).existsSync(), isTrue);
      expect(File(savedPath).lengthSync(), validApkPayload.length);
      expect(staleApk.existsSync(), isFalse);
      expect(progressEvents.last.percent, 100);
    });

    test('rejects redirect to untrusted domain and corrupt non-APK payload',
        () async {
      final OtaApkInstallerService evilRedirectService = OtaApkInstallerService(
        isAndroidOverride: true,
        tempDirectoryProvider: () async => tempDir,
        httpClientFactory: () => _FakeHttpClient(
          (_) => _FakeHttpResponse(
            statusCode: HttpStatus.found,
            chunks: const <List<int>>[],
            headersMap: const <String, String>{
              'location': 'https://evil.example.com/malware.apk',
            },
          ),
        ),
      );

      await expectLater(
        () => evilRedirectService.downloadApk(
          downloadUrl: validArm64Url,
          version: 'v1.12.0',
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.otaDownloadFailed,
          ),
        ),
      );

      final OtaApkInstallerService invalidZipService = OtaApkInstallerService(
        isAndroidOverride: true,
        tempDirectoryProvider: () async => tempDir,
        httpClientFactory: () => _FakeHttpClient(
          (_) => _FakeHttpResponse(
            statusCode: HttpStatus.ok,
            chunks: <List<int>>['<html>Not an APK</html>'.codeUnits],
          ),
        ),
      );

      await expectLater(
        () => invalidZipService.downloadApk(
          downloadUrl: validArm64Url,
          version: 'v1.12.0',
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.otaDownloadFailed,
          ),
        ),
      );
    });
  });

  group('OtaUpdateDialog in-app download, auto-install, & fallback UX', () {
    const OtaReleaseCheckResult release = OtaReleaseCheckResult(
      currentVersion: '1.11.0',
      latestVersion: 'v1.12.0',
      releaseUrl: releaseTagUrl,
      hasUpdate: true,
      downloadUrl: validArm64Url,
      releaseNotes: 'Pembaruan otomatis di dalam aplikasi.',
    );

    Widget buildDialog({
      required OtaApkInstallerService installer,
      required Future<void> Function() onBrowserFallback,
      OtaReleaseCheckResult targetRelease = release,
    }) {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: OtaUpdateDialog(
            release: targetRelease,
            showIgnoreOption: true,
            apkInstaller: installer,
            onDownload: onBrowserFallback,
          ),
        ),
      );
    }

    testWidgets(
      'downloads in-app, auto-launches installer, and keeps manual Install & Browser buttons',
      (WidgetTester tester) async {
        final Completer<String> downloadCompleter = Completer<String>();
        int installCalls = 0;
        int browserCalls = 0;
        void Function(OtaDownloadProgress)? capturedProgress;

        final _MockInAppInstaller installer = _MockInAppInstaller(
          onDownloadApk: (
            String url,
            String version,
            void Function(OtaDownloadProgress)? onProgress,
            OtaDownloadCancelToken? cancelToken,
          ) {
            capturedProgress = onProgress;
            return downloadCompleter.future;
          },
          onInstallApk: (String filePath) async {
            installCalls++;
            return OtaInstallLaunchResult.launched;
          },
        );

        await tester.pumpWidget(
          buildDialog(
            installer: installer,
            onBrowserFallback: () async {
              browserCalls++;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Unduh & Pasang'), findsOneWidget);

        await tester.tap(find.byKey(const Key('ota_download_btn')));
        await tester.pump();

        expect(find.byKey(const Key('ota_download_progress_bar')), findsOneWidget);
        expect(find.text('KasKita-v1.12.0-arm64-v8a.apk'), findsOneWidget);

        capturedProgress?.call(
          const OtaDownloadProgress(
            receivedBytes: 5 * 1024 * 1024,
            totalBytes: 10 * 1024 * 1024,
          ),
        );
        await tester.pump();
        expect(find.text('50%'), findsOneWidget);

        downloadCompleter.complete('/tmp/ota_updates/KasKita-v1.12.0-arm64-v8a.apk');
        await tester.pumpAndSettle();

        // Auto-install triggered automatically once download finished.
        expect(installCalls, 1);
        expect(find.byKey(const Key('ota_install_btn')), findsOneWidget);
        expect(find.byKey(const Key('ota_browser_fallback_btn')), findsOneWidget);

        // User can manually tap "Pasang Pembaruan" again without re-downloading.
        await tester.tap(find.byKey(const Key('ota_install_btn')));
        await tester.pumpAndSettle();
        expect(installCalls, 2);

        // Browser fallback still works when tapped.
        await tester.tap(find.byKey(const Key('ota_browser_fallback_btn')));
        await tester.pumpAndSettle();
        expect(browserCalls, 1);
      },
    );

    testWidgets(
      'handles unknown-app-sources permission and auto-resumes install on app resume',
      (WidgetTester tester) async {
        bool permissionGranted = false;
        int settingsOpened = 0;
        int installCalls = 0;

        final _MockInAppInstaller installer = _MockInAppInstaller(
          onDownloadApk: (
            String url,
            String version,
            void Function(OtaDownloadProgress)? onProgress,
            OtaDownloadCancelToken? cancelToken,
          ) async =>
              '/tmp/ota_updates/KasKita-v1.12.0-arm64-v8a.apk',
          onInstallApk: (String filePath) async {
            installCalls++;
            return permissionGranted
                ? OtaInstallLaunchResult.launched
                : OtaInstallLaunchResult.permissionRequired;
          },
          onCanRequestInstalls: () async => permissionGranted,
          onOpenSettings: () async {
            settingsOpened++;
            return true;
          },
        );

        await tester.pumpWidget(
          buildDialog(
            installer: installer,
            onBrowserFallback: () async {},
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('ota_download_btn')));
        await tester.pumpAndSettle();

        expect(installCalls, 1);
        expect(find.byKey(const Key('ota_open_permission_btn')), findsOneWidget);

        await tester.tap(find.byKey(const Key('ota_open_permission_btn')));
        await tester.pumpAndSettle();
        expect(settingsOpened, 1);

        // User enables toggle in Android Settings and returns to KasKita.
        permissionGranted = true;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();

        expect(installCalls, 2);
        expect(find.byKey(const Key('ota_install_btn')), findsOneWidget);
      },
    );

    testWidgets(
      'shows Install retry button without re-download when auto-install fails, and Retry button when download fails',
      (WidgetTester tester) async {
        int downloadAttempts = 0;
        int installAttempts = 0;

        final _MockInAppInstaller failDownloadThenFailInstall =
            _MockInAppInstaller(
          onDownloadApk: (
            String url,
            String version,
            void Function(OtaDownloadProgress)? onProgress,
            OtaDownloadCancelToken? cancelToken,
          ) async {
            downloadAttempts++;
            if (downloadAttempts == 1) {
              throw const AppException(AppErrorCode.otaDownloadFailed);
            }
            return '/tmp/ota_updates/KasKita-v1.12.0-arm64-v8a.apk';
          },
          onInstallApk: (String filePath) async {
            installAttempts++;
            return installAttempts == 1
                ? OtaInstallLaunchResult.failed
                : OtaInstallLaunchResult.launched;
          },
        );

        await tester.pumpWidget(
          buildDialog(
            installer: failDownloadThenFailInstall,
            onBrowserFallback: () async {},
          ),
        );
        await tester.pumpAndSettle();

        // 1st attempt: download fails -> Retry Download + Browser fallback shown.
        await tester.tap(find.byKey(const Key('ota_download_btn')));
        await tester.pumpAndSettle();
        expect(downloadAttempts, 1);
        expect(find.byKey(const Key('ota_retry_download_btn')), findsOneWidget);
        expect(find.byKey(const Key('ota_browser_fallback_btn')), findsOneWidget);

        // 2nd attempt: download succeeds, auto-install fails -> Install button shown (no re-download!).
        await tester.tap(find.byKey(const Key('ota_retry_download_btn')));
        await tester.pumpAndSettle();
        expect(downloadAttempts, 2);
        expect(installAttempts, 1);
        expect(find.byKey(const Key('ota_install_btn')), findsOneWidget);
        expect(find.byKey(const Key('ota_error_message_text')), findsOneWidget);

        // Manual tap on Install succeeds without triggering a 3rd download.
        await tester.tap(find.byKey(const Key('ota_install_btn')));
        await tester.pumpAndSettle();
        expect(downloadAttempts, 2);
        expect(installAttempts, 2);
      },
    );
  });
}
