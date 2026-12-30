import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/providers/app_preferences_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../core/widgets/tactile_filter_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../transactions/presentation/widgets/recurring_transactions_sheet.dart';
import '../../../transactions/presentation/widgets/tag_management_sheet.dart';
import '../../../transactions/providers/tag_provider.dart';
import '../../../wallets/presentation/widgets/category_management_sheet.dart';
import '../../../wallets/presentation/widgets/wallet_management_sheet.dart';
import '../../../wallets/providers/category_provider.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../providers/settings_provider.dart';

/// Kartu Pengaturan Tampilan & Bahasa (Bahasa Indonesia/Inggris + Tema Sistem/Terang/Gelap).
class PreferencesSettingsCard extends ConsumerWidget {
  const PreferencesSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final Locale currentLocale = ref.watch(appLocaleProvider);
    final ThemeMode currentTheme = ref.watch(themeModeProvider);
    final String defaultHomeSubTab = ref.watch(defaultHomeSubTabProvider);
    final CalendarStartDay calendarStartDay =
        ref.watch(calendarStartDayProvider);
    final int monthlyStartDay = ref.watch(monthlyStartDayProvider);

    return TactileCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                LucideIcons.languages,
                size: 18,
                color: AppColors.accent(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.languageSettingTitle,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TactileFilterChip(
                  label: '${l10n.languageIndonesian} (ID)',
                  icon: LucideIcons.globe,
                  expand: true,
                  selected: currentLocale.languageCode == 'id',
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .saveLocale(const Locale('id')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TactileFilterChip(
                  label: '${l10n.languageEnglish} (EN)',
                  icon: LucideIcons.globe,
                  expand: true,
                  selected: currentLocale.languageCode == 'en',
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .saveLocale(const Locale('en')),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          Row(
            children: <Widget>[
              Icon(
                LucideIcons.palette,
                size: 18,
                color: AppColors.accent(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.themeSettingTitle,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TactileFilterChip(
                  label: l10n.themeSystem,
                  icon: LucideIcons.monitor,
                  expand: true,
                  selected: currentTheme == ThemeMode.system,
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .saveThemeMode(ThemeMode.system),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TactileFilterChip(
                  label: l10n.themeLight,
                  icon: LucideIcons.sun,
                  expand: true,
                  selected: currentTheme == ThemeMode.light,
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .saveThemeMode(ThemeMode.light),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TactileFilterChip(
                  label: l10n.themeDark,
                  icon: LucideIcons.moon,
                  expand: true,
                  selected: currentTheme == ThemeMode.dark,
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .saveThemeMode(ThemeMode.dark),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          Row(
            children: <Widget>[
              Icon(
                LucideIcons.layoutDashboard,
                size: 18,
                color: AppColors.accent(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.defaultHomeTabSettingTitle,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TactileFilterChip(
                  key: const Key('pref_home_tab_daily'),
                  label: l10n.subTabDaily,
                  expand: true,
                  selected: defaultHomeSubTab == 'daily',
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .saveDefaultHomeSubTab('daily'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TactileFilterChip(
                  key: const Key('pref_home_tab_calendar'),
                  label: l10n.subTabCalendar,
                  expand: true,
                  selected: defaultHomeSubTab == 'calendar',
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .saveDefaultHomeSubTab('calendar'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TactileFilterChip(
                  key: const Key('pref_home_tab_monthly'),
                  label: l10n.subTabMonthly,
                  expand: true,
                  selected: defaultHomeSubTab == 'monthly',
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .saveDefaultHomeSubTab('monthly'),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          Row(
            children: <Widget>[
              Icon(
                LucideIcons.calendarDays,
                size: 18,
                color: AppColors.accent(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.calendarStartDaySettingTitle,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TactileFilterChip(
                  key: const Key('pref_cal_start_monday'),
                  label: l10n.startDayMonday,
                  expand: true,
                  selected: calendarStartDay == CalendarStartDay.monday,
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .saveCalendarStartDay(CalendarStartDay.monday),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TactileFilterChip(
                  key: const Key('pref_cal_start_sunday'),
                  label: l10n.startDaySunday,
                  expand: true,
                  selected: calendarStartDay == CalendarStartDay.sunday,
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .saveCalendarStartDay(CalendarStartDay.sunday),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          InkWell(
            key: const Key('pref_monthly_start_day_row'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => _showMonthlyStartDayPicker(
              context,
              ref,
              currentDay: monthlyStartDay,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: <Widget>[
                  Icon(
                    LucideIcons.calendarClock,
                    size: 18,
                    color: AppColors.accent(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.monthlyStartDaySettingTitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    l10n.monthlyStartDayValue(monthlyStartDay),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.accent(context),
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(LucideIcons.chevronRight, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showMonthlyStartDayPicker(
    BuildContext context,
    WidgetRef ref, {
    required int currentDay,
  }) async {
    final AppLocalizations l10n = context.l10n;
    final int? picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border(ctx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.monthlyStartDaySettingTitle,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.monthlyStartDayPickerSubtitle,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemCount: 28,
                itemBuilder: (BuildContext gridCtx, int index) {
                  final int day = index + 1;
                  final bool selected = day == currentDay;
                  final Color accent = AppColors.accent(gridCtx);
                  return InkWell(
                    key: Key('monthly_start_day_$day'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => Navigator.of(ctx).pop(day),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? accent.withValues(alpha: 0.16)
                            : AppColors.surfaceSecondary(gridCtx),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected ? accent : AppColors.border(gridCtx),
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        '$day',
                        style: TextStyle(
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected
                              ? accent
                              : AppColors.textPrimary(gridCtx),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) {
      await ref.read(settingsProvider.notifier).saveMonthlyStartDay(picked);
    }
  }
}

/// Kartu Manajemen Dompet & Kategori di halaman Pengaturan.
class LedgerManagementSettingsCard extends ConsumerWidget {
  const LedgerManagementSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final int walletCount =
        ref.watch(walletsProvider).valueOrNull?.wallets.length ?? 0;
    final int categoryCount =
        ref.watch(categoriesProvider).valueOrNull?.length ?? 0;
    final int tagCount = ref.watch(tagsProvider).valueOrNull?.length ?? 0;

    return TactileCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          ListTile(
            leading: Icon(
              LucideIcons.wallet,
              size: 19,
              color: AppColors.accent(context),
            ),
            title: Text(
              l10n.walletManagementTitle,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              l10n.walletManagementSubtitle(walletCount),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            trailing: const Icon(LucideIcons.chevronRight, size: 16),
            onTap: () => WalletManagementSheet.show(context),
          ),
          const Divider(),
          ListTile(
            leading: Icon(
              LucideIcons.tags,
              size: 19,
              color: AppColors.accent(context),
            ),
            title: Text(
              l10n.categoryManagementTitle,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              l10n.categoryManagementSubtitle(categoryCount),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            trailing: const Icon(LucideIcons.chevronRight, size: 16),
            onTap: () => CategoryManagementSheet.show(context),
          ),
          const Divider(),
          ListTile(
            key: const Key('settings_tag_management_tile'),
            leading: Icon(
              LucideIcons.hash,
              size: 19,
              color: AppColors.accent(context),
            ),
            title: Text(
              l10n.tagManagementTitle,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              l10n.tagManagementSubtitle(tagCount),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            trailing: const Icon(LucideIcons.chevronRight, size: 16),
            onTap: () => TagManagementSheet.show(context),
          ),
          const Divider(),
          ListTile(
            leading: Icon(
              LucideIcons.repeat,
              size: 19,
              color: AppColors.accent(context),
            ),
            title: Text(
              l10n.recurringTitle,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              l10n.recurringSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            trailing: const Icon(LucideIcons.chevronRight, size: 16),
            onTap: () => RecurringTransactionsSheet.show(context),
          ),
        ],
      ),
    );
  }
}
