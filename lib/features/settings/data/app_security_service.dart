import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/pin_hash_helper.dart';
import '../models/settings_models.dart';

/// Layanan Keamanan Aplikasi (PIN 6 Digit di FlutterSecureStorage & Biometrik)
/// serta persistensi preferensi Tema, Bahasa, & Pengingat di SQLite `app_settings`.
class AppSecurityService {
  AppSecurityService(
    this._dbHelper, {
    FlutterSecureStorage? secureStorage,
    LocalAuthentication? localAuth,
    bool? allowSqliteFallbackForTest,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _localAuth = localAuth ?? LocalAuthentication(),
        _allowSqliteFallback = allowSqliteFallbackForTest ??
            Platform.environment.containsKey('FLUTTER_TEST');

  final DatabaseHelper _dbHelper;
  final FlutterSecureStorage _secureStorage;
  final LocalAuthentication _localAuth;
  final bool _allowSqliteFallback;

  final Stopwatch _monotonicLockoutWatch = Stopwatch();
  int _monotonicLockoutDurationMs = 0;

  static const String _keyDueReminderEnabled = 'due_reminders_enabled';
  static const String _keyFallbackPin = 'fallback_app_pin';
  static const String _keyFailedAttempts = 'pin_failed_attempts';
  static const String _keyLockoutUntilMs = 'pin_lockout_until';
  static const String _secureKeyFailedAttempts = 'kaskita_pin_failed_attempts';
  static const String _secureKeyLockoutUntilMs = 'kaskita_pin_lockout_until';
  static const int _maxFailedAttemptsBeforeLock = 5;

  /// Memuat Tema, Bahasa, visibilitas kartu saldo, dan Konfigurasi Keamanan dalam 1 kali query SQLite
  /// untuk mempercepat cold-start dan mencegah multiple sequential await.
  Future<
      ({
        ThemeMode themeMode,
        Locale locale,
        bool homeBalanceCardVisible,
        String defaultHomeSubTab,
        String calendarStartDay,
        int monthlyStartDay,
        AppSecurityConfigModel security,
      })> loadStartupSettings() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query('app_settings');
    final Map<String, String> settings = <String, String>{};
    for (final Map<String, Object?> r in rows) {
      final String? k = r['setting_key'] as String?;
      final String? v = r['setting_value'] as String?;
      if (k != null && v != null) {
        settings[k] = v;
      }
    }

    final ThemeMode themeMode = switch (settings[AppConstants.keyThemeMode]) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    final Locale locale = settings[AppConstants.keyAppLocale] == 'en'
        ? const Locale('en')
        : const Locale('id');
    final bool homeBalanceCardVisible =
        settings[AppConstants.keyHomeBalanceCardVisible] != '0';
    final String rawSubTab = settings[AppConstants.keyDefaultHomeSubTab] ?? '';
    final String defaultHomeSubTab =
        (rawSubTab == 'calendar' || rawSubTab == 'monthly')
            ? rawSubTab
            : 'daily';
    final String calendarStartDay =
        settings[AppConstants.keyCalendarStartDay] == 'sunday'
            ? 'sunday'
            : 'monday';
    final int monthlyStartDay =
        (int.tryParse(settings[AppConstants.keyMonthlyStartDay] ?? '') ?? 1)
            .clamp(1, 28);
    final AppSecurityConfigModel security =
        await _buildSecurityConfigFromMap(settings);

    return (
      themeMode: themeMode,
      locale: locale,
      homeBalanceCardVisible: homeBalanceCardVisible,
      defaultHomeSubTab: defaultHomeSubTab,
      calendarStartDay: calendarStartDay,
      monthlyStartDay: monthlyStartDay,
      security: security,
    );
  }

  Future<AppSecurityConfigModel> getSecurityConfig() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query('app_settings');
    final Map<String, String> settings = <String, String>{};
    for (final Map<String, Object?> r in rows) {
      final String? k = r['setting_key'] as String?;
      final String? v = r['setting_value'] as String?;
      if (k != null && v != null) {
        settings[k] = v;
      }
    }
    return _buildSecurityConfigFromMap(settings);
  }

