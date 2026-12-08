import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../../core/errors/app_exception.dart';

/// Layanan Speech-to-Text berbasis mesin pengenalan suara bawaan perangkat
/// (Android SpeechRecognizer / iOS SFSpeechRecognizer) tanpa backend server.
class VoiceInputService {
  VoiceInputService({SpeechToText? speechToText})
      : _speech = speechToText ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;

  bool get isListening => _speech.isListening;

  /// Memastikan mesin speech-to-text siap dipakai dan izin mikrofon diberikan.
  Future<bool> ensureInitialized({
    ValueChanged<String>? onStatus,
    ValueChanged<String>? onError,
  }) async {
    if (_initialized && _speech.isAvailable) {
      return true;
    }
    try {
      final bool available = await _speech.initialize(
        onStatus: onStatus,
        onError: (SpeechRecognitionError err) {
          onError?.call(err.errorMsg);
        },
      );
      _initialized = available;
      return available;
    } on PlatformException catch (e) {
      final String code = e.code.toLowerCase();
      if (code.contains('permission') || code.contains('denied')) {
        throw const AppException(AppErrorCode.voicePermissionDenied);
      }
      throw const AppException(AppErrorCode.voiceInputUnavailable);
    } catch (_) {
      throw const AppException(AppErrorCode.voiceInputUnavailable);
    }
  }

  /// Memilih locale terbaik sesuai bahasa aktif aplikasi (`id` -> `id_ID`, `en` -> `en_US`).
  Future<String?> _resolveLocaleId(String languageCode) async {
    try {
      final List<LocaleName> locales = await _speech.locales();
      if (locales.isEmpty) {
        return languageCode.toLowerCase().startsWith('en') ? 'en_US' : 'id_ID';
      }
      final String targetPrefix =
          languageCode.toLowerCase().startsWith('en') ? 'en' : 'id';
      for (final LocaleName loc in locales) {
        final String normalized = loc.localeId.toLowerCase();
        if (normalized == '${targetPrefix}_id' ||
            normalized == '${targetPrefix}_us' ||
            normalized.startsWith('${targetPrefix}_') ||
            normalized.startsWith('$targetPrefix-')) {
          return loc.localeId;
        }
      }
      final LocaleName? systemLocale = await _speech.systemLocale();
      return systemLocale?.localeId;
    } catch (_) {
      return languageCode.toLowerCase().startsWith('en') ? 'en_US' : 'id_ID';
    }
  }

  /// Memulai sesi perekaman suara dan mengirimkan teks parsial/final secara real-time.
  Future<void> startListening({
    required String languageCode,
    required void Function(String recognizedWords, bool isFinal) onResult,
    ValueChanged<double>? onSoundLevelChange,
    ValueChanged<String>? onStatus,
    ValueChanged<String>? onError,
  }) async {
    final bool ready = await ensureInitialized(
      onStatus: onStatus,
      onError: onError,
    );
    if (!ready) {
      final bool hasPerm = await _speech.hasPermission;
      if (!hasPerm) {
        throw const AppException(AppErrorCode.voicePermissionDenied);
      }
      throw const AppException(AppErrorCode.voiceInputUnavailable);
    }

    final String? localeId = await _resolveLocaleId(languageCode);
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.dictation,
      ),
      onSoundLevelChange: onSoundLevelChange,
      onResult: (SpeechRecognitionResult result) {
        onResult(result.recognizedWords, result.finalResult);
      },
    );
  }

  Future<void> stopListening() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }

  Future<void> cancelListening() async {
    if (_speech.isListening) {
      await _speech.cancel();
    }
  }
}
