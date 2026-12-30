import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/category_icon_mapper.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/transaction_model.dart';

/// Baris transaksi tunggal di Beranda / Kalender / Pencarian.
/// - Menampilkan tanda arah kas (`+` / `-`) yang jelas pada seluruh mutasi dompet
///   (Piutang Keluar, Bayar Hutang, Hutang Masuk, Terima Cicilan, Talangan, & Transfer
///   saat filter dompet aktif) agar selisih saldo dompet tidak pernah membingungkan.
/// - Untuk transaksi *Split Talangan* sebagian (`pureConsumptionAmount > 0`),
///   otomatis menampilkan baris pasangan Piutang Talangan per teman tepat di bawahnya.
/// - Untuk transaksi *Talangan Penuh 100%* ke banyak teman, memecah tampilan per teman
///   agar setiap porsi teman terbaca jelas tanpa penghitungan ganda.
class TransactionItemRow extends StatelessWidget {
  const TransactionItemRow({
    required this.item,
    required this.isSelectionMode,
    required this.isSelected,
    required this.isSelectable,
    required this.onTap,
    required this.onLongPress,
    this.selectedWalletId,
    super.key,
  });

  final TransactionItemModel item;
  final bool isSelectionMode;
  final bool isSelected;
  final bool isSelectable;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final int? selectedWalletId;

  ({int amount, bool showPlusSign, CurrencySemanticType semanticType})
      _resolveAmountDisplay() {
    final bool isIncome = item.trxType == 'INCOME';
    final bool isExpense = item.trxType == 'EXPENSE';

    if (isIncome) {
      return (
        amount: item.pureConsumptionAmount,
        showPlusSign: true,
        semanticType: CurrencySemanticType.positive,
      );
    }

    if (item.isFullTalangan) {
      final int amt = item.totalWalletAmount;
      return (
        amount: amt > 0 ? -amt : amt,
        showPlusSign: false,
        semanticType: CurrencySemanticType.mutation,
      );
    }

    if (isExpense) {
      return (
        amount: -item.pureConsumptionAmount,
        showPlusSign: false,
        semanticType: CurrencySemanticType.negative,
      );
    }

    final int mutationAmt = item.displayMutationAmount;
    final bool hasWalletCashflow =
        item.walletId != null && item.totalWalletAmount > 0;

    if (item.trxType == 'TRANSFER') {
      if (selectedWalletId != null) {
        if (item.walletId == selectedWalletId &&
            item.targetWalletId != selectedWalletId) {
          return (
            amount: -mutationAmt,
            showPlusSign: false,
            semanticType: CurrencySemanticType.mutation,
          );
        }
        if (item.targetWalletId == selectedWalletId &&
            item.walletId != selectedWalletId) {
          return (
            amount: mutationAmt,
            showPlusSign: true,
            semanticType: CurrencySemanticType.mutation,
          );
        }
      }
      return (
        amount: mutationAmt,
        showPlusSign: false,
        semanticType: CurrencySemanticType.mutation,
      );
    }

    if (hasWalletCashflow &&
        (item.trxType == 'RECEIVABLE_OUT' ||
            item.trxType == 'PAYABLE_SETTLE')) {
      return (
        amount: -mutationAmt,
        showPlusSign: false,
        semanticType: CurrencySemanticType.mutation,
      );
    }

    if (hasWalletCashflow &&
        (item.trxType == 'DEBT_IN' || item.trxType == 'RECEIVABLE_SETTLE')) {
      return (
        amount: mutationAmt,
        showPlusSign: true,
        semanticType: CurrencySemanticType.mutation,
      );
    }

    // Mutasi non-tunai (wallet_id == null, mis. Barang/Traktiran atau Auto-Netting non-tunai)
    return (
      amount: mutationAmt,
      showPlusSign: false,
      semanticType: CurrencySemanticType.mutation,
    );
  }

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

    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double categoryColWidth = screenWidth < 360
        ? (isSelectionMode ? 84 : 94)
        : (isSelectionMode ? 104 : 118);
    final double maxAmountWidth = screenWidth < 360 ? 86 : 112;

    // Talangan Penuh 100% ke banyak teman -> pecah per teman agar setiap porsi
    // langsung terlihat jelas tanpa menjumlahkan ganda dengan total.
    final List<SplitShareItemModel> validFullShares = item.isFullTalangan
        ? item.splitShares
            .where((SplitShareItemModel s) => s.amount > 0)
            .toList()
        : const <SplitShareItemModel>[];
    if (item.isFullTalangan && validFullShares.length > 1) {
      return Column(
        children: <Widget>[
          for (int idx = 0; idx < validFullShares.length; idx++) ...<Widget>[
            if (idx > 0) const Divider(indent: 14, height: 1),
            _SplitReceivablePairedRow(
              key: Key('full_talangan_share_row_${item.id}_$idx'),
              title: item.note,
              categoryLabel: l10n.splitReceivableRowCategory,
              subtitle: l10n.fullTalanganSubtitle(
                walletName,
                validFullShares[idx].contactName.trim().isNotEmpty
                    ? validFullShares[idx].contactName.trim()
                    : l10n.trxTypeReceivableOut,
              ),
              amount: -validFullShares[idx].amount,
              categoryColWidth: categoryColWidth,
              maxAmountWidth: maxAmountWidth,
              isSelectionMode: isSelectionMode,
              isSelected: isSelected,
              isSelectable: isSelectable,
              showSelectionIcon: isSelectionMode && idx == 0,
              showConnectorIcon: idx > 0,
              onTap: onTap,
              onLongPress: onLongPress,
            ),
          ],
        ],
      );
    }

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
      subtitleText = l10n.splitExpenseShareSubtitle(
        walletName,
        CurrencyFormatter.format(item.totalWalletAmount),
      );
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