  Future<AppSecurityConfigModel> _buildSecurityConfigFromMap(
    Map<String, String> settings,
  ) async {
    final bool lockEnabled = settings[AppConstants.keyAppLockEnabled] == '1';
    String? savedPin;
    bool secureStorageFailed = false;
    if (lockEnabled || settings.containsKey(_keyFallbackPin)) {
      try {
        savedPin = await _secureStorage
            .read(key: AppConstants.secureKeyAppPin)
            .timeout(const Duration(seconds: 5));
      } catch (_) {
        secureStorageFailed = true;
        savedPin = settings[_keyFallbackPin];
      }
    }

    if (lockEnabled && secureStorageFailed && savedPin == null) {
      // Fail-closed: jangan pernah menonaktifkan Kunci PIN saat Keystore gagal/timeout
      throw const AppException(AppErrorCode.databaseOperation);
    }

    final bool hasValidPin = savedPin != null &&
        (PinHashHelper.isHashed(savedPin) ||
            PinHashHelper.isValidPinFormat(savedPin));
    final bool reminderEnabled = settings[_keyDueReminderEnabled] != '0';
    final int parsedGrace = int.tryParse(
          settings[AppConstants.keyAppLockGraceSeconds] ?? '',
        ) ??
        AppConstants.defaultAppLockGraceSeconds;
    final int autoLockGraceSeconds =
        AppConstants.supportedAppLockGraceSeconds.contains(parsedGrace)
            ? parsedGrace
            : AppConstants.defaultAppLockGraceSeconds;
    final bool dailyReminderEnabled =
        settings[AppConstants.keyDailyReminderEnabled] != '0';
    final bool dailyReminderMiddayEnabled =
        settings[AppConstants.keyDailyReminderMiddayEnabled] != '0';
    final int dailyMiddayHour = (int.tryParse(
              settings[AppConstants.keyDailyReminderMiddayHour] ?? '',
            ) ??
            AppConstants.defaultDailyReminderMiddayHour)
        .clamp(0, 23);
    final int dailyMiddayMinute = (int.tryParse(
              settings[AppConstants.keyDailyReminderMiddayMinute] ?? '',
            ) ??
            AppConstants.defaultDailyReminderMiddayMinute)
        .clamp(0, 59);
    final bool dailyReminderEveningEnabled =
        settings[AppConstants.keyDailyReminderEveningEnabled] != '0';
    final int dailyHour = (int.tryParse(
              settings[AppConstants.keyDailyReminderHour] ?? '',
            ) ??
            AppConstants.defaultDailyReminderHour)
        .clamp(0, 23);
    final int dailyMinute = (int.tryParse(
              settings[AppConstants.keyDailyReminderMinute] ?? '',
            ) ??
            AppConstants.defaultDailyReminderMinute)
        .clamp(0, 59);
    final bool quickShortcutEnabled =
        settings[AppConstants.keyQuickNotificationShortcut] == '1';
    return AppSecurityConfigModel(
      appLockEnabled: lockEnabled && hasValidPin,
      hasPinConfigured: hasValidPin,
      dueRemindersEnabled: reminderEnabled,
      autoLockGraceSeconds: autoLockGraceSeconds,
      dailyReminderEnabled: dailyReminderEnabled,
      dailyReminderMiddayEnabled: dailyReminderMiddayEnabled,
      dailyReminderMiddayHour: dailyMiddayHour,
      dailyReminderMiddayMinute: dailyMiddayMinute,
      dailyReminderEveningEnabled: dailyReminderEveningEnabled,
      dailyReminderHour: dailyHour,
      dailyReminderMinute: dailyMinute,
      quickShortcutEnabled: quickShortcutEnabled,
    );
  }

  Future<void> saveQuickShortcutEnabled(bool enabled) async {
    await _setSetting(
      AppConstants.keyQuickNotificationShortcut,
      enabled ? '1' : '0',
    );
  }

  Future<void> saveDailyReminderEnabled(bool enabled) async {
    await _setSetting(
      AppConstants.keyDailyReminderEnabled,
      enabled ? '1' : '0',
    );
  }

  Future<void> saveDailyReminderMiddayEnabled(bool enabled) async {
    await _setSetting(
      AppConstants.keyDailyReminderMiddayEnabled,
      enabled ? '1' : '0',
    );
  }

  Future<void> saveDailyReminderMiddayTime(int hour, int minute) async {
    await _setSetting(
      AppConstants.keyDailyReminderMiddayHour,
      hour.clamp(0, 23).toString(),
    );
    await _setSetting(
      AppConstants.keyDailyReminderMiddayMinute,
      minute.clamp(0, 59).toString(),
    );
  }

  Future<void> saveDailyReminderEveningEnabled(bool enabled) async {
    await _setSetting(
      AppConstants.keyDailyReminderEveningEnabled,
      enabled ? '1' : '0',
    );
  }

