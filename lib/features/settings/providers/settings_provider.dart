import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/providers/app_preferences_provider.dart';
import '../../../core/providers/ledger_overview_provider.dart';
import '../../debts/providers/debt_provider.dart';
import '../../reports/providers/report_provider.dart';
import '../../transactions/providers/recurring_provider.dart';
import '../../transactions/providers/tag_provider.dart';
import '../../transactions/providers/template_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../wallets/providers/category_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../data/app_security_service.dart';
import '../data/backup_restore_service.dart';
import '../data/notification_reminder_service.dart';
import '../data/ota_apk_installer_service.dart';
import '../data/ota_update_service.dart';
import '../models/settings_models.dart';

final Provider<BackupRestoreService> backupRestoreServiceProvider =
    Provider<BackupRestoreService>(
  (Ref ref) => BackupRestoreService(
    DatabaseHelper.instance,
    receiptStorage: ref.read(receiptStorageServiceProvider),
  ),
);

final Provider<AppSecurityService> appSecurityServiceProvider =
    Provider<AppSecurityService>(
  (Ref ref) => AppSecurityService(DatabaseHelper.instance),
);

final Provider<NotificationReminderService> notificationReminderServiceProvider =
    Provider<NotificationReminderService>(
  (Ref ref) => NotificationReminderService(DatabaseHelper.instance),
);

final Provider<OtaUpdateService> otaUpdateServiceProvider =
    Provider<OtaUpdateService>((Ref ref) => const OtaUpdateService());

final Provider<OtaApkInstallerService> otaApkInstallerServiceProvider =
    Provider<OtaApkInstallerService>(
  (Ref ref) => const OtaApkInstallerService(),
);

/// Menandakan apakah sesi aplikasi saat ini terkunci (default `true` agar
/// cold-start tidak pernah membocorkan layar utama sebelum verifikasi PIN).
final StateProvider<bool> isAppLockedProvider =
    StateProvider<bool>((Ref ref) => true);

final AsyncNotifierProvider<SettingsNotifier, AppSecurityConfigModel>
    settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSecurityConfigModel>(
  SettingsNotifier.new,
);

class SettingsNotifier extends AsyncNotifier<AppSecurityConfigModel> {
  bool _syncedInitialPreferences = false;
  bool _userOverrodeTheme = false;
  bool _userOverrodeLocale = false;
  bool _userOverrodeHomeBalanceVisibility = false;
  bool _userOverrodeDefaultHomeSubTab = false;
  bool _userOverrodeCalendarStartDay = false;
  bool _userOverrodeMonthlyStartDay = false;

