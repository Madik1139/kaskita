import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/transaction_model.dart';

/// Bagian "Sekalian Talangi Teman" (Inline Multi-Split Expense) pada form Pengeluaran.
class SplitExpenseSection extends StatelessWidget {
  const SplitExpenseSection({
    required this.enabled,
    required this.onToggle,
    required this.totalWalletAmount,
    required this.splitShares,
    required this.activeSplitIndex,
    required this.onSelectSplitAmountInput,
    required this.onSelectSplitContact,
    required this.onAddSplitRow,
    required this.onRemoveSplitRow,
    required this.onSplitEqualWithMe,
    required this.onSplitEqualFriendsOnly,
    required this.contacts,
    this.isAutoEqualWithMe = false,
    this.isAutoFriendsOnly = false,
    this.onAddContactForIndex,
    this.dueDate,
    this.onPickDueDate,
    this.onClearDueDate,
    super.key,
  });

  static const int _addContactSentinelId = -1;

  final bool enabled;
  final ValueChanged<bool> onToggle;
  final int totalWalletAmount;
  final List<SplitShareItemModel> splitShares;
  final int? activeSplitIndex;
  final ValueChanged<int> onSelectSplitAmountInput;
  final void Function(int index, int? contactId, String contactName)
      onSelectSplitContact;
  final VoidCallback onAddSplitRow;
  final ValueChanged<int> onRemoveSplitRow;
  final VoidCallback onSplitEqualWithMe;
  final VoidCallback onSplitEqualFriendsOnly;
  final List<ContactOptionModel> contacts;
  final bool isAutoEqualWithMe;
  final bool isAutoFriendsOnly;
  final ValueChanged<int>? onAddContactForIndex;
  final DateTime? dueDate;
  final VoidCallback? onPickDueDate;
  final VoidCallback? onClearDueDate;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Color accent = AppColors.accent(context);
    final int totalFriendShare = splitShares.fold<int>(
      0,
      (int sum, SplitShareItemModel s) => sum + s.amount,
    );
    final bool isOverSplit = totalFriendShare > totalWalletAmount;
    final int pureExpense =
        (totalWalletAmount - totalFriendShare).clamp(0, totalWalletAmount);
    final bool isFullAdvance =
        !isOverSplit && totalFriendShare > 0 && pureExpense == 0;

