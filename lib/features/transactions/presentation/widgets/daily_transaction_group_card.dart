import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/category_icon_mapper.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/transaction_model.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/transaction_selection_provider.dart';
import 'mutation_detail_sheet.dart';
import 'transaction_form_sheet.dart';

/// Kartu Pengelompokan Harian (Daily Grouped Ledger) bergaya Money Manager.
class DailyTransactionGroupCard extends ConsumerWidget {
  const DailyTransactionGroupCard({
    required this.group,
    super.key,
    this.embedded = false,
  });

  final DailyTransactionGroupModel group;
  final bool embedded;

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
    final bool allDaySelected =
        daySelectableIds.every(selectedIds.contains);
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
          _TransactionItemRow(
            item: group.items[i],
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

class _TransactionItemRow extends StatelessWidget {
  const _TransactionItemRow({
    required this.item,
    required this.isSelectionMode,
    required this.isSelected,
    required this.isSelectable,
    required this.onTap,
    required this.onLongPress,
  });

  final TransactionItemModel item;
  final bool isSelectionMode;
  final bool isSelected;
  final bool isSelectable;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool isTransfer = item.trxType == 'TRANSFER';
    final bool isIncome = item.trxType == 'INCOME';
    final bool isExpense = item.trxType == 'EXPENSE';

    final String rawWalletName = item.walletName ?? l10n.nonCashLabel;
    final String walletName =
        LocalizationHelper.localizeWalletName(rawWalletName, l10n);
    final String targetWalletName = item.targetWalletName != null
        ? LocalizationHelper.localizeWalletName(item.targetWalletName!, l10n)
        : '';

    String categoryLabel;
    IconData categoryIconData;
    Color categoryIconColor;
    if (isTransfer) {
      categoryLabel = l10n.transferCategoryLabel;
      categoryIconData = LucideIcons.arrowLeftRight;
      categoryIconColor = AppColors.mutation(context);
    } else if (item.trxType == 'RECEIVABLE_OUT') {
      categoryLabel = l10n.trxTypeReceivableOut;
      categoryIconData = LucideIcons.arrowUpRight;
      categoryIconColor = AppColors.positive(context);
    } else if (item.trxType == 'DEBT_IN') {
      categoryLabel = l10n.trxTypeDebtIn;
      categoryIconData = LucideIcons.arrowDownLeft;
      categoryIconColor = AppColors.negative(context);
    } else if (item.trxType == 'RECEIVABLE_SETTLE') {
      categoryLabel = l10n.trxTypeReceivableSettle;
      categoryIconData = LucideIcons.circleCheck;
      categoryIconColor = AppColors.mutation(context);
    } else if (item.trxType == 'PAYABLE_SETTLE') {
      categoryLabel = l10n.trxTypePayableSettle;
      categoryIconData = LucideIcons.circleCheck;
      categoryIconColor = AppColors.mutation(context);
    } else {
      categoryLabel = LocalizationHelper.localizeCategoryName(
        item.categoryName,
        l10n,
      );
      categoryIconData = CategoryIconMapper.getIcon(
        item.categoryIcon ?? 'more_horizontal',
      );
      categoryIconColor = item.categoryColor != null
          ? CategoryIconMapper.resolveAdaptiveColor(
              context,
              item.categoryColor!,
            )
          : (isIncome
              ? AppColors.positive(context)
              : AppColors.negative(context));
    }

    String subtitleText;
    if (isTransfer) {
      subtitleText = l10n.transferMutationLabel(walletName, targetWalletName);
    } else if (item.isFullTalangan) {
      final String contactsSummary = item.splitContactsSummary.isNotEmpty
          ? item.splitContactsSummary
          : l10n.trxTypeReceivableOut;
      subtitleText = l10n.fullTalanganSubtitle(walletName, contactsSummary);
    } else if (item.isSplitTalangan) {
      final String base = l10n.walletOutflowLabel(
        walletName,
        CurrencyFormatter.format(item.totalWalletAmount),
      );
      subtitleText = item.splitContactsSummary.isNotEmpty
          ? '$base • ${item.splitContactsSummary}'
          : base;
    } else if (!isIncome && !isExpense) {
      final String contactPart =
          (item.contactName != null && item.contactName!.isNotEmpty)
              ? '${item.contactName} • '
              : '';
      subtitleText =
          '$walletName • $contactPart${l10n.nonConsumptionBookBadge}';
    } else {
      subtitleText = walletName;
    }

    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double categoryColWidth = screenWidth < 360
        ? (isSelectionMode ? 84 : 94)
        : (isSelectionMode ? 104 : 118);
    final double maxAmountWidth = screenWidth < 360 ? 86 : 112;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Ink(
        color: isSelected
            ? AppColors.accent(context).withValues(alpha: 0.08)
            : Colors.transparent,
        child: Opacity(
          opacity: (isSelectionMode && !isSelectable) ? 0.45 : 1.0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: <Widget>[
                if (isSelectionMode) ...<Widget>[
                  Icon(
                    isSelected
                        ? LucideIcons.circleCheck
                        : LucideIcons.circle,
                    size: 18,
                    color: isSelected
                        ? AppColors.accent(context)
                        : AppColors.textSecondary(context),
                  ),
                  const SizedBox(width: 10),
                ],
                SizedBox(
              width: categoryColWidth,
              child: Row(
                children: <Widget>[
                  Icon(
                    categoryIconData,
                    size: 15,
                    color: categoryIconColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      categoryLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          item.note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                      if (item.hasDescription) ...<Widget>[
                        const SizedBox(width: 4),
                        Tooltip(
                          message: l10n.hasDescriptionTooltip,
                          child: Semantics(
                            label: l10n.hasDescriptionTooltip,
                            child: Icon(
                              LucideIcons.alignLeft,
                              size: 12,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                        ),
                      ],
                      if (item.hasReceiptImage) ...<Widget>[
                        const SizedBox(width: 4),
                        Tooltip(
                          message: l10n.receiptHasPhotoTooltip,
                          child: Semantics(
                            label: l10n.receiptHasPhotoTooltip,
                            child: Icon(
                              LucideIcons.image,
                              size: 12,
                              color: AppColors.accent(context),
                            ),
                          ),
                        ),
                      ],
                      if (item.hasInstallments) ...<Widget>[
                        const SizedBox(width: 4),
                        Tooltip(
                          message: l10n.lockedTransactionTooltip,
                          child: Semantics(
                            label: l10n.lockedTransactionTooltip,
                            child: Icon(
                              LucideIcons.lock,
                              size: 12,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxAmountWidth),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: TabularCurrencyText(
                  amount: isIncome
                      ? item.pureConsumptionAmount
                      : item.isFullTalangan
                          ? item.totalWalletAmount
                          : isExpense
                              ? -item.pureConsumptionAmount
                              : item.displayMutationAmount,
                  showPlusSign: isIncome,
                  semanticType: isIncome
                      ? CurrencySemanticType.positive
                      : item.isFullTalangan
                          ? CurrencySemanticType.mutation
                          : isExpense
                              ? CurrencySemanticType.negative
                              : CurrencySemanticType.mutation,
                ),
              ),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }
}

