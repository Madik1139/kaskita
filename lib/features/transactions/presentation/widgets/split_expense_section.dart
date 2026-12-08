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

/// Bagian "Sekalian Talangi Teman" (Inline Split Expense) pada form Pengeluaran.
class SplitExpenseSection extends StatelessWidget {
  const SplitExpenseSection({
    required this.enabled,
    required this.onToggle,
    required this.totalWalletAmount,
    required this.friendShareAmount,
    required this.editingFriendShare,
    required this.onSelectFriendShareInput,
    required this.onSplitEqual5050,
    required this.contacts,
    required this.selectedContactId,
    required this.onSelectContactId,
    required this.contactNameController,
    this.onAddContact,
    this.dueDate,
    this.onPickDueDate,
    this.onClearDueDate,
    super.key,
  });

  static const int _addContactSentinelId = -1;

  final bool enabled;
  final ValueChanged<bool> onToggle;
  final int totalWalletAmount;
  final int friendShareAmount;
  final bool editingFriendShare;
  final ValueChanged<bool> onSelectFriendShareInput;
  final VoidCallback onSplitEqual5050;
  final List<ContactOptionModel> contacts;
  final int? selectedContactId;
  final ValueChanged<int?> onSelectContactId;
  final TextEditingController contactNameController;
  final VoidCallback? onAddContact;
  final DateTime? dueDate;
  final VoidCallback? onPickDueDate;
  final VoidCallback? onClearDueDate;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Color accent = AppColors.accent(context);
    final Color negative = AppColors.negative(context);
    final bool isOverSplit = friendShareAmount > totalWalletAmount;
    final int pureExpense =
        (totalWalletAmount - friendShareAmount).clamp(0, totalWalletAmount);

    String resolvedContactLabel = contactNameController.text.trim();
    if (selectedContactId != null) {
      for (final ContactOptionModel c in contacts) {
        if (c.id == selectedContactId) {
          resolvedContactLabel = c.name;
          break;
        }
      }
    }
    if (resolvedContactLabel.isEmpty) {
      resolvedContactLabel = l10n.selectContactLabel;
    }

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
            _buildContactDropdown(
              context: context,
              l10n: l10n,
              accent: accent,
            ),
            if (onPickDueDate != null) ...<Widget>[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: dueDate != null
                    ? InputChip(
                        avatar: const Icon(LucideIcons.calendarClock, size: 14),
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
                        avatar: const Icon(LucideIcons.calendarClock, size: 14),
                        label: Text(l10n.dueDateLabel),
                        onPressed: onPickDueDate,
                      ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    onTap: () =>
                        onSelectFriendShareInput(!editingFriendShare),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface(context),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isOverSplit
                              ? negative
                              : (editingFriendShare
                                  ? accent
                                  : AppColors.border(context)),
                          width: (editingFriendShare || isOverSplit) ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.splitFriendShareLabel,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: TabularCurrencyText(
                              amount: friendShareAmount,
                              fontSize: 16,
                              semanticType: isOverSplit
                                  ? CurrencySemanticType.negative
                                  : CurrencySemanticType.positive,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: OutlinedButton.icon(
                    onPressed: onSplitEqual5050,
                    icon: const Icon(LucideIcons.divide, size: 15),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(l10n.splitEqual5050),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Semantics(
              container: true,
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: isOverSplit
                      ? AppColors.negativeBg(context)
                      : AppColors.surface(context),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isOverSplit ? negative : AppColors.border(context),
                  ),
                ),
                child: Text(
                  isOverSplit
                      ? l10n.errSplitAmountExceedsTotal
                      : l10n.splitSummaryText(
                          CurrencyFormatter.format(totalWalletAmount),
                          CurrencyFormatter.format(pureExpense),
                          resolvedContactLabel,
                          CurrencyFormatter.format(friendShareAmount),
                        ),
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
              ),
            ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildContactDropdown({
    required BuildContext context,
    required AppLocalizations l10n,
    required Color accent,
  }) {
    final int? validSelectedId = contacts.any(
      (ContactOptionModel c) => c.id == selectedContactId,
    )
        ? selectedContactId
        : null;

    return InputDecorator(
      decoration: const InputDecoration(
        isDense: true,
        prefixIcon: Icon(LucideIcons.user, size: 16),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 10,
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
            ...contacts.map(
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
                value: _addContactSentinelId,
                child: Row(
                  children: <Widget>[
                    Icon(LucideIcons.userPlus, size: 15, color: accent),
                    const SizedBox(width: 8),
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
            if (val == _addContactSentinelId) {
              onAddContact?.call();
              return;
            }
            if (val == null) {
              onSelectContactId(null);
              contactNameController.clear();
              return;
            }
            final ContactOptionModel? picked = contacts
                .where((ContactOptionModel c) => c.id == val)
                .firstOrNull;
            onSelectContactId(val);
            if (picked != null) {
              contactNameController.text = picked.name;
            }
          },
        ),
      ),
    );
  }
}