  @override
  Future<AppSecurityConfigModel> build() async {
    final AppSecurityService security = ref.read(appSecurityServiceProvider);
    final ({
      ThemeMode themeMode,
      Locale locale,
      bool homeBalanceCardVisible,
      String defaultHomeSubTab,
      String calendarStartDay,
      int monthlyStartDay,
      AppSecurityConfigModel security,
    }) startup = await security.loadStartupSettings();

    if (!_syncedInitialPreferences) {
      _syncedInitialPreferences = true;
      if (!_userOverrodeTheme) {
        ref.read(themeModeProvider.notifier).state = startup.themeMode;
      }
      if (!_userOverrodeLocale) {
        ref.read(appLocaleProvider.notifier).state = startup.locale;
      }
      if (!_userOverrodeHomeBalanceVisibility) {
        ref.read(homeBalanceCardVisibleProvider.notifier).state =
            startup.homeBalanceCardVisible;
      }
      if (!_userOverrodeDefaultHomeSubTab) {
        ref.read(defaultHomeSubTabProvider.notifier).state =
            startup.defaultHomeSubTab;
        ref.read(selectedLedgerSubTabProvider.notifier).state =
            switch (startup.defaultHomeSubTab) {
          'calendar' => LedgerViewSubTab.calendar,
          'monthly' => LedgerViewSubTab.monthly,
          _ => LedgerViewSubTab.daily,
        };
      }
      if (!_userOverrodeCalendarStartDay) {
        ref.read(calendarStartDayProvider.notifier).state =
            startup.calendarStartDay == 'sunday'
                ? CalendarStartDay.sunday
                : CalendarStartDay.monday;
      }
      if (!_userOverrodeMonthlyStartDay) {
        ref.read(monthlyStartDayProvider.notifier).state =
            startup.monthlyStartDay;
      }
      unawaited(
        ref
            .read(notificationReminderServiceProvider)
            .syncIfEnabled(languageCode: startup.locale.languageCode)
            .catchError((_) => 0),
      );
    }

    return startup.security;
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(appSecurityServiceProvider).getSecurityConfig(),
    );
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    _userOverrodeTheme = true;
    _syncedInitialPreferences = true;
    ref.read(themeModeProvider.notifier).state = mode;
    await ref.read(appSecurityServiceProvider).saveThemeMode(mode);
  }

  Future<void> saveLocale(Locale locale) async {
    _userOverrodeLocale = true;
    _syncedInitialPreferences = true;
    ref.read(appLocaleProvider.notifier).state = locale;
    await ref.read(appSecurityServiceProvider).saveLocale(locale);
    try {
      await ref
          .read(notificationReminderServiceProvider)
          .syncIfEnabled(languageCode: locale.languageCode);
    } catch (_) {}
  }

  Future<void> setHomeBalanceCardVisible(bool visible) async {
    _userOverrodeHomeBalanceVisibility = true;
    _syncedInitialPreferences = true;
    ref.read(homeBalanceCardVisibleProvider.notifier).state = visible;
    await ref
        .read(appSecurityServiceProvider)
        .saveHomeBalanceCardVisible(visible);
  }

  Future<void> toggleHomeBalanceCardVisible() async {
    final bool current = ref.read(homeBalanceCardVisibleProvider);
    await setHomeBalanceCardVisible(!current);
  }

  Future<void> saveDefaultHomeSubTab(String subTabKey) async {
    _userOverrodeDefaultHomeSubTab = true;
    _syncedInitialPreferences = true;
    final String safe = (subTabKey == 'calendar' || subTabKey == 'monthly')
        ? subTabKey
        : 'daily';
    ref.read(defaultHomeSubTabProvider.notifier).state = safe;
    ref.read(selectedLedgerSubTabProvider.notifier).state = switch (safe) {
      'calendar' => LedgerViewSubTab.calendar,
      'monthly' => LedgerViewSubTab.monthly,
      _ => LedgerViewSubTab.daily,
    };
    await ref.read(appSecurityServiceProvider).saveDefaultHomeSubTab(safe);
  }

  Future<void> saveCalendarStartDay(CalendarStartDay day) async {
    _userOverrodeCalendarStartDay = true;
    _syncedInitialPreferences = true;
    ref.read(calendarStartDayProvider.notifier).state = day;
    await ref.read(appSecurityServiceProvider).saveCalendarStartDay(
          day == CalendarStartDay.sunday ? 'sunday' : 'monday',
        );
  }

  Future<void> saveMonthlyStartDay(int day) async {
    _userOverrodeMonthlyStartDay = true;
    _syncedInitialPreferences = true;
    final int safe = day.clamp(1, 28);
    ref.read(monthlyStartDayProvider.notifier).state = safe;
    await ref.read(appSecurityServiceProvider).saveMonthlyStartDay(safe);
    ref.invalidate(reportsProvider);
  }

  Future<void> enablePinLock(String pin) async {
    await ref.read(appSecurityServiceProvider).saveAppPin(pin);
    ref.read(isAppLockedProvider.notifier).state = false;
    await refresh();
    try {
      await ref.read(notificationReminderServiceProvider).syncIfEnabled(
            languageCode: ref.read(appLocaleProvider).languageCode,
          );
    } catch (_) {}
  }

  Future<bool> verifyCurrentPin(String pin) =>
      ref.read(appSecurityServiceProvider).verifyPin(pin);

  Future<void> saveAutoLockGraceSeconds(int seconds) async {
    await ref.read(appSecurityServiceProvider).saveAutoLockGraceSeconds(seconds);
    await refresh();
  }

  Future<bool> setDailyReminder(bool enabled, String languageCode) async {
    await ref.read(appSecurityServiceProvider).saveDailyReminderEnabled(enabled);
    await refresh();
    await ref
        .read(notificationReminderServiceProvider)
        .syncIfEnabled(languageCode: languageCode);
    return ref.read(notificationReminderServiceProvider).isPermissionGranted;
  }

  Future<bool> setDailyReminderMiddayEnabled(
    bool enabled,
    String languageCode,
  ) async {
    await ref
        .read(appSecurityServiceProvider)
        .saveDailyReminderMiddayEnabled(enabled);
    await refresh();
    await ref
        .read(notificationReminderServiceProvider)
        .syncIfEnabled(languageCode: languageCode);
    return ref.read(notificationReminderServiceProvider).isPermissionGranted;
  }

  Future<void> setDailyReminderMiddayTime(
    int hour,
    int minute,
    String languageCode,
  ) async {
    await ref
        .read(appSecurityServiceProvider)
        .saveDailyReminderMiddayTime(hour, minute);
    await refresh();
    await ref
        .read(notificationReminderServiceProvider)
        .syncIfEnabled(languageCode: languageCode);
  }

  Future<bool> setDailyReminderEveningEnabled(
    bool enabled,
    String languageCode,
  ) async {
    await ref
        .read(appSecurityServiceProvider)
        .saveDailyReminderEveningEnabled(enabled);
    await refresh();
    await ref
        .read(notificationReminderServiceProvider)
        .syncIfEnabled(languageCode: languageCode);
    return ref.read(notificationReminderServiceProvider).isPermissionGranted;
  }

  Future<void> setDailyReminderTime(
    int hour,
    int minute,
    String languageCode,
  ) async {
    await ref
        .read(appSecurityServiceProvider)
        .saveDailyReminderTime(hour, minute);
    await refresh();
    await ref
        .read(notificationReminderServiceProvider)
        .syncIfEnabled(languageCode: languageCode);
  }

  Future<bool> setQuickShortcutEnabled(
    bool enabled,
    String languageCode,
  ) async {
    await ref
        .read(appSecurityServiceProvider)
        .saveQuickShortcutEnabled(enabled);
    await refresh();
    return ref
        .read(notificationReminderServiceProvider)
        .syncQuickShortcutNotification(
          enabled: enabled,
          languageCode: languageCode,
        );
  }

  Future<void> disablePinLock() async {
    await ref.read(appSecurityServiceProvider).disableAppLock();
    ref.read(isAppLockedProvider.notifier).state = false;
    await refresh();
    try {
      await ref.read(notificationReminderServiceProvider).syncIfEnabled(
            languageCode: ref.read(appLocaleProvider).languageCode,
          );
    } catch (_) {}
  }

  Future<bool> unlockWithPin(String pin) async {
    final bool ok = await ref.read(appSecurityServiceProvider).verifyPin(pin);
    if (ok) {
      ref.read(isAppLockedProvider.notifier).state = false;
    }
    return ok;
  }

  Future<bool> unlockWithBiometrics(String reason) async {
    final bool ok = await ref
        .read(appSecurityServiceProvider)
        .authenticateWithBiometrics(reason: reason);
    if (ok) {
      ref.read(isAppLockedProvider.notifier).state = false;
    }
    return ok;
  }

  Future<int> setAndSyncReminders(bool enabled, String languageCode) async {
    await ref.read(appSecurityServiceProvider).setDueRemindersEnabled(enabled);
    await refresh();
    return ref
        .read(notificationReminderServiceProvider)
        .syncIfEnabled(languageCode: languageCode);
  }

  Future<bool> restoreFromBackupFile() async {
    final bool restored =
        await ref.read(backupRestoreServiceProvider).pickAndRestoreBackupFile();
    if (restored) {
      ref.read(selectedWalletIdProvider.notifier).state = null;
      final ({
        ThemeMode themeMode,
        Locale locale,
        bool homeBalanceCardVisible,
        String defaultHomeSubTab,
        String calendarStartDay,
        int monthlyStartDay,
        AppSecurityConfigModel security,
      }) startup =
          await ref.read(appSecurityServiceProvider).loadStartupSettings();
      ref.read(themeModeProvider.notifier).state = startup.themeMode;
      ref.read(appLocaleProvider.notifier).state = startup.locale;
      ref.read(homeBalanceCardVisibleProvider.notifier).state =
          startup.homeBalanceCardVisible;
      ref.read(defaultHomeSubTabProvider.notifier).state =
          startup.defaultHomeSubTab;
      ref.read(calendarStartDayProvider.notifier).state =
          startup.calendarStartDay == 'sunday'
              ? CalendarStartDay.sunday
              : CalendarStartDay.monday;
      ref.read(monthlyStartDayProvider.notifier).state =
          startup.monthlyStartDay;
      state = AsyncData<AppSecurityConfigModel>(startup.security);

      await ref.read(walletsProvider.notifier).refresh();
      await ref.read(categoriesProvider.notifier).refresh();
      await ref.read(transactionsProvider.notifier).refresh();
      await ref.read(debtsDirectoryProvider.notifier).refresh();
      await ref.read(ledgerOverviewProvider.notifier).refreshOverview();
      await ref.read(recurringTransactionsProvider.notifier).refresh();
      await ref.read(transactionTemplatesProvider.notifier).refresh();
      await ref.read(tagsProvider.notifier).refresh();
      ref.invalidate(reportsProvider);
      await ref.read(notificationReminderServiceProvider).syncIfEnabled(
            languageCode: startup.locale.languageCode,
          );
    }
    return restored;
  }

  /// Menghapus seluruh data keuangan (transaksi, dompet tambahan, kontak, hutang)
  /// ke kondisi Rp 0 sambil tetap mempertahankan preferensi Tema & Bahasa aktif.
  Future<void> resetAllFinancialData() async {
    final ThemeMode currentTheme = ref.read(themeModeProvider);
    final Locale currentLocale = ref.read(appLocaleProvider);
    final bool currentBalanceVisible = ref.read(homeBalanceCardVisibleProvider);
    await ref.read(notificationReminderServiceProvider).cancelAllReminders();
    await ref.read(ledgerOverviewProvider.notifier).resetAllData();
    await ref.read(receiptStorageServiceProvider).clearAllReceipts();
    await ref.read(appSecurityServiceProvider).clearStoredPin();
    await ref.read(appSecurityServiceProvider).saveThemeMode(currentTheme);
    await ref.read(appSecurityServiceProvider).saveLocale(currentLocale);
    await ref
        .read(appSecurityServiceProvider)
        .saveHomeBalanceCardVisible(currentBalanceVisible);
    ref.read(isAppLockedProvider.notifier).state = false;
    await ref.read(walletsProvider.notifier).refresh();
    await ref.read(categoriesProvider.notifier).refresh();
    await ref.read(transactionsProvider.notifier).refresh();
    await ref.read(debtsDirectoryProvider.notifier).refresh();
    ref.invalidate(reportsProvider);
    await refresh();
  }
}

