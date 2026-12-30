import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/errors/app_exception.dart';
import '../models/settings_models.dart';
import 'ota_update_service.dart';

/// Token pembatalan sederhana untuk menghentikan unduhan APK in-app.
class OtaDownloadCancelToken {
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;

  void cancel() {
    _isCancelled = true;
  }
}

/// Exception internal saat pengguna membatalkan unduhan secara sadar.
class OtaDownloadCancelledException implements Exception {
  const OtaDownloadCancelledException();
}

/// Layanan pengunduhan APK pembaruan langsung di dalam aplikasi (Android)
/// serta pemanggilan native Package Installer melalui `MethodChannel`.
class OtaApkInstallerService {
  const OtaApkInstallerService({
    HttpClient Function()? httpClientFactory,
    Future<Directory> Function()? tempDirectoryProvider,
    Future<bool> Function()? canRequestPackageInstallsCallback,
    Future<bool> Function()? openUnknownAppSourcesSettingsCallback,
    Future<OtaInstallLaunchResult> Function(String filePath)?
        installApkCallback,
    bool? isAndroidOverride,
  })  : _httpClientFactory = httpClientFactory,
        _tempDirectoryProvider = tempDirectoryProvider,
        _canRequestPackageInstallsCallback = canRequestPackageInstallsCallback,
        _openUnknownAppSourcesSettingsCallback =
            openUnknownAppSourcesSettingsCallback,
        _installApkCallback = installApkCallback,
        _isAndroidOverride = isAndroidOverride;

  final HttpClient Function()? _httpClientFactory;
  final Future<Directory> Function()? _tempDirectoryProvider;
  final Future<bool> Function()? _canRequestPackageInstallsCallback;
  final Future<bool> Function()? _openUnknownAppSourcesSettingsCallback;
  final Future<OtaInstallLaunchResult> Function(String filePath)?
      _installApkCallback;
  final bool? _isAndroidOverride;

  static const MethodChannel _channel =
      MethodChannel('id.kaskita.app/ota_installer');
  static const String _cacheSubDir = 'ota_updates';
  static const int _maxRedirects = 5;
  static const int _maxApkBytes = 250 * 1024 * 1024; // 250 MB safety cap
  static const int _progressEmitStepBytes = 64 * 1024; // 64 KB throttle
  static const List<int> _zipMagicBytes = <int>[0x50, 0x4B, 0x03, 0x04];
  static const List<String> _knownAbis = <String>[
    'arm64-v8a',
    'armeabi-v7a',
    'x86_64',
    'universal',
  ];

  bool get isAndroidPlatform => _isAndroidOverride ?? Platform.isAndroid;

  /// Mengembalikan `true` jika perangkat mendukung instalasi APK in-app
  /// dan rilis menyediakan URL `.apk` tepercaya.
  bool supportsInAppApkInstall(OtaReleaseCheckResult release) {
    if (!isAndroidPlatform) {
      return false;
    }
    final String? url = release.downloadUrl;
    if (url == null || !OtaUpdateService.isTrustedReleaseUrl(url)) {
      return false;
    }
    final Uri? uri = Uri.tryParse(url.trim());
    if (uri == null) {
      return false;
    }
    return uri.path.toLowerCase().endsWith('.apk');
  }

  /// Membentuk nama file APK standar KasKita yang jelas & konsisten, misalnya:
  /// `KasKita-v1.11.0-arm64-v8a.apk` atau `KasKita-v1.11.0-armeabi-v7a.apk`.
  static String buildApkFileName({
    required String version,
    String? downloadUrl,
  }) {
    final String normalizedVersion = _normalizeVersionTag(version);
    final String? abi = _extractAbiFromUrl(downloadUrl);
    if (abi != null) {
      return 'KasKita-$normalizedVersion-$abi.apk';
    }
    return 'KasKita-$normalizedVersion.apk';
  }

  /// Memformat ukuran byte ke string yang ringkas dan mudah dibaca (KB/MB).
  static String formatBytes(int bytes) {
    if (bytes <= 0) {
      return '0 KB';
    }
    const int oneMb = 1024 * 1024;
    if (bytes >= oneMb) {
      return '${(bytes / oneMb).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).round()} KB';
  }

  static String _normalizeVersionTag(String rawVersion) {
    final String trimmed = rawVersion.trim().replaceFirst(RegExp(r'^[vV]+'), '');
    final String sanitized = trimmed.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '');
    if (sanitized.isEmpty) {
      return 'latest';
    }
    return 'v$sanitized';
  }

