import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/transaction_model.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/transaction_selection_provider.dart';
import 'mutation_detail_sheet.dart';
import 'transaction_form_sheet.dart';
import 'transaction_item_row.dart';

/// Kartu Pengelompokan Harian (Daily Grouped Ledger) bergaya Money Manager.
class DailyTransactionGroupCard extends ConsumerWidget {
  const DailyTransactionGroupCard({
    required this.group,
    super.key,
    this.embedded = false,
    this.walletFilterOverride,
    this.useWalletFilterOverride = false,
  });

  final DailyTransactionGroupModel group;
  final bool embedded;
  final int? walletFilterOverride;
  final bool useWalletFilterOverride;

  Future<void> _handleRowTap(
    BuildContext context,
    WidgetRef ref,
    TransactionItemModel item,
  ) async {
    final AppLocalizations l10n = context.l10n;
    if (item.isPaymentTransaction) {
      await AppMotion.showSmoothDialog<void>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: Text(l10n.settlementTrxInfoTitle),
          content: Text(l10n.settlementTrxInfoBody),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.close),
            ),
          ],
        ),
      );
      return;
    }

    final bool isNonCashAutoNettingExcess = item.walletId == null &&
        (item.trxType == 'RECEIVABLE_OUT' || item.trxType == 'DEBT_IN');

    if (item.trxType == 'TRANSFER' ||
        item.trxType == 'RECEIVABLE_SETTLE' ||
        item.trxType == 'PAYABLE_SETTLE' ||
        isNonCashAutoNettingExcess) {
      final bool? shouldDelete = await MutationDetailSheet.show(
        context,
        item: item,
      );
      if (shouldDelete == true && context.mounted) {
        try {
          await ref
              .read(transactionsProvider.notifier)
              .deleteTransaction(item.id);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.transactionDeletedMsg)),
            );
          }
        } catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(AppException.resolveError(error, l10n))),
            );
          }
        }
      }
      return;
    }

    await TransactionFormSheet.show(context, editingItem: item);
  }

  void _handleRowLongPress(
    BuildContext context,
    WidgetRef ref,
    TransactionItemModel item,
  ) {
    if (!TransactionSelectionNotifier.isSelectable(item)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.multiSelectPaymentExcludedMsg)),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    final Set<int> selectedIds = ref.read(transactionSelectionProvider);
    if (selectedIds.isEmpty) {
      ref.read(transactionSelectionProvider.notifier).enterWith(item.id);
    } else {
      ref.read(transactionSelectionProvider.notifier).toggle(item.id);
    }
  }

  void _handleSelectionTap(
    BuildContext context,
    WidgetRef ref,
    TransactionItemModel item,
  ) {
    if (!TransactionSelectionNotifier.isSelectable(item)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.multiSelectPaymentExcludedMsg)),
      );
      return;
    }
    ref.read(transactionSelectionProvider.notifier).toggle(item.id);
  }

  void _handleHeaderTapInSelectionMode(
    WidgetRef ref,
    Set<int> selectedIds,
  ) {
    final List<int> daySelectableIds = group.items
        .where(TransactionSelectionNotifier.isSelectable)
        .map((TransactionItemModel e) => e.id)
        .toList();
    if (daySelectableIds.isEmpty) {
      return;
    }
    final bool allDaySelected = daySelectableIds.every(selectedIds.contains);
    final TransactionSelectionNotifier notifier =
        ref.read(transactionSelectionProvider.notifier);
    if (allDaySelected) {
      final Set<int> next = <int>{...selectedIds}
        ..removeAll(daySelectableIds);
      notifier.selectAll(next);
    } else {
      final Set<int> next = <int>{...selectedIds, ...daySelectableIds};
      notifier.selectAll(next);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final Set<int> selectedIds = ref.watch(transactionSelectionProvider);
    final int? activeWalletId = useWalletFilterOverride
        ? walletFilterOverride
        : ref.watch(selectedWalletIdProvider);
    final bool isSelectionMode = selectedIds.isNotEmpty;
    final String headerTooltip = isSelectionMode
        ? l10n.selectAllTooltip
        : l10n.addRecordForDateTooltip(
            DateFormatter.mediumDate(group.date, localeCode: langCode),
          );
    final bool isMutationOnlyDay = group.totalIncome == 0 &&
        group.totalPureExpense == 0 &&
        group.items.isNotEmpty;

    final Widget content = Column(
      children: <Widget>[
        Tooltip(
          message: headerTooltip,
          excludeFromSemantics: true,
          child: Semantics(
            header: true,
            button: true,
            excludeSemantics: true,
            label: headerTooltip,
            child: Material(
              color: embedded
                  ? AppColors.surfaceSecondary(context)
                  : Colors.transparent,
              child: InkWell(
                key: Key('daily_group_header_${group.isoDate}'),
                onTap: () => isSelectionMode
                    ? _handleHeaderTapInSelectionMode(ref, selectedIds)
                    : TransactionFormSheet.show(
                        context,
                        initialDate: group.date,
                      ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            DateFormatter.dayNumber(group.date),
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontSize: 20,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                          const SizedBox(width: 6),
                          StatusBadge(
                            label: DateFormatter.shortDayName(
                              group.date,
                              localeCode: langCode,
                            ),
                            variant: switch (group.date.weekday) {
                              DateTime.saturday => BadgeVariant.mutation,
                              DateTime.sunday => BadgeVariant.negative,
                              _ => BadgeVariant.neutral,
                            },
                            compact: true,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            DateFormatter.monthYearDot(group.date),
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: isMutationOnlyDay
                              ? StatusBadge(
                                  label: l10n.mutationBadgeLabel,
                                  variant: BadgeVariant.mutation,
                                  compact: true,
                                )
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      TabularCurrencyText(
                                        amount: group.totalIncome,
                                        fontSize: 13,
                                        semanticType:
                                            CurrencySemanticType.positive,
                                        showPlusSign: true,
                                      ),
                                      const SizedBox(width: 10),
                                      TabularCurrencyText(
                                        amount: -group.totalPureExpense,
                                        fontSize: 13,
                                        semanticType:
                                            CurrencySemanticType.negative,
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const Divider(),
        for (int i = 0; i < group.items.length; i++) ...<Widget>[
          if (i > 0) const Divider(),
          TransactionItemRow(
            item: group.items[i],
            selectedWalletId: activeWalletId,
            isSelectionMode: isSelectionMode,
            isSelected: selectedIds.contains(group.items[i].id),
            isSelectable:
                TransactionSelectionNotifier.isSelectable(group.items[i]),
            onTap: () => isSelectionMode
                ? _handleSelectionTap(context, ref, group.items[i])
                : _handleRowTap(context, ref, group.items[i]),
            onLongPress: () =>
                _handleRowLongPress(context, ref, group.items[i]),
          ),
        ],
      ],
    );

    if (embedded) {
      return content;
    }

    return TactileCard(
      padding: EdgeInsets.zero,
      child: content,
    );
  }
}
