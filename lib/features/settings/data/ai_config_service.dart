import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite/sqflite.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/errors/app_exception.dart';
import '../models/settings_models.dart';

/// Layanan penyimpanan konfigurasi AI BYOK (Bring Your Own Key).
///
/// API Key pengguna disimpan secara eksklusif di `FlutterSecureStorage`
/// (terenkripsi oleh Android Keystore / iOS Keychain) dan tidak pernah ditulis
/// ke tabel SQLite sehingga aman dari kebocoran file backup `.json`/`.db`/`.zip`.
class AiConfigService {
  AiConfigService(
    this._dbHelper, {
    FlutterSecureStorage? secureStorage,
    Future<bool> Function(Uri uri)? urlLauncher,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _urlLauncher = urlLauncher;

  final DatabaseHelper _dbHelper;
  final FlutterSecureStorage _secureStorage;
  final Future<bool> Function(Uri uri)? _urlLauncher;

  /// Menyamarkan API key untuk tampilan UI (misal `AIza••••••••7xYz`).
  static String maskApiKey(String? rawKey) {
    final String key = (rawKey ?? '').trim();
    if (key.isEmpty) {
      return '';
    }
    if (key.length <= 8) {
      return '••••••••';
    }
    return '${key.substring(0, 4)}••••••••${key.substring(key.length - 4)}';
  }

  /// Validasi dasar format Gemini API Key sebelum dikirim/disimpan.
  /// Mendukung format lama (`AIza...`) maupun format baru Google AI Studio (`AQ....`).
  static bool isPlausibleApiKey(String rawKey) {
    final String trimmed = rawKey.trim();
    return trimmed.length >= 20 &&
        !RegExp(r'\s').hasMatch(trimmed) &&
        RegExp(r'^[A-Za-z0-9_.\-]+$').hasMatch(trimmed);
  }

  Future<AiConfigModel> loadConfig() async {
    final String? enabledRaw =
        await _getSetting(AppConstants.keyAiAssistantEnabled);
    final String? modelRaw = await _getSetting(AppConstants.keyAiGeminiModel);
    final String? apiKey = await getApiKey();

    final String resolvedModel =
        (modelRaw != null && AppConstants.supportedGeminiModels.contains(modelRaw))
            ? modelRaw
            : AppConstants.defaultGeminiModel;
    final bool hasKey = apiKey != null && apiKey.isNotEmpty;
    final bool enabled = enabledRaw == '1' && hasKey;

    return AiConfigModel(
      enabled: enabled,
      hasApiKey: hasKey,
      maskedApiKey: maskApiKey(apiKey),
      model: resolvedModel,
    );
  }

  Future<String?> getApiKey() async {
    try {
      final String? value = await _secureStorage
          .read(key: AppConstants.secureKeyGeminiApiKey)
          .timeout(const Duration(seconds: 5));
      final String trimmed = (value ?? '').trim();
      return trimmed.isNotEmpty ? trimmed : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveApiKey(String rawKey, {String? model}) async {
    final String trimmed = rawKey.trim();
    if (!isPlausibleApiKey(trimmed)) {
      throw const AppException(AppErrorCode.aiApiKeyInvalid);
    }
    try {
      await _secureStorage.write(
        key: AppConstants.secureKeyGeminiApiKey,
        value: trimmed,
      );
    } catch (_) {
      throw const AppException(AppErrorCode.databaseOperation);
    }
    if (model != null && AppConstants.supportedGeminiModels.contains(model)) {
      await _setSetting(AppConstants.keyAiGeminiModel, model);
    }
    await _setSetting(AppConstants.keyAiAssistantEnabled, '1');
  }

  Future<void> clearApiKey() async {
    try {
      await _secureStorage.delete(key: AppConstants.secureKeyGeminiApiKey);
    } catch (_) {}
    await _setSetting(AppConstants.keyAiAssistantEnabled, '0');
  }

  Future<void> setEnabled(bool enabled) async {
    await _setSetting(AppConstants.keyAiAssistantEnabled, enabled ? '1' : '0');
  }

  Future<void> setModel(String model) async {
    if (!AppConstants.supportedGeminiModels.contains(model)) {
      return;
    }
    await _setSetting(AppConstants.keyAiGeminiModel, model);
  }

  Future<void> openGoogleAiStudio() async {
    final Uri uri = Uri.parse(AppConstants.googleAiStudioApiKeyUrl);
    if (_urlLauncher != null) {
      await _urlLauncher(uri);
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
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