  static String? _extractAbiFromUrl(String? downloadUrl) {
    if (downloadUrl == null || downloadUrl.trim().isEmpty) {
      return null;
    }
    final Uri? uri = Uri.tryParse(downloadUrl.trim());
    final String pathLower = (uri?.path ?? downloadUrl).toLowerCase();
    for (final String abi in _knownAbis) {
      if (pathLower.contains(abi)) {
        return abi;
      }
    }
    return null;
  }

  /// Mengunduh berkas `.apk` dari URL rilis GitHub yang tepercaya ke folder
  /// cache internal `ota_updates/` dan memvalidasi keutuhan header ZIP/APK.
  Future<String> downloadApk({
    required String downloadUrl,
    required String version,
    void Function(OtaDownloadProgress progress)? onProgress,
    OtaDownloadCancelToken? cancelToken,
  }) async {
    if (!OtaUpdateService.isTrustedReleaseUrl(downloadUrl)) {
      throw const AppException(AppErrorCode.otaDownloadFailed);
    }

    final Directory baseTempDir =
        await (_tempDirectoryProvider?.call() ?? getTemporaryDirectory());
    final Directory updatesDir = Directory(p.join(baseTempDir.path, _cacheSubDir));
    if (!updatesDir.existsSync()) {
      await updatesDir.create(recursive: true);
    }
    await _cleanupOldApks(updatesDir);

    final String fileName = buildApkFileName(
      version: version,
      downloadUrl: downloadUrl,
    );
    final File finalFile = File(p.join(updatesDir.path, fileName));
    final File partFile = File(p.join(updatesDir.path, '$fileName.part'));
    if (partFile.existsSync()) {
      try {
        await partFile.delete();
      } catch (_) {}
    }

    final HttpClient client = (_httpClientFactory?.call() ?? HttpClient())
      ..connectionTimeout = const Duration(seconds: 15);

    IOSink? sink;
    try {
      final HttpClientResponse response = await _openTrustedResponse(
        client,
        Uri.parse(downloadUrl.trim()),
        cancelToken: cancelToken,
      );

      if (response.statusCode != HttpStatus.ok) {
        throw const AppException(AppErrorCode.otaDownloadFailed);
      }

      final int totalBytes = response.contentLength;
      if (totalBytes > _maxApkBytes) {
        throw const AppException(AppErrorCode.otaDownloadFailed);
      }

      sink = partFile.openWrite();
      int receivedBytes = 0;
      int lastReportedBytes = 0;
      final List<int> headerBuffer = <int>[];

      onProgress?.call(
        OtaDownloadProgress(receivedBytes: 0, totalBytes: totalBytes),
      );

      await for (final List<int> chunk
          in response.timeout(const Duration(seconds: 30))) {
        if (cancelToken?.isCancelled ?? false) {
          throw const OtaDownloadCancelledException();
        }
        if (headerBuffer.length < _zipMagicBytes.length) {
          final int needed = _zipMagicBytes.length - headerBuffer.length;
          headerBuffer.addAll(chunk.take(needed));
        }
        receivedBytes += chunk.length;
        if (receivedBytes > _maxApkBytes) {
          throw const AppException(AppErrorCode.otaDownloadFailed);
        }
        sink.add(chunk);

        if (receivedBytes - lastReportedBytes >= _progressEmitStepBytes) {
          lastReportedBytes = receivedBytes;
          onProgress?.call(
            OtaDownloadProgress(
              receivedBytes: receivedBytes,
              totalBytes: totalBytes,
            ),
          );
        }
      }

      await sink.flush();
      await sink.close();
      sink = null;

      if (cancelToken?.isCancelled ?? false) {
        throw const OtaDownloadCancelledException();
      }
      if (receivedBytes == 0 || !_hasValidZipMagic(headerBuffer)) {
        throw const AppException(AppErrorCode.otaDownloadFailed);
      }

      onProgress?.call(
        OtaDownloadProgress(
          receivedBytes: receivedBytes,
          totalBytes: totalBytes > 0 ? totalBytes : receivedBytes,
        ),
      );

      if (finalFile.existsSync()) {
        await finalFile.delete();
      }
      final File savedFile = await partFile.rename(finalFile.path);
      return savedFile.path;
    } on OtaDownloadCancelledException {
      await _safeCloseAndDelete(sink, partFile);
      rethrow;
    } on AppException {
      await _safeCloseAndDelete(sink, partFile);
      rethrow;
    } catch (_) {
      await _safeCloseAndDelete(sink, partFile);
      throw const AppException(AppErrorCode.otaDownloadFailed);
    } finally {
      client.close(force: true);
    }
  }

