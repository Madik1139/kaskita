import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/errors/app_exception.dart';
import 'l10n/app_localizations.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Global Error Boundary agar tidak pernah menampilkan Red Screen of Death di produksi
  FlutterError.onError = (FlutterErrorDetails details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    return true;
  };

  ErrorWidget.builder = (FlutterErrorDetails details) {
    final String sysLang =
        PlatformDispatcher.instance.locale.languageCode;
    final bool isDark =
        PlatformDispatcher.instance.platformBrightness == Brightness.dark;
    final AppLocalizations l10n = AppException.fallbackL10n(sysLang);
    final String localizedError =
        AppException.resolveError(details.exception, l10n);

    final Color bgColor =
        isDark ? const Color(0xFF0E1014) : const Color(0xFFF7F6F2);
    final Color surfaceColor =
        isDark ? const Color(0xFF161920) : Colors.white;
    final Color borderColor =
        isDark ? const Color(0xFF282E3A) : const Color(0xFFE4E2DD);
    final Color titleColor =
        isDark ? const Color(0xFFF3F4F6) : const Color(0xFF141518);
    final Color subtitleColor =
        isDark ? const Color(0xFF9CA3AF) : const Color(0xFF686B73);

    return Material(
      color: bgColor,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  l10n.errUnexpectedUiTitle,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  localizedError,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: subtitleColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  };

  runApp(
    const ProviderScope(
      child: KasKitaApp(),
    ),
  );
}
