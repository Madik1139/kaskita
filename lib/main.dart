import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/errors/app_exception.dart';
import 'core/errors/error_diagnostic_log.dart';
import 'core/theme/app_colors.dart';
import 'l10n/app_localizations.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Global Error Boundary agar tidak pernah menampilkan Red Screen of Death di produksi
  FlutterError.onError = (FlutterErrorDetails details) {
    ErrorDiagnosticLog.instance.record(
      source: 'FlutterError',
      error: details.exception,
      stackTrace: details.stack,
    );
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    ErrorDiagnosticLog.instance.record(
      source: 'PlatformDispatcher',
      error: error,
      stackTrace: stack,
    );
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
        isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final Color surfaceColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final Color borderColor =
        isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final Color titleColor =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final Color subtitleColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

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
