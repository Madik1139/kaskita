import 'package:equatable/equatable.dart';
import '../../../core/constants/app_constants.dart';

class AppSecurityConfigModel extends Equatable {
  const AppSecurityConfigModel({
    required this.appLockEnabled,
    required this.hasPinConfigured,
    required this.dueRemindersEnabled,
    this.autoLockGraceSeconds = AppConstants.defaultAppLockGraceSeconds,
    this.dailyReminderEnabled = true,
    this.dailyReminderMiddayEnabled = true,
    this.dailyReminderMiddayHour = AppConstants.defaultDailyReminderMiddayHour,
    this.dailyReminderMiddayMinute =
        AppConstants.defaultDailyReminderMiddayMinute,
    this.dailyReminderEveningEnabled = true,
    this.dailyReminderHour = AppConstants.defaultDailyReminderHour,
    this.dailyReminderMinute = AppConstants.defaultDailyReminderMinute,
    this.quickShortcutEnabled = false,
  });

  final bool appLockEnabled;
  final bool hasPinConfigured;
  final bool dueRemindersEnabled;
  final int autoLockGraceSeconds;
  final bool dailyReminderEnabled;
  final bool dailyReminderMiddayEnabled;
  final int dailyReminderMiddayHour;
  final int dailyReminderMiddayMinute;
  final bool dailyReminderEveningEnabled;
  final int dailyReminderHour;
  final int dailyReminderMinute;
  final bool quickShortcutEnabled;

  @override
  List<Object?> get props => <Object?>[
        appLockEnabled,
        hasPinConfigured,
        dueRemindersEnabled,
        autoLockGraceSeconds,
        dailyReminderEnabled,
        dailyReminderMiddayEnabled,
        dailyReminderMiddayHour,
        dailyReminderMiddayMinute,
        dailyReminderEveningEnabled,
        dailyReminderHour,
        dailyReminderMinute,
        quickShortcutEnabled,
      ];
}

/// Konfigurasi Asisten AI BYOK (Bring Your Own Key) dengan API key terenkripsi.
class AiConfigModel extends Equatable {
  const AiConfigModel({
    required this.enabled,
    required this.hasApiKey,
    required this.maskedApiKey,
    required this.model,
  });

  final bool enabled;
  final bool hasApiKey;
  final String maskedApiKey;
  final String model;

  /// Mode AI aktif hanya jika pengguna menyalakan toggle DAN memiliki API key tersimpan.
  bool get isActive => enabled && hasApiKey;

  @override
  List<Object?> get props => <Object?>[
        enabled,
        hasApiKey,
        maskedApiKey,
        model,
      ];
}

class OtaReleaseCheckResult extends Equatable {
  const OtaReleaseCheckResult({
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseUrl,
    required this.hasUpdate,
    this.downloadUrl,
    this.releaseNotes = '',
    this.isMandatory = false,
    this.minSupportedVersion,
  });

  final String currentVersion;
  final String latestVersion;
  final String releaseUrl;
  final bool hasUpdate;
  final String? downloadUrl;
  final String releaseNotes;
  final bool isMandatory;
  final String? minSupportedVersion;

  /// Membandingkan dua string versi semantik (`v1.2.0+10` vs `1.1.1`),
  /// dengan pemisahan sufiks pre-release (`-rc2`, `-beta.1`) agar pre-release
  /// tidak dianggap lebih baru dari rilis stabil dengan angka utama sama.
  static bool isNewerVersion(String latestRaw, String currentRaw) {
    final List<int> latest = _parseVersionTuple(latestRaw);
    final List<int> current = _parseVersionTuple(currentRaw);
    for (int i = 0; i < 3; i++) {
      if (latest[i] > current[i]) {
        return true;
      }
      if (latest[i] < current[i]) {
        return false;
      }
    }
    return !_isPreRelease(latestRaw) && _isPreRelease(currentRaw);
  }

  static bool _isPreRelease(String raw) {
    final String withoutBuild =
        raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
    return withoutBuild.contains('-');
  }

  static List<int> _parseVersionTuple(String raw) {
    final String cleaned = raw
        .trim()
        .replaceFirst(RegExp(r'^[vV]'), '')
        .split('+')
        .first
        .split('-')
        .first;
    final List<String> parts = cleaned.split('.');
    return List<int>.generate(3, (int i) {
      if (i >= parts.length) {
        return 0;
      }
      return int.tryParse(parts[i].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    });
  }

  @override
  List<Object?> get props => <Object?>[
        currentVersion,
        latestVersion,
        releaseUrl,
        hasUpdate,
        downloadUrl,
        releaseNotes,
        isMandatory,
        minSupportedVersion,
      ];
}

/// Progres unduhan berkas APK pembaruan di dalam aplikasi.
class OtaDownloadProgress extends Equatable {
  const OtaDownloadProgress({
    required this.receivedBytes,
    required this.totalBytes,
  });

  final int receivedBytes;
  final int totalBytes;

  /// Rasio 0.0–1.0 bila ukuran total tersedia dari server (`Content-Length`).
  double? get fraction {
    if (totalBytes <= 0) {
      return null;
    }
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  /// Persentase bulat 0–100 bila ukuran total tersedia.
  int? get percent {
    final double? value = fraction;
    if (value == null) {
      return null;
    }
    return (value * 100).round().clamp(0, 100);
  }

  @override
  List<Object?> get props => <Object?>[receivedBytes, totalBytes];
}

/// Hasil pemanggilan Android Package Installer untuk berkas APK hasil unduhan.
enum OtaInstallLaunchResult {
  launched,
  permissionRequired,
  failed,
}

