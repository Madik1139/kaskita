import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'core/constants/app_constants.dart';
import 'core/errors/app_exception.dart';
import 'core/presentation/foundation_workspace_screen.dart';
import 'core/providers/app_preferences_provider.dart';
import 'core/providers/share_intent_provider.dart';
import 'core/services/home_widget_sync_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/localization_helper.dart';
import 'features/settings/data/backup_restore_service.dart';
import 'features/settings/data/notification_reminder_service.dart';
import 'features/settings/models/settings_models.dart';
import 'features/settings/presentation/widgets/pin_lock_and_setup_views.dart';
import 'features/settings/providers/settings_provider.dart';
import 'l10n/app_localizations.dart';

class KasKitaApp extends ConsumerStatefulWidget {
  const KasKitaApp({super.key});

  @override
  ConsumerState<KasKitaApp> createState() => _KasKitaAppState();
}

class _KasKitaAppState extends ConsumerState<KasKitaApp>
    with WidgetsBindingObserver {
  static const MethodChannel _privacyChannel =
      MethodChannel('id.kaskita.app/privacy');

  bool _showPrivacyCurtain = false;
  bool? _lastSecureFlag;
  final Stopwatch _pausedStopwatch = Stopwatch();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(BackupRestoreService.cleanupStaleTempFiles());
    unawaited(
      ShareIntentService.initialize((String imagePath) {
        if (!mounted) return;
        ref.read(pendingSharedImagePathProvider.notifier).state = imagePath;
      }),
    );
    NotificationReminderService.setQuickRecordCallback(() {
      if (!mounted) return;
      ref.read(pendingQuickActionProvider.notifier).state = 'record';
    });
    unawaited(
      HomeWidgetSyncService.initialize((String action) {
        if (!mounted) return;
        ref.read(pendingQuickActionProvider.notifier).state = action;
      }),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _syncAndroidSecureFlag(bool enabled) {
    if (_lastSecureFlag == enabled) {
      return;
    }
    _lastSecureFlag = enabled;
    unawaited(
      _privacyChannel
          .invokeMethod<void>(
            'setSecureFlag',
            <String, Object>{'enabled': enabled},
          )
          .catchError((Object _) {}),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final AppSecurityConfigModel? config =
        ref.read(settingsProvider).valueOrNull;
    final bool lockEnabled = config?.appLockEnabled ?? false;
    final int graceSeconds =
        config?.autoLockGraceSeconds ?? AppConstants.defaultAppLockGraceSeconds;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (lockEnabled && !_showPrivacyCurtain) {
        setState(() => _showPrivacyCurtain = true);
      }
      if (state == AppLifecycleState.paused && lockEnabled) {
        if (graceSeconds <= 0) {
          ref.read(isAppLockedProvider.notifier).state = true;
          _pausedStopwatch
            ..stop()
            ..reset();
        } else if (!_pausedStopwatch.isRunning) {
          _pausedStopwatch
            ..reset()
            ..start();
        }
      }
    } else if (state == AppLifecycleState.resumed) {
      if (lockEnabled && _pausedStopwatch.isRunning) {
        final int elapsedSeconds = _pausedStopwatch.elapsed.inSeconds;
        _pausedStopwatch
          ..stop()
          ..reset();
        if (elapsedSeconds >= graceSeconds) {
          ref.read(isAppLockedProvider.notifier).state = true;
        }
      }
      if (_showPrivacyCurtain) {
        setState(() => _showPrivacyCurtain = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mulai muat konfigurasi keamanan & preferensi sejak frame pertama (paralel dengan Localizations)
    final AsyncValue<AppSecurityConfigModel> settingsAsync =
        ref.watch(settingsProvider);
    final bool lockEnabled = settingsAsync.valueOrNull?.appLockEnabled ?? false;
    _syncAndroidSecureFlag(lockEnabled);

    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final Locale currentLocale = ref.watch(appLocaleProvider);

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: currentLocale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Pasang overlay keamanan & tirai privasi di MaterialApp.builder agar menutupi
      // seluruh tumpukan Navigator (pushed route & modal bottom sheet).
      builder: (BuildContext context, Widget? child) => _AppSessionLockOverlay(
        showPrivacyCurtain: _showPrivacyCurtain,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const _AppSecurityGate(),
    );
  }
}

class _AppSecurityGate extends ConsumerWidget {
  const _AppSecurityGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AppSecurityConfigModel> settingsAsync =
        ref.watch(settingsProvider);

    return settingsAsync.when(
      loading: () => Scaffold(
        backgroundColor: AppColors.background(context),
        body: Center(
          child: CircularProgressIndicator(
            semanticsLabel: context.l10n.loadingDataSemantics,
          ),
        ),
      ),
      error: (Object error, StackTrace _) => _SecurityErrorFailClosedView(
        error: error,
        onRetry: () => ref.read(settingsProvider.notifier).refresh(),
      ),
      // Penguncian PIN ditangani terpusat oleh `_AppSessionLockOverlay` di
      // `MaterialApp.builder` agar tidak me-mount dua `PinLockOverlay` sekaligus.
      data: (AppSecurityConfigModel _) => const FoundationWorkspaceScreen(),
    );
  }
}

class _AppSessionLockOverlay extends ConsumerWidget {
  const _AppSessionLockOverlay({
    required this.child,
    required this.showPrivacyCurtain,
  });

  final Widget child;
  final bool showPrivacyCurtain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSecurityConfigModel? config =
        ref.watch(settingsProvider).valueOrNull;
    final bool isLocked = ref.watch(isAppLockedProvider);
    final bool shouldOverlayLock = (config?.appLockEnabled ?? false) && isLocked;

    if (!shouldOverlayLock && !showPrivacyCurtain) {
      return child;
    }

    return Stack(
      children: <Widget>[
        FocusScope(
          canRequestFocus: false,
          child: ExcludeSemantics(
            child: AbsorbPointer(
              child: child,
            ),
          ),
        ),
        Positioned.fill(
          child: shouldOverlayLock
              ? const PinLockOverlay()
              : const _PrivacyCurtainOverlay(),
        ),
      ],
    );
  }
}

class _PrivacyCurtainOverlay extends StatelessWidget {
  const _PrivacyCurtainOverlay();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background(context),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              LucideIcons.shieldCheck,
              size: 44,
              color: AppColors.accent(context),
            ),
            const SizedBox(height: 12),
            Text(
              AppConstants.appName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
      ),
    );
  }
}

class _SecurityErrorFailClosedView extends StatelessWidget {
  const _SecurityErrorFailClosedView({
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.background(context),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  LucideIcons.shieldAlert,
                  size: 36,
                  color: AppColors.negative(context),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.lockScreenTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  AppException.resolveError(error, l10n),
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(LucideIcons.refreshCw, size: 16),
                  label: Text(l10n.tryAgainBtn),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
