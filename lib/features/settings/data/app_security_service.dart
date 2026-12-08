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
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _localAuth = localAuth ?? LocalAuthentication();

  final DatabaseHelper _dbHelper;
  final FlutterSecureStorage _secureStorage;
  final LocalAuthentication _localAuth;

  static const String _keyDueReminderEnabled = 'due_reminders_enabled';
  static const String _keyFallbackPin = 'fallback_app_pin';
  static const String _keyFailedAttempts = 'pin_failed_attempts';
  static const String _keyLockoutUntilMs = 'pin_lockout_until';
  static const int _maxFailedAttemptsBeforeLock = 5;

  /// Memuat Tema, Bahasa, visibilitas kartu saldo, dan Konfigurasi Keamanan dalam 1 kali query SQLite
  /// untuk mempercepat cold-start dan mencegah multiple sequential await.
  Future<
      ({
        ThemeMode themeMode,
        Locale locale,
        bool homeBalanceCardVisible,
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
    final AppSecurityConfigModel security =
        await _buildSecurityConfigFromMap(settings);

    return (
      themeMode: themeMode,
      locale: locale,
      homeBalanceCardVisible: homeBalanceCardVisible,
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
    return AppSecurityConfigModel(
      appLockEnabled: lockEnabled && hasValidPin,
      hasPinConfigured: hasValidPin,
      dueRemindersEnabled: reminderEnabled,
    );
  }

  Future<void> saveAppPin(String pin) async {
    if (!PinHashHelper.isValidPinFormat(pin)) {
      throw const AppException(AppErrorCode.pinInvalid);
    }
    final String hashed = PinHashHelper.hashPin(pin);
    await _writePinHash(hashed);
    await _resetFailedAttempts();
    await _setSetting(AppConstants.keyAppLockEnabled, '1');
  }

  Future<bool> verifyPin(String pin) async {
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final int lockoutUntil =
        int.tryParse((await _getSetting(_keyLockoutUntilMs)) ?? '') ?? 0;
    if (lockoutUntil > nowMs) {
      throw const AppException(AppErrorCode.pinLockedTooManyAttempts);
    }

    String? savedPin;
    try {
      savedPin = await _secureStorage.read(key: AppConstants.secureKeyAppPin);
    } catch (_) {
      savedPin = await _getSetting(_keyFallbackPin);
    }

    if (savedPin == null || !PinHashHelper.verifyPin(pin, savedPin)) {
      final int attempts =
          (int.tryParse((await _getSetting(_keyFailedAttempts)) ?? '') ?? 0) +
              1;
      await _setSetting(_keyFailedAttempts, attempts.toString());
      if (attempts >= _maxFailedAttemptsBeforeLock) {
        final int exponent = math.min(attempts - _maxFailedAttemptsBeforeLock, 5);
        final int cooldownSeconds = math.min(30 * (1 << exponent), 900);
        final int nextLockUntil = nowMs + (cooldownSeconds * 1000);
        await _setSetting(_keyLockoutUntilMs, nextLockUntil.toString());
        throw const AppException(AppErrorCode.pinLockedTooManyAttempts);
      }
      throw const AppException(AppErrorCode.pinInvalid);
    }

    await _resetFailedAttempts();
    if (!PinHashHelper.isHashed(savedPin)) {
      // Upgrade otomatis dari format plaintext lama ke salted hash
      await _writePinHash(PinHashHelper.hashPin(pin));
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
      // Fallback hash (bukan plaintext) untuk lingkungan test/desktop tanpa keystore OS
      await _setSetting(_keyFallbackPin, hashed);
    }
  }

  Future<void> _resetFailedAttempts() async {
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
    try {
      return await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
      );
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

