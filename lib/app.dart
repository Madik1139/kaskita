import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'core/constants/app_constants.dart';
import 'core/errors/app_exception.dart';
import 'core/presentation/foundation_workspace_screen.dart';
import 'core/providers/app_preferences_provider.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/localization_helper.dart';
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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final bool lockEnabled =
          ref.read(settingsProvider).valueOrNull?.appLockEnabled ?? false;
      if (lockEnabled) {
        ref.read(isAppLockedProvider.notifier).state = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mulai muat konfigurasi keamanan & preferensi sejak frame pertama (paralel dengan Localizations)
    ref.watch(settingsProvider);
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
      // Pasang overlay keamanan di MaterialApp.builder agar saat sesi terkunci ulang
      // di tengah pemakaian, PinLockOverlay menutupi seluruh Navigator (pushed route & sheet).
      builder: (BuildContext context, Widget? child) => _AppSessionLockOverlay(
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
    final bool isLocked = ref.watch(isAppLockedProvider);

    return settingsAsync.when(
      loading: () => Scaffold(
        backgroundColor: AppColors.background(context),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (Object error, StackTrace _) => _SecurityErrorFailClosedView(
        error: error,
        onRetry: () => ref.read(settingsProvider.notifier).refresh(),
      ),
      data: (AppSecurityConfigModel config) =>
          (config.appLockEnabled && isLocked)
              ? const PinLockOverlay()
              : const FoundationWorkspaceScreen(),
    );
  }
}

class _AppSessionLockOverlay extends ConsumerWidget {
  const _AppSessionLockOverlay({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSecurityConfigModel? config =
        ref.watch(settingsProvider).valueOrNull;
    final bool isLocked = ref.watch(isAppLockedProvider);
    final bool shouldOverlay = (config?.appLockEnabled ?? false) && isLocked;

    if (!shouldOverlay) {
      return child;
    }

    return Stack(
      children: <Widget>[
        ExcludeSemantics(
          child: AbsorbPointer(
            child: child,
          ),
        ),
        const Positioned.fill(child: PinLockOverlay()),
      ],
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
