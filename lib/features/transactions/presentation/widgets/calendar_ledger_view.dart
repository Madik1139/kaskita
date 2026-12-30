import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../../core/providers/app_preferences_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/transaction_model.dart';
import '../../providers/transaction_provider.dart';
import 'daily_transaction_group_card.dart';
import 'transaction_form_sheet.dart';

/// Sub-Tab Kalender bergaya Money Manager (Realbyte):
/// Menampilkan ringkasan Pemasukan (+) & Konsumsi Murni (-) di tiap sel tanggal
/// serta daftar transaksi tanggal terpilih di bawahnya.
class CalendarLedgerView extends ConsumerWidget {
  const CalendarLedgerView({
    required this.periodState,
    super.key,
    this.embedded = false,
    this.enableInternalSwipe = true,
  });

  final TransactionsPeriodState periodState;
  final bool embedded;
  final bool enableInternalSwipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final DateTime activePeriod = periodState.activePeriod;
    final DateTime selectedDay = ref.watch(selectedCalendarDayProvider);
    final CalendarStartDay startDay = ref.watch(calendarStartDayProvider);

    final DateTime minCalendarDay = DateTime(2020, 1, 1);
    final DateTime maxCalendarDay = DateTime(2035, 12, 31);
    final DateTime firstDay = DateTime(activePeriod.year, activePeriod.month, 1);
    final DateTime lastDayOfMonth =
        DateTime(activePeriod.year, activePeriod.month + 1, 0);
    final DateTime calendarFirstDay =
        enableInternalSwipe ? minCalendarDay : firstDay;
    final DateTime calendarLastDay =
        enableInternalSwipe ? maxCalendarDay : lastDayOfMonth;
    final DateTime rawFocusedDay = (selectedDay.year == activePeriod.year &&
            selectedDay.month == activePeriod.month)
        ? selectedDay
        : firstDay;
    final DateTime focusedDay = rawFocusedDay.isBefore(calendarFirstDay)
        ? calendarFirstDay
        : (rawFocusedDay.isAfter(calendarLastDay)
            ? calendarLastDay
            : rawFocusedDay);

    final DailyTransactionGroupModel? selectedGroup =
        periodState.groupForDate(focusedDay);

