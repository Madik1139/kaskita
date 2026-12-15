import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Menyimpan path file gambar sementara yang dibagikan dari aplikasi lain
/// hingga siap diproses oleh [FoundationWorkspaceScreen] (setelah PIN terbuka).
final StateProvider<String?> pendingSharedImagePathProvider =
    StateProvider<String?>((Ref ref) => null);

/// Jembatan native Android/iOS untuk menerima kiriman gambar dari menu Share OS.
class ShareIntentService {
  ShareIntentService._();

  static const MethodChannel _channel =
      MethodChannel('id.kaskita.app/share_intent');

  static bool _initialized = false;

  /// Mendaftarkan listener `onSharedImage` serta mengambil gambar tertunda
  /// dari cold-start (jika aplikasi dibuka lewat menu Share).
  static Future<void> initialize(
    void Function(String imagePath) onImageReceived,
  ) async {
    if (!_initialized) {
      _initialized = true;
      _channel.setMethodCallHandler((MethodCall call) async {
        if (call.method == 'onSharedImage') {
          final Object? args = call.arguments;
          if (args is String && args.trim().isNotEmpty) {
            onImageReceived(args);
          }
        }
      });
    }

    try {
      final String? initialPath =
          await _channel.invokeMethod<String>('consumePendingSharedImage');
      if (initialPath != null && initialPath.trim().isNotEmpty) {
        onImageReceived(initialPath);
      }
    } on MissingPluginException {
      // Abaikan pada platform/unit test yang tidak menyediakan channel native.
    } catch (_) {
      // Abaikan kegagalan pembacaan intent agar tidak memblokir startup aplikasi.
    }
  }
}
