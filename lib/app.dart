import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_constants.dart';
import 'core/presentation/foundation_workspace_screen.dart';
import 'core/providers/app_preferences_provider.dart';
import 'core/theme/app_theme.dart';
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
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => const FoundationWorkspaceScreen(),
      data: (AppSecurityConfigModel config) =>
          (config.appLockEnabled && isLocked)
              ? const PinLockOverlay()
              : const FoundationWorkspaceScreen(),
    );
  }
}