    final double textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 3.0);
    final Widget calendarWidget = TableCalendar<TransactionItemModel>(
      key: ValueKey<String>(
        'table_calendar_${activePeriod.year}_${activePeriod.month}',
      ),
      firstDay: calendarFirstDay,
      lastDay: calendarLastDay,
      focusedDay: focusedDay,
      headerVisible: false,
      startingDayOfWeek: startDay == CalendarStartDay.sunday
          ? StartingDayOfWeek.sunday
          : StartingDayOfWeek.monday,
      availableGestures: enableInternalSwipe
          ? AvailableGestures.horizontalSwipe
          : AvailableGestures.none,
      daysOfWeekHeight: 22.0 * textScale,
      rowHeight: 56.0 * textScale,
      selectedDayPredicate: (DateTime day) => isSameDay(day, focusedDay),
      onDaySelected: (DateTime selected, DateTime focused) {
        ref.read(selectedCalendarDayProvider.notifier).state =
            DateTime(selected.year, selected.month, selected.day);
      },
      onPageChanged: enableInternalSwipe
          ? (DateTime focused) {
              ref.read(selectedPeriodProvider.notifier).state =
                  DateTime(focused.year, focused.month, 1);
              ref.read(selectedCalendarDayProvider.notifier).state =
                  DateTime(focused.year, focused.month, focused.day);
            }
          : null,
      calendarBuilders: CalendarBuilders<TransactionItemModel>(
        dowBuilder: (BuildContext context, DateTime day) {
          final String label =
              DateFormatter.shortDayName(day, localeCode: langCode);
          final Color dowColor = switch (day.weekday) {
            DateTime.sunday => AppColors.negative(context),
            DateTime.saturday => AppColors.mutation(context),
            _ => AppColors.textSecondary(context),
          };
          return Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: dowColor,
              ),
            ),
          );
        },
        defaultBuilder: (
          BuildContext context,
          DateTime day,
          DateTime focusedDay,
        ) =>
            _buildDayCell(
          context,
          day: day,
          group: periodState.groupForDate(day),
          isSelected: false,
          isToday: false,
        ),
        todayBuilder: (
          BuildContext context,
          DateTime day,
          DateTime focusedDay,
        ) =>
            _buildDayCell(
          context,
          day: day,
          group: periodState.groupForDate(day),
          isSelected: false,
          isToday: true,
        ),
        selectedBuilder: (
          BuildContext context,
          DateTime day,
          DateTime focusedDay,
        ) =>
            _buildDayCell(
          context,
          day: day,
          group: periodState.groupForDate(day),
          isSelected: true,
          isToday: isSameDay(day, DateTime.now()),
        ),
        outsideBuilder: (
          BuildContext context,
          DateTime day,
          DateTime focusedDay,
        ) =>
            Semantics(
          excludeSemantics: true,
          label: DateFormatter.mediumDate(day, localeCode: langCode),
          child: Center(
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary(context),
                fontFeatures: const <FontFeature>[
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (embedded)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                calendarWidget,
                const SizedBox(height: 6),
                _buildMutationLegend(context, l10n),
              ],
            ),
          )
        else
          TactileCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                calendarWidget,
                const SizedBox(height: 6),
                _buildMutationLegend(context, l10n),
              ],
            ),
          ),
        if (embedded) const Divider() else const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: AppMotion.durationOf(context, AppMotion.fast),
          switchInCurve: AppMotion.enterCurve,
          switchOutCurve: AppMotion.exitCurve,
          child: selectedGroup != null
              ? DailyTransactionGroupCard(
                  key: ValueKey<String>('cal_group_${selectedGroup.isoDate}'),
                  group: selectedGroup,
                  embedded: embedded,
                )
              : EmptyStateView(
                  key: ValueKey<String>(
                    'cal_empty_${DateFormatter.toIsoDate(focusedDay)}',
                  ),
                  icon: LucideIcons.calendarSearch,
                  title: l10n.selectedDateTransactionsLabel(
                    DateFormatter.mediumDate(focusedDay, localeCode: langCode),
                  ),
                  subtitle: l10n.noTransactionsInPeriodSubtitle,
                  actionLabel: l10n.recordTransactionBtn,
                  onActionTap: () => TransactionFormSheet.show(
                    context,
                    initialDate: focusedDay,
                  ),
                  framed: !embedded,
                ),
        ),
      ],
    );
  }

  Widget _buildMutationLegend(BuildContext context, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: AppColors.mutation(context),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              l10n.calendarMutationLegend,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayCell(
    BuildContext context, {
    required DateTime day,
    required DailyTransactionGroupModel? group,
    required bool isSelected,
    required bool isToday,
  }) {
    final Color accent = AppColors.accent(context);
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final int inc = group?.totalIncome ?? 0;
    final int exp = group?.totalPureExpense ?? 0;
    final bool hasMutationOnly =
        inc == 0 && exp == 0 && (group?.items.isNotEmpty ?? false);

    final StringBuffer semanticsBuf = StringBuffer(
      DateFormatter.mediumDate(day, localeCode: langCode),
    );
    if (isToday) {
      semanticsBuf.write(', ${l10n.dateToday}');
    }
    if (inc > 0) {
      semanticsBuf.write(
        ', ${l10n.summaryIncomeLabel} ${CurrencyFormatter.format(inc)}',
      );
    }
    if (exp > 0) {
      semanticsBuf.write(
        ', ${l10n.summaryPureExpenseLabel} ${CurrencyFormatter.format(exp)}',
      );
    }
    if (hasMutationOnly) {
      semanticsBuf.write(', ${l10n.calendarMutationDotSemantics}');
    }

    return Semantics(
      button: true,
      selected: isSelected,
      excludeSemantics: true,
      label: semanticsBuf.toString(),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        alignment: Alignment.center,
        margin: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: 0.14)
              : isToday
                  ? AppColors.surfaceSecondary(context)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? accent
                : isToday
                    ? AppColors.border(context)
                    : Colors.transparent,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      (isSelected || isToday) ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? accent : AppColors.textPrimary(context),
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
              if (inc > 0)
                Text(
                  '+${CurrencyFormatter.formatCompact(inc, localeCode: langCode)}',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 8.5,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.positive(context),
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              if (exp > 0)
                Text(
                  '-${CurrencyFormatter.formatCompact(exp, localeCode: langCode)}',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 8.5,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.negative(context),
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              if (hasMutationOnly)
                Container(
                  margin: const EdgeInsets.only(top: 3),
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.mutation(context),
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