  Future<void> saveDailyReminderTime(int hour, int minute) async {
    await _setSetting(
      AppConstants.keyDailyReminderHour,
      hour.clamp(0, 23).toString(),
    );
    await _setSetting(
      AppConstants.keyDailyReminderMinute,
      minute.clamp(0, 59).toString(),
    );
  }

  Future<void> saveAutoLockGraceSeconds(int seconds) async {
    final int safe = AppConstants.supportedAppLockGraceSeconds.contains(seconds)
        ? seconds
        : AppConstants.defaultAppLockGraceSeconds;
    await _setSetting(AppConstants.keyAppLockGraceSeconds, safe.toString());
  }

  Future<void> saveAppPin(String pin) async {
    if (!PinHashHelper.isValidPinFormat(pin)) {
      throw const AppException(AppErrorCode.pinInvalid);
    }
    final String hashed = await PinHashHelper.hashPinAsync(pin);
    await _writePinHash(hashed);
    await _resetFailedAttempts();
    await _setSetting(AppConstants.keyAppLockEnabled, '1');
  }

  Future<bool> _isLockedOut() async {
    if (_monotonicLockoutWatch.isRunning &&
        _monotonicLockoutWatch.elapsedMilliseconds <
            _monotonicLockoutDurationMs) {
      return true;
    }
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final int lockoutUntil = await _readLockoutUntilMs();
    if (lockoutUntil > nowMs) {
      final int remaining = lockoutUntil - nowMs;
      _monotonicLockoutDurationMs = remaining;
      _monotonicLockoutWatch
        ..reset()
        ..start();
      return true;
    }
    return false;
  }

  Future<bool> verifyPin(String pin) async {
    if (await _isLockedOut()) {
      throw const AppException(AppErrorCode.pinLockedTooManyAttempts);
    }
    final int nowMs = DateTime.now().millisecondsSinceEpoch;

    String? savedPin;
    try {
      savedPin = await _secureStorage.read(key: AppConstants.secureKeyAppPin);
    } catch (_) {
      if (_allowSqliteFallback) {
        savedPin = await _getSetting(_keyFallbackPin);
      } else {
        throw const AppException(AppErrorCode.databaseOperation);
      }
    }

    if (savedPin == null || !await PinHashHelper.verifyPinAsync(pin, savedPin)) {
      final int attempts = (await _readFailedAttempts()) + 1;
      await _writeFailedAttempts(attempts);
      if (attempts >= _maxFailedAttemptsBeforeLock) {
        final int exponent = math.min(attempts - _maxFailedAttemptsBeforeLock, 5);
        final int cooldownSeconds = math.min(30 * (1 << exponent), 900);
        final int cooldownMs = cooldownSeconds * 1000;
        final int nextLockUntil = nowMs + cooldownMs;
        await _writeLockoutUntilMs(nextLockUntil);
        _monotonicLockoutDurationMs = cooldownMs;
        _monotonicLockoutWatch
          ..reset()
          ..start();
        throw const AppException(AppErrorCode.pinLockedTooManyAttempts);
      }
      throw const AppException(AppErrorCode.pinInvalid);
    }

    await _resetFailedAttempts();
    if (!PinHashHelper.isLatestHash(savedPin)) {
      // Upgrade otomatis dari plaintext / v1 ke PBKDF2-HMAC-SHA256 v2
      await _writePinHash(await PinHashHelper.hashPinAsync(pin));
    }
    return true;
  }

  Future<void> disableAppLock() async {
    await _setSetting(AppConstants.keyAppLockEnabled, '0');
    await clearStoredPin();
  }

  Future<void> clearStoredPin() async {
    try {
      await _secureStorage.delete(key: AppConstants.secureKeyAppPin);
    } catch (_) {}
    await _deleteSetting(_keyFallbackPin);
    await _resetFailedAttempts();
  }

  Future<void> _writePinHash(String hashed) async {
    try {
      await _secureStorage.write(
        key: AppConstants.secureKeyAppPin,
        value: hashed,
      );
      await _deleteSetting(_keyFallbackPin);
    } catch (_) {
      if (!_allowSqliteFallback) {
        throw const AppException(AppErrorCode.databaseOperation);
      }
      // Fallback hash (bukan plaintext) khusus untuk lingkungan test tanpa keystore OS
      await _setSetting(_keyFallbackPin, hashed);
    }
  }

  Future<int> _readFailedAttempts() async {
    try {
      final String? raw =
          await _secureStorage.read(key: _secureKeyFailedAttempts);
      if (raw != null) {
        return int.tryParse(raw) ?? 0;
      }
    } catch (_) {}
    return int.tryParse((await _getSetting(_keyFailedAttempts)) ?? '') ?? 0;
  }