    final ({int amount, bool showPlusSign, CurrencySemanticType semanticType})
        amountDisplay = _resolveAmountDisplay();

    final Widget mainRow = InkWell(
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
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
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
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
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
                      if (item.tags.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 4,
                          runSpacing: 2,
                          children: item.tags
                              .take(3)
                              .map(
                                (tag) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceSecondary(context),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: AppColors.border(context),
                                    ),
                                  ),
                                  child: Text(
                                    '#${tag.name}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          fontSize: 10,
                                          color: AppColors.accent(context),
                                        ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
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
                      amount: amountDisplay.amount,
                      showPlusSign: amountDisplay.showPlusSign,
                      semanticType: amountDisplay.semanticType,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!item.isSplitTalangan || item.isFullTalangan) {
      return mainRow;
    }

    final List<({String contactName, int amount})> pairedShares =
        item.splitShares.isNotEmpty
            ? item.splitShares
                .where((SplitShareItemModel s) => s.amount > 0)
                .map(
                  (SplitShareItemModel s) => (
                    contactName: s.contactName.trim().isNotEmpty
                        ? s.contactName.trim()
                        : l10n.trxTypeReceivableOut,
                    amount: s.amount,
                  ),
                )
                .toList()
            : <({String contactName, int amount})>[
                (
                  contactName: item.splitContactsSummary.isNotEmpty
                      ? item.splitContactsSummary
                      : l10n.trxTypeReceivableOut,
                  amount: item.totalWalletAmount - item.pureConsumptionAmount,
                ),
              ];

    return Column(
      children: <Widget>[
        mainRow,
        for (int idx = 0; idx < pairedShares.length; idx++) ...<Widget>[
          const Divider(indent: 14, height: 1),
          _SplitReceivablePairedRow(
            key: Key('split_receivable_row_${item.id}_$idx'),
            title: l10n.splitReceivableRowNote(item.note),
            categoryLabel: l10n.splitReceivableRowCategory,
            subtitle: l10n.splitReceivableRowSubtitle(
              walletName,
              pairedShares[idx].contactName,
            ),
            amount: -pairedShares[idx].amount,
            categoryColWidth: categoryColWidth,
            maxAmountWidth: maxAmountWidth,
            isSelectionMode: isSelectionMode,
            isSelected: isSelected,
            isSelectable: isSelectable,
            showSelectionIcon: false,
            showConnectorIcon: true,
            onTap: onTap,
            onLongPress: onLongPress,
          ),
        ],
      ],
    );
  }
}

class _SplitReceivablePairedRow extends StatelessWidget {
  const _SplitReceivablePairedRow({
    required this.title,
    required this.categoryLabel,
    required this.subtitle,
    required this.amount,
    required this.categoryColWidth,
    required this.maxAmountWidth,
    required this.isSelectionMode,
    required this.isSelected,
    required this.isSelectable,
    required this.showSelectionIcon,
    required this.showConnectorIcon,
    required this.onTap,
    required this.onLongPress,
    super.key,
  });

  final String title;
  final String categoryLabel;
  final String subtitle;
  final int amount;
  final double categoryColWidth;
  final double maxAmountWidth;
  final bool isSelectionMode;
  final bool isSelected;
  final bool isSelectable;
  final bool showSelectionIcon;
  final bool showConnectorIcon;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final Color mutationColor = AppColors.mutation(context);
    final Color rowBg = isSelected
        ? AppColors.accent(context).withValues(alpha: 0.08)
        : mutationColor.withValues(alpha: 0.04);

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Ink(
        decoration: BoxDecoration(
          color: rowBg,
          border: Border(
            left: BorderSide(
              color: mutationColor.withValues(alpha: 0.7),
              width: 2.5,
            ),
          ),
        ),
        child: Opacity(
          opacity: (isSelectionMode && !isSelectable) ? 0.45 : 1.0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(11.5, 9, 14, 9),
            child: Row(
              children: <Widget>[
                if (isSelectionMode)
                  showSelectionIcon
                      ? Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Icon(
                            isSelected
                                ? LucideIcons.circleCheck
                                : LucideIcons.circle,
                            size: 18,
                            color: isSelected
                                ? AppColors.accent(context)
                                : AppColors.textSecondary(context),
                          ),
                        )
                      : const SizedBox(width: 28),
                SizedBox(
                  width: categoryColWidth,
                  child: Row(
                    children: <Widget>[
                      Icon(
                        showConnectorIcon
                            ? LucideIcons.cornerDownRight
                            : LucideIcons.arrowUpRight,
                        size: showConnectorIcon ? 13 : 15,
                        color: mutationColor,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          categoryLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: mutationColor,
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
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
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
                      amount: amount,
                      semanticType: CurrencySemanticType.mutation,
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