    return TactileCard(
      backgroundColor: enabled
          ? accent.withValues(alpha: 0.06)
          : AppColors.surfaceSecondary(context),
      borderColor: enabled ? accent : AppColors.border(context),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SwitchListTile(
            value: enabled,
            onChanged: onToggle,
            dense: true,
            contentPadding: EdgeInsets.zero,
            secondary: Icon(
              LucideIcons.users,
              size: 17,
              color: enabled ? accent : AppColors.textSecondary(context),
            ),
            title: Text(
              l10n.splitExpenseToggleTitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            subtitle: Text(
              l10n.splitExpenseToggleSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          AnimatedSize(
            duration: AppMotion.durationOf(context, AppMotion.medium),
            curve: AppMotion.enterCurve,
            alignment: Alignment.topCenter,
            child: enabled
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Divider(height: 14),
                      for (int i = 0; i < splitShares.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: 8),
                        _SplitParticipantRow(
                          index: i,
                          share: splitShares[i],
                          contacts: contacts,
                          usedContactIds: <int>{
                            for (int j = 0; j < splitShares.length; j++)
                              if (j != i && splitShares[j].contactId != null)
                                splitShares[j].contactId!,
                          },
                          isEditingAmount: activeSplitIndex == i,
                          isOverSplit: isOverSplit,
                          canRemove: splitShares.length > 1,
                          onSelectAmount: () => onSelectSplitAmountInput(i),
                          onSelectContact: (int? cId, String cName) =>
                              onSelectSplitContact(i, cId, cName),
                          onAddContact: onAddContactForIndex == null
                              ? null
                              : () => onAddContactForIndex!(i),
                          onRemove: () => onRemoveSplitRow(i),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          TextButton.icon(
                            onPressed: onAddSplitRow,
                            icon: const Icon(LucideIcons.userPlus, size: 15),
                            label: Text(l10n.splitAddFriendBtn),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                          const Spacer(),
                          if (onPickDueDate != null)
                            dueDate != null
                                ? InputChip(
                                    avatar: const Icon(
                                      LucideIcons.calendarClock,
                                      size: 14,
                                    ),
                                    label: Text(
                                      DateFormatter.mediumDate(
                                        dueDate!,
                                        localeCode: context.currentLanguageCode,
                                      ),
                                    ),
                                    onPressed: onPickDueDate,
                                    onDeleted: onClearDueDate,
                                  )
                                : ActionChip(
                                    avatar: const Icon(
                                      LucideIcons.calendarClock,
                                      size: 14,
                                    ),
                                    label: Text(l10n.dueDateLabel),
                                    onPressed: onPickDueDate,
                                  ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton.icon(
                              style: isAutoEqualWithMe
                                  ? OutlinedButton.styleFrom(
                                      backgroundColor:
                                          accent.withValues(alpha: 0.14),
                                      foregroundColor: accent,
                                      side: BorderSide(
                                        color: accent,
                                        width: 1.5,
                                      ),
                                    )
                                  : null,
                              onPressed: onSplitEqualWithMe,
                              icon: const Icon(LucideIcons.divide, size: 14),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(l10n.splitEqualWithMeBtn),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: isAutoFriendsOnly
                                  ? OutlinedButton.styleFrom(
                                      backgroundColor:
                                          accent.withValues(alpha: 0.14),
                                      foregroundColor: accent,
                                      side: BorderSide(
                                        color: accent,
                                        width: 1.5,
                                      ),
                                    )
                                  : null,
                              onPressed: onSplitEqualFriendsOnly,
                              icon: const Icon(LucideIcons.users, size: 14),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(l10n.splitEqualFriendsOnlyBtn),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _SplitSummaryBanner(
                        l10n: l10n,
                        totalWalletAmount: totalWalletAmount,
                        pureExpense: pureExpense,
                        totalFriendShare: totalFriendShare,
                        splitShares: splitShares,
                        isOverSplit: isOverSplit,
                        isFullAdvance: isFullAdvance,
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _SplitParticipantRow extends StatelessWidget {
  const _SplitParticipantRow({
    required this.index,
    required this.share,
    required this.contacts,
    required this.usedContactIds,
    required this.isEditingAmount,
    required this.isOverSplit,
    required this.canRemove,
    required this.onSelectAmount,
    required this.onSelectContact,
    required this.onAddContact,
    required this.onRemove,
  });

  final int index;
  final SplitShareItemModel share;
  final List<ContactOptionModel> contacts;
  final Set<int> usedContactIds;
  final bool isEditingAmount;
  final bool isOverSplit;
  final bool canRemove;
  final VoidCallback onSelectAmount;
  final void Function(int? contactId, String contactName) onSelectContact;
  final VoidCallback? onAddContact;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Color accent = AppColors.accent(context);
    final Color negative = AppColors.negative(context);
    final List<ContactOptionModel> availableContacts = contacts
        .where(
          (ContactOptionModel c) =>
              c.id == share.contactId || !usedContactIds.contains(c.id),
        )
        .toList();
    final int? validSelectedId = availableContacts.any(
      (ContactOptionModel c) => c.id == share.contactId,
    )
        ? share.contactId
        : null;

    return Row(
      children: <Widget>[
        Expanded(
          flex: 5,
          child: InputDecorator(
            decoration: const InputDecoration(
              isDense: true,
              prefixIcon: Icon(LucideIcons.user, size: 15),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
              border: OutlineInputBorder(),
            ),
            isEmpty: validSelectedId == null,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: validSelectedId,
                isExpanded: true,
                isDense: true,
                hint: Text(
                  l10n.selectContactLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                items: <DropdownMenuItem<int>>[
                  ...availableContacts.map(
                    (ContactOptionModel c) => DropdownMenuItem<int>(
                      value: c.id,
                      child: Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (onAddContact != null)
                    DropdownMenuItem<int>(
                      value: SplitExpenseSection._addContactSentinelId,
                      child: Row(
                        children: <Widget>[
                          Icon(LucideIcons.userPlus, size: 14, color: accent),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              l10n.addContactTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                onChanged: (int? val) {
                  if (val == SplitExpenseSection._addContactSentinelId) {
                    onAddContact?.call();
                    return;
                  }
                  if (val == null) {
                    onSelectContact(null, '');
                    return;
                  }
                  final ContactOptionModel? picked = contacts
                      .where((ContactOptionModel c) => c.id == val)
                      .firstOrNull;
                  onSelectContact(val, picked?.name ?? '');
                },
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: Semantics(
            button: true,
            selected: isEditingAmount,
            child: InkWell(
              onTap: onSelectAmount,
              borderRadius: BorderRadius.circular(8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  alignment: Alignment.centerRight,
                  decoration: BoxDecoration(
                    color: AppColors.surface(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isOverSplit
                          ? negative
                          : (isEditingAmount
                              ? accent
                              : AppColors.inputBorder(context)),
                      width: (isEditingAmount || isOverSplit) ? 1.5 : 1,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: TabularCurrencyText(
                      amount: share.amount,
                      fontSize: 14,
                      semanticType: isOverSplit
                          ? CurrencySemanticType.negative
                          : CurrencySemanticType.positive,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (canRemove) ...<Widget>[
          const SizedBox(width: 4),
          IconButton(
            onPressed: onRemove,
            tooltip: l10n.splitRemoveFriendTooltip,
            icon: Icon(
              LucideIcons.x,
              size: 16,
              color: AppColors.textSecondary(context),
            ),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            padding: EdgeInsets.zero,
          ),
        ],
      ],
    );
  }
}

class _SplitSummaryBanner extends StatelessWidget {
  const _SplitSummaryBanner({
    required this.l10n,
    required this.totalWalletAmount,
    required this.pureExpense,
    required this.totalFriendShare,
    required this.splitShares,
    required this.isOverSplit,
    required this.isFullAdvance,
  });

  final AppLocalizations l10n;
  final int totalWalletAmount;
  final int pureExpense;
  final int totalFriendShare;
  final List<SplitShareItemModel> splitShares;
  final bool isOverSplit;
  final bool isFullAdvance;

  @override
  Widget build(BuildContext context) {
    final Color negative = AppColors.negative(context);
    final Color mutation = AppColors.mutation(context);
    final String summaryText;
    if (isOverSplit) {
      summaryText = l10n.errSplitAmountExceedsTotal;
    } else if (splitShares.length == 1) {
      final String label = splitShares.first.contactName.trim().isNotEmpty
          ? splitShares.first.contactName.trim()
          : l10n.selectContactLabel;
      summaryText = l10n.splitSummaryText(
        CurrencyFormatter.format(totalWalletAmount),
        CurrencyFormatter.format(pureExpense),
        label,
        CurrencyFormatter.format(totalFriendShare),
      );
    } else {
      summaryText = l10n.splitMultiSummaryText(
        CurrencyFormatter.format(totalWalletAmount),
        CurrencyFormatter.format(pureExpense),
        splitShares.length,
        CurrencyFormatter.format(totalFriendShare),
      );
    }

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: isOverSplit
              ? AppColors.negativeBg(context)
              : (isFullAdvance
                  ? AppColors.mutationBg(context)
                  : AppColors.surface(context)),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isOverSplit
                ? negative
                : (isFullAdvance ? mutation : AppColors.border(context)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              summaryText,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isOverSplit
                        ? negative
                        : AppColors.textPrimary(context),
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
            ),
            if (isFullAdvance) ...<Widget>[
              const SizedBox(height: 3),
              Text(
                l10n.splitFullTalanganInfo,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: mutation,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
