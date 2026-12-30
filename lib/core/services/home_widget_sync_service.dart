import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/currency_formatter.dart';

/// Menyimpan aksi pintasan cepat tertunda (dari Home Screen Widget / Notifikasi Cepat),
/// misal `'record'`, sampai aplikasi selesai terbuka / lolos kunci PIN.
final StateProvider<String?> pendingQuickActionProvider =
    StateProvider<String?>((Ref ref) => null);

/// Layanan jembatan native untuk sinkronisasi Android Home Screen Widget
/// serta penanganan deep-link pintasan `+ Catat`.
class HomeWidgetSyncService {
  HomeWidgetSyncService._();

  static const MethodChannel _channel =
      MethodChannel('id.kaskita.app/home_widget');

  static bool _initialized = false;

  /// Mendaftarkan listener `onQuickAction` dari Home Screen Widget Android
  /// serta memeriksa apakah ada aksi tertunda saat cold-start.
  static Future<void> initialize(
    void Function(String action) onQuickAction,
  ) async {
    if (!_initialized) {
      _initialized = true;
      _channel.setMethodCallHandler((MethodCall call) async {
        if (call.method == 'onQuickAction') {
          final Object? arg = call.arguments;
          if (arg is String && arg.trim().isNotEmpty) {
            onQuickAction(arg.trim());
          }
        }
      });
    }
    try {
      final String? pending =
          await _channel.invokeMethod<String>('consumePendingQuickAction');
      if (pending != null && pending.trim().isNotEmpty) {
        onQuickAction(pending.trim());
      }
    } on MissingPluginException {
      // Aman di iOS/desktop/unit test
    } catch (_) {}
  }

  /// Menyusun payload teks ringkasan untuk Home Screen Widget (mematuhi privasi PIN).
  static Map<String, String> buildPayload({
    required int walletBalance,
    required int safeToSpend,
    required bool appLockEnabled,
    required String languageCode,
  }) {
    final bool isEn = languageCode.toLowerCase().startsWith('en');
    final String title =
        isEn ? 'KASKITA • WALLET BALANCE' : 'KASKITA • SALDO DOMPET';
    final String quickAddLabel = isEn ? '+ Record' : '+ Catat';

    if (appLockEnabled) {
      return <String, String>{
        'title': title,
        'balance': isEn ? 'Locked (PIN)' : 'Terkunci (PIN)',
        'safeText': isEn
            ? 'Unlock KasKita to view balance'
            : 'Buka KasKita untuk melihat saldo',
        'quickAddLabel': quickAddLabel,
      };
    }

    final String balText = CurrencyFormatter.format(walletBalance);
    final String safePrefix = isEn ? 'Safe Funds' : 'Dana Aman';
    final String safeText =
        '$safePrefix: ${CurrencyFormatter.format(safeToSpend)}';

    return <String, String>{
      'title': title,
      'balance': balText,
      'safeText': safeText,
      'quickAddLabel': quickAddLabel,
    };
  }

  /// Mendorong ringkasan saldo terbaru ke Android AppWidget secara aman.
  static Future<bool> syncSummary({
    required int walletBalance,
    required int safeToSpend,
    required bool appLockEnabled,
    required String languageCode,
  }) async {
    final Map<String, String> payload = buildPayload(
      walletBalance: walletBalance,
      safeToSpend: safeToSpend,
      appLockEnabled: appLockEnabled,
      languageCode: languageCode,
    );
    try {
      final bool? ok =
          await _channel.invokeMethod<bool>('updateWidgetSummary', payload);
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