  Future<void> _writeFailedAttempts(int count) async {
    try {
      await _secureStorage.write(
        key: _secureKeyFailedAttempts,
        value: count.toString(),
      );
      await _deleteSetting(_keyFailedAttempts);
    } catch (_) {
      await _setSetting(_keyFailedAttempts, count.toString());
    }
  }

  Future<int> _readLockoutUntilMs() async {
    try {
      final String? raw =
          await _secureStorage.read(key: _secureKeyLockoutUntilMs);
      if (raw != null) {
        return int.tryParse(raw) ?? 0;
      }
    } catch (_) {}
    return int.tryParse((await _getSetting(_keyLockoutUntilMs)) ?? '') ?? 0;
  }

  Future<void> _writeLockoutUntilMs(int timestampMs) async {
    try {
      await _secureStorage.write(
        key: _secureKeyLockoutUntilMs,
        value: timestampMs.toString(),
      );
      await _deleteSetting(_keyLockoutUntilMs);
    } catch (_) {
      await _setSetting(_keyLockoutUntilMs, timestampMs.toString());
    }
  }

  Future<void> _resetFailedAttempts() async {
    _monotonicLockoutWatch
      ..stop()
      ..reset();
    _monotonicLockoutDurationMs = 0;
    try {
      await _secureStorage.delete(key: _secureKeyFailedAttempts);
      await _secureStorage.delete(key: _secureKeyLockoutUntilMs);
    } catch (_) {}
    await _deleteSetting(_keyFailedAttempts);
    await _deleteSetting(_keyLockoutUntilMs);
  }

  Future<void> _deleteSetting(String key) async {
    final Database db = await _dbHelper.database;
    await db.delete(
      'app_settings',
      where: 'setting_key = ?',
      whereArgs: <Object>[key],
    );
  }

  Future<void> setDueRemindersEnabled(bool enabled) async {
    await _setSetting(_keyDueReminderEnabled, enabled ? '1' : '0');
  }

  Future<bool> canCheckBiometrics() async {
    try {
      final bool isSupported = await _localAuth.isDeviceSupported();
      final bool canCheck = await _localAuth.canCheckBiometrics;
      return isSupported || canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics({required String reason}) async {
    if (await _isLockedOut()) {
      throw const AppException(AppErrorCode.pinLockedTooManyAttempts);
    }
    try {
      final bool ok = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
      );
      if (ok) {
        await _resetFailedAttempts();
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<ThemeMode> loadSavedThemeMode() async {
    final String? val = await _getSetting(AppConstants.keyThemeMode);
    switch (val) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final String str = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _setSetting(AppConstants.keyThemeMode, str);
  }

  Future<Locale> loadSavedLocale() async {
    final String? val = await _getSetting(AppConstants.keyAppLocale);
    if (val == 'en') {
      return const Locale('en');
    }
    return const Locale('id');
  }

  Future<void> saveLocale(Locale locale) async {
    await _setSetting(AppConstants.keyAppLocale, locale.languageCode);
  }

  Future<bool> loadHomeBalanceCardVisible() async {
    final String? val =
        await _getSetting(AppConstants.keyHomeBalanceCardVisible);
    return val != '0';
  }

  Future<void> saveHomeBalanceCardVisible(bool visible) async {
    await _setSetting(
      AppConstants.keyHomeBalanceCardVisible,
      visible ? '1' : '0',
    );
  }

  Future<void> saveDefaultHomeSubTab(String subTabKey) async {
    final String safe = (subTabKey == 'calendar' || subTabKey == 'monthly')
        ? subTabKey
        : 'daily';
    await _setSetting(AppConstants.keyDefaultHomeSubTab, safe);
  }

  Future<void> saveCalendarStartDay(String dayKey) async {
    final String safe = dayKey == 'sunday' ? 'sunday' : 'monday';
    await _setSetting(AppConstants.keyCalendarStartDay, safe);
  }

  Future<void> saveMonthlyStartDay(int day) async {
    final int safe = day.clamp(1, 28);
    await _setSetting(AppConstants.keyMonthlyStartDay, safe.toString());
  }

  Future<String?> _getSetting(String key) async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query(
      'app_settings',
      where: 'setting_key = ?',
      whereArgs: <Object>[key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['setting_value'] as String?;
  }

  Future<void> _setSetting(String key, String value) async {
    final Database db = await _dbHelper.database;
    await db.insert(
      'app_settings',
      <String, Object?>{
        'setting_key': key,
        'setting_value': value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

