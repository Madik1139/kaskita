import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sqflite/sqflite.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/errors/app_exception.dart';
import '../models/settings_models.dart';

/// Layanan Cek Pembaruan Aplikasi Otomatis (OTA) via GitHub Releases API.
class OtaUpdateService {
  const OtaUpdateService({
    HttpClient Function()? httpClientFactory,
    Future<String> Function()? versionProvider,
    Future<bool> Function(Uri uri)? urlLauncher,
    Future<List<String>> Function()? supportedAbisProvider,
    DatabaseHelper? dbHelper,
  })  : _httpClientFactory = httpClientFactory,
        _versionProvider = versionProvider,
        _urlLauncher = urlLauncher,
        _supportedAbisProvider = supportedAbisProvider,
        _dbHelper = dbHelper;

  final HttpClient Function()? _httpClientFactory;
  final Future<String> Function()? _versionProvider;
  final Future<bool> Function(Uri uri)? _urlLauncher;
  final Future<List<String>> Function()? _supportedAbisProvider;
  final DatabaseHelper? _dbHelper;

  static const int _maxResponseBytes = 1024 * 1024; // 1 MB cap
  static const MethodChannel _deviceInfoChannel =
      MethodChannel('id.kaskita.app/device_info');

  Future<String> getInstalledVersion() async {
    if (_versionProvider != null) {
      return _versionProvider();
    }
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      if (info.version.isNotEmpty) {
        return info.version;
      }
    } catch (_) {}
    return AppConstants.appVersion;
  }

  Future<OtaReleaseCheckResult> checkLatestRelease() async {
    final String currentVersion = await getInstalledVersion();
    final HttpClient client = (_httpClientFactory?.call() ?? HttpClient())
      ..connectionTimeout = const Duration(seconds: 10);

    try {
      final HttpClientRequest request =
          await client.getUrl(Uri.parse(AppConstants.githubLatestReleaseApi));
      request.headers
          .set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      request.headers.set(HttpHeaders.userAgentHeader, 'KasKita-App');

      final HttpClientResponse response =
          await request.close().timeout(const Duration(seconds: 15));
      if (response.statusCode == HttpStatus.forbidden ||
          response.statusCode == HttpStatus.tooManyRequests) {
        throw const AppException(AppErrorCode.otaRateLimited);
      }
      if (response.statusCode == HttpStatus.notFound) {
        throw const AppException(AppErrorCode.otaNoReleaseFound);
      }
      if (response.statusCode != HttpStatus.ok) {
        throw const AppException(AppErrorCode.otaCheckFailed);
      }

      final List<int> bytes = <int>[];
      await for (final List<int> chunk
          in response.timeout(const Duration(seconds: 15))) {
        if (bytes.length + chunk.length > _maxResponseBytes) {
          throw const AppException(AppErrorCode.otaCheckFailed);
        }
        bytes.addAll(chunk);
      }
      final String rawBody = utf8.decode(bytes);
      final Map<String, dynamic> data =
          jsonDecode(rawBody) as Map<String, dynamic>;

      final String tagName = (data['tag_name'] as String?) ?? currentVersion;
      final String releaseUrl =
          (data['html_url'] as String?) ?? AppConstants.githubReleasesWebUrl;
      final String bodyNotes = (data['body'] as String?) ?? '';

      final List<String> supportedAbis = await _getSupportedAbis();
      final String? apkDownloadUrl = selectBestApkDownloadUrl(
        data['assets'],
        supportedAbis: supportedAbis,
      );

      final bool hasUpdate =
          OtaReleaseCheckResult.isNewerVersion(tagName, currentVersion);
      final ({bool isMandatory, String? minVersion, String cleanedNotes})
          policy = parseMandatoryPolicy(bodyNotes, currentVersion);

      return OtaReleaseCheckResult(
        currentVersion: currentVersion,
        latestVersion: tagName,
        releaseUrl: releaseUrl,
        hasUpdate: hasUpdate,
        downloadUrl: apkDownloadUrl ?? releaseUrl,
        releaseNotes: policy.cleanedNotes,
        isMandatory: hasUpdate && policy.isMandatory,
        minSupportedVersion: policy.minVersion,
      );
    } on AppException {
      rethrow;
    } catch (_) {
      throw const AppException(AppErrorCode.otaCheckFailed);
    } finally {
      client.close(force: true);
    }
  }

  Future<List<String>> _getSupportedAbis() async {
    if (_supportedAbisProvider != null) {
      return _supportedAbisProvider();
    }
    if (!Platform.isAndroid) {
      return const <String>[];
    }
    try {
      final List<String>? abis =
          await _deviceInfoChannel.invokeListMethod<String>('getSupportedAbis');
      return abis ?? const <String>[];
    } catch (_) {
      return const <String>[];
    }
  }

  /// Memilih URL unduhan `.apk` terbaik dari daftar aset GitHub Releases berdasarkan
  /// arsitektur CPU perangkat (`arm64-v8a`, `armeabi-v7a`, `x86_64`), dengan
  /// fallback otomatis ke APK universal / APK pertama jika tidak ada kecocokan spesifik.
  static String? selectBestApkDownloadUrl(
    dynamic assets, {
    List<String> supportedAbis = const <String>[],
  }) {
    if (assets is! List<dynamic>) {
      return null;
    }
    final List<({String nameLower, String url})> apkAssets =
        <({String nameLower, String url})>[];
    for (final dynamic asset in assets) {
      if (asset is Map<String, dynamic>) {
        final String name = (asset['name'] as String?) ?? '';
        final String? url = asset['browser_download_url'] as String?;
        if (name.toLowerCase().endsWith('.apk') &&
            url != null &&
            url.isNotEmpty) {
          apkAssets.add((nameLower: name.toLowerCase(), url: url));
        }
      }
    }
    if (apkAssets.isEmpty) {
      return null;
    }

    for (final String rawAbi in supportedAbis) {
      final String abi = rawAbi.trim().toLowerCase();
      if (abi.isEmpty) continue;
      for (final ({String nameLower, String url}) item in apkAssets) {
        if (item.nameLower.contains(abi)) {
          return item.url;
        }
      }
    }

    // Fallback: prioritaskan universal/release APK, lalu arm64-v8a, lalu APK pertama.
    for (final ({String nameLower, String url}) item in apkAssets) {
      if (item.nameLower.contains('universal') ||
          item.nameLower == 'kaskita-release.apk') {
        return item.url;
      }
    }
    for (final ({String nameLower, String url}) item in apkAssets) {
      if (item.nameLower.contains('arm64-v8a')) {
        return item.url;
      }
    }
    return apkAssets.first.url;
  }

  /// Memvalidasi bahwa URL rilis menggunakan HTTPS dan berada pada path
  /// repositori resmi KasKita atau host aset rilis GitHub yang tepercaya.
  static bool isTrustedReleaseUrl(String url) {
    final Uri? uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return false;
    }
    final String host = uri.host.toLowerCase();
    if (host == 'github.com') {
      final String expectedPrefix =
          '/${AppConstants.githubRepoOwner.toLowerCase()}/${AppConstants.githubRepoName.toLowerCase()}/releases';
      final String pathLower = uri.path.toLowerCase();
      return pathLower == expectedPrefix ||
          pathLower.startsWith('$expectedPrefix/');
    }
    return host == 'objects.githubusercontent.com' ||
        host == 'release-assets.githubusercontent.com' ||
        host == 'github-releases.githubusercontent.com';
  }

  /// Memeriksa kebijakan pembaruan wajib dari catatan rilis GitHub Releases:
  /// - Tag `[FORCE_UPDATE]`, `[WAJIB_UPDATE]`, atau `force_update: true` -> wajib update.
  /// - Direktif `min_version: X.Y.Z` -> wajib update jika versi terpasang lebih lama.
  /// Direktif teknis dihapus dari catatan rilis agar tampilan ke pengguna tetap bersih.
  static ({bool isMandatory, String? minVersion, String cleanedNotes})
      parseMandatoryPolicy(String rawNotes, String currentVersion) {
    bool mandatory = false;
    String? minVersion;

    final RegExp forcePattern = RegExp(
      r'^\s*(?:\[(?:FORCE_UPDATE|WAJIB_UPDATE)\]|force_update\s*:\s*true)\s*$',
      caseSensitive: false,
      multiLine: true,
    );
    final RegExp inlineForcePattern = RegExp(
      r'\[(?:FORCE_UPDATE|WAJIB_UPDATE)\]',
      caseSensitive: false,
    );
    final RegExp minVerPattern = RegExp(
      r'^\s*(?:min_version|min_supported_version)\s*:\s*v?([0-9]+\.[0-9]+(?:\.[0-9]+)?)\s*$',
      caseSensitive: false,
      multiLine: true,
    );

    if (forcePattern.hasMatch(rawNotes) ||
        inlineForcePattern.hasMatch(rawNotes)) {
      mandatory = true;
    }
    final RegExpMatch? minMatch = minVerPattern.firstMatch(rawNotes);
    if (minMatch != null) {
      minVersion = minMatch.group(1);
      if (minVersion != null &&
          OtaReleaseCheckResult.isNewerVersion(minVersion, currentVersion)) {
        mandatory = true;
      }
    }

    final String cleaned = rawNotes
        .replaceAll(forcePattern, '')
        .replaceAll(inlineForcePattern, '')
        .replaceAll(minVerPattern, '')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();

    return (
      isMandatory: mandatory,
      minVersion: minVersion,
      cleanedNotes: cleaned,
    );
  }

  /// Mengambil versi OTA yang sebelumnya dipilih "Abaikan" oleh pengguna.
  Future<String?> getIgnoredVersion() async {
    final Database db = await (_dbHelper ?? DatabaseHelper.instance).database;
    final List<Map<String, Object?>> rows = await db.query(
      'app_settings',
      where: 'setting_key = ?',
      whereArgs: <Object>[AppConstants.keyIgnoredOtaVersion],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['setting_value'] as String?;
  }

  /// Menyimpan versi OTA yang diabaikan agar cek otomatis tidak menawarkannya ulang.
  Future<void> setIgnoredVersion(String version) async {
    final Database db = await (_dbHelper ?? DatabaseHelper.instance).database;
    await db.insert(
      'app_settings',
      <String, Object?>{
        'setting_key': AppConstants.keyIgnoredOtaVersion,
        'setting_value': version.trim(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Cek pembaruan otomatis saat aplikasi dibuka (senyap jika offline/gagal).
  /// Mengembalikan `null` jika tidak ada update atau versi opsional sudah diabaikan.
  Future<OtaReleaseCheckResult?> checkForAutoUpdate() async {
    try {
      final OtaReleaseCheckResult result = await checkLatestRelease();
      if (!result.hasUpdate) {
        return null;
      }
      if (!result.isMandatory) {
        final String? ignored = await getIgnoredVersion();
        if (ignored != null && ignored == result.latestVersion.trim()) {
          return null;
        }
      }
      return result;
    } catch (_) {
      return null;
    }
  }

  Future<void> openReleaseUrl(String url) async {
    if (!isTrustedReleaseUrl(url)) {
      throw const AppException(AppErrorCode.otaCheckFailed);
    }
    final Uri uri = Uri.parse(url.trim());
    bool launched;
    if (_urlLauncher != null) {
      launched = await _urlLauncher(uri);
    } else {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    }
    if (!launched) {
      throw const AppException(AppErrorCode.otaCheckFailed);
    }
  }
}