  Future<HttpClientResponse> _openTrustedResponse(
    HttpClient client,
    Uri initialUri, {
    OtaDownloadCancelToken? cancelToken,
  }) async {
    Uri currentUri = initialUri;
    for (int hop = 0; hop <= _maxRedirects; hop++) {
      if (cancelToken?.isCancelled ?? false) {
        throw const OtaDownloadCancelledException();
      }
      if (!OtaUpdateService.isTrustedReleaseUrl(currentUri.toString())) {
        throw const AppException(AppErrorCode.otaDownloadFailed);
      }

      final HttpClientRequest request = await client.getUrl(currentUri);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.userAgentHeader, 'KasKita-App');
      final HttpClientResponse response =
          await request.close().timeout(const Duration(seconds: 20));

      final bool isRedirect = response.statusCode == HttpStatus.movedPermanently ||
          response.statusCode == HttpStatus.found ||
          response.statusCode == HttpStatus.seeOther ||
          response.statusCode == HttpStatus.temporaryRedirect ||
          response.statusCode == HttpStatus.permanentRedirect;
      if (!isRedirect) {
        return response;
      }

      final String? location = response.headers.value(HttpHeaders.locationHeader);
      await response.drain<void>();
      if (location == null || location.trim().isEmpty) {
        throw const AppException(AppErrorCode.otaDownloadFailed);
      }
      currentUri = currentUri.resolve(location.trim());
    }
    throw const AppException(AppErrorCode.otaDownloadFailed);
  }

  bool _hasValidZipMagic(List<int> header) {
    if (header.length < _zipMagicBytes.length) {
      return false;
    }
    for (int i = 0; i < _zipMagicBytes.length; i++) {
      if (header[i] != _zipMagicBytes[i]) {
        return false;
      }
    }
    return true;
  }

  Future<void> _cleanupOldApks(Directory updatesDir) async {
    try {
      await for (final FileSystemEntity entity in updatesDir.list()) {
        if (entity is File) {
          final String lower = entity.path.toLowerCase();
          if (lower.endsWith('.apk') || lower.endsWith('.part')) {
            try {
              await entity.delete();
            } catch (_) {}
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _safeCloseAndDelete(IOSink? sink, File partFile) async {
    if (sink != null) {
      try {
        await sink.close();
      } catch (_) {}
    }
    if (partFile.existsSync()) {
      try {
        await partFile.delete();
      } catch (_) {}
    }
  }

  Future<bool> canRequestPackageInstalls() async {
    if (_canRequestPackageInstallsCallback != null) {
      return _canRequestPackageInstallsCallback();
    }
    if (!isAndroidPlatform) {
      return false;
    }
    try {
      final bool? allowed =
          await _channel.invokeMethod<bool>('canRequestPackageInstalls');
      return allowed ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openUnknownAppSourcesSettings() async {
    if (_openUnknownAppSourcesSettingsCallback != null) {
      return _openUnknownAppSourcesSettingsCallback();
    }
    if (!isAndroidPlatform) {
      return false;
    }
    try {
      final bool? opened =
          await _channel.invokeMethod<bool>('openUnknownAppSourcesSettings');
      return opened ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<OtaInstallLaunchResult> installApk(String filePath) async {
    if (_installApkCallback != null) {
      return _installApkCallback(filePath);
    }
    if (!isAndroidPlatform) {
      return OtaInstallLaunchResult.failed;
    }
    try {
      final String? raw = await _channel.invokeMethod<String>(
        'installApk',
        <String, Object?>{'filePath': filePath},
      );
      switch (raw) {
        case 'LAUNCHED':
          return OtaInstallLaunchResult.launched;
        case 'PERMISSION_REQUIRED':
          return OtaInstallLaunchResult.permissionRequired;
        default:
          return OtaInstallLaunchResult.failed;
      }
    } catch (_) {
      return OtaInstallLaunchResult.failed;
    }
  }
}
