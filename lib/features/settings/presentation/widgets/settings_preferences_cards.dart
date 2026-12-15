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
        ],
      ),
    );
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
