import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../features/settings/providers/settings_provider.dart';
import '../../../features/transactions/presentation/transaction_search_screen.dart';
import '../../../features/transactions/providers/transaction_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/app_preferences_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/date_formatter.dart';
import '../../utils/localization_helper.dart';
import 'period_picker_sheet.dart';

/// Aksi kanan AppBar khusus Tab Beranda:
/// 1. Tombol Show/Hide kartu saldo dompet (+ dana aman & kekayaan bersih).
/// 2. Filter navigasi periode (`< Des 2026 >` / `< 2026 >`) sejajar dengan nama aplikasi.
class HomeAppBarActions extends ConsumerWidget {
  const HomeAppBarActions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final bool isBalanceVisible = ref.watch(homeBalanceCardVisibleProvider);
    final DateTime activePeriod = ref.watch(selectedPeriodProvider);
    final LedgerViewSubTab activeSubTab =
        ref.watch(selectedLedgerSubTabProvider);
    final Color accent = AppColors.accent(context);

    final DateTime now = DateTime.now();
    final bool isCurrentPeriod = activeSubTab == LedgerViewSubTab.monthly
        ? activePeriod.year == now.year
        : (activePeriod.year == now.year && activePeriod.month == now.month);
    final String periodLabel = activeSubTab == LedgerViewSubTab.monthly
        ? activePeriod.year.toString()
        : DateFormatter.shortMonthYear(activePeriod, localeCode: langCode);

    final BorderRadius pillRadius = BorderRadius.circular(8);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconButton(
          key: const Key('home_search_btn'),
          tooltip: l10n.searchTransactionsTooltip,
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 44),
          onPressed: () => TransactionSearchScreen.show(context),
          icon: Icon(
            LucideIcons.search,
            size: 18,
            color: AppColors.textSecondary(context),
          ),
        ),
        Semantics(
          toggled: isBalanceVisible,
          child: IconButton(
            key: const Key('home_toggle_balance_card_btn'),
            tooltip: isBalanceVisible
                ? l10n.hideBalanceCardTooltip
                : l10n.showBalanceCardTooltip,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 44),
            onPressed: () => ref
                .read(settingsProvider.notifier)
                .toggleHomeBalanceCardVisible(),
            icon: Icon(
              isBalanceVisible ? LucideIcons.eye : LucideIcons.eyeOff,
              size: 18,
              color:
                  isBalanceVisible ? AppColors.textSecondary(context) : accent,
            ),
          ),
        ),
        const SizedBox(width: 2),
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 4, 8, 4),
          child: Material(
            color: Colors.transparent,
            borderRadius: pillRadius,
            child: Ink(
              key: const Key('home_period_filter_pill'),
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary(context),
                borderRadius: pillRadius,
                border: Border.all(
                  color: isCurrentPeriod
                      ? AppColors.inputBorder(context)
                      : accent,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _CompactNavIconButton(
                    key: const Key('home_prev_period_btn'),
                    tooltip: l10n.previousPeriodTooltip,
                    icon: LucideIcons.chevronLeft,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(7),
                    ),
                    onPressed: () => shiftSelectedPeriod(ref, -1),
                  ),
                  Tooltip(
                    message: l10n.jumpToCurrentPeriodTooltip,
                    excludeFromSemantics: true,
                    child: Semantics(
                      button: true,
                      excludeSemantics: true,
                      label: '$periodLabel, ${l10n.jumpToCurrentPeriodTooltip}',
                      child: InkWell(
                        key: const Key('home_period_label_btn'),
                        borderRadius: BorderRadius.circular(6),
                        onTap: () async {
                          final DateTime? picked = await PeriodPickerSheet.show(
                            context,
                            initialPeriod: activePeriod,
                          );
                          if (picked != null) {
                            ref.read(selectedPeriodProvider.notifier).state =
                                DateTime(picked.year, picked.month, 1);
                            ref.read(selectedCalendarDayProvider.notifier).state =
                                DateTime(picked.year, picked.month, 1);
                          }
                        },
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 40),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: Center(
                              widthFactor: 1,
                              heightFactor: 1,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  if (!isCurrentPeriod) ...<Widget>[
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: accent,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    periodLabel,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: isCurrentPeriod
                                              ? AppColors.textPrimary(context)
                                              : accent,
                                          fontFeatures: const <FontFeature>[
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _CompactNavIconButton(
                    key: const Key('home_next_period_btn'),
                    tooltip: l10n.nextPeriodTooltip,
                    icon: LucideIcons.chevronRight,
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(7),
                    ),
                    onPressed: () => shiftSelectedPeriod(ref, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CompactNavIconButton extends StatelessWidget {
  const _CompactNavIconButton({
    required this.tooltip,
    required this.icon,
    required this.borderRadius,
    required this.onPressed,
    super.key,
  });

  final String tooltip;
  final IconData icon;
  final BorderRadius borderRadius;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onPressed,
          borderRadius: borderRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 32, minHeight: 40),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Icon(
                icon,
                size: 16,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
