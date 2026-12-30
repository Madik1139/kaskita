import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';

class TransactionFormAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const TransactionFormAppBar({
    required this.isEditing,
    required this.isSubmitting,
    required this.readyToSave,
    required this.onSaveOrNext,
    this.onSaveAndContinue,
    this.onOpenTemplates,
    this.editingFriendShare = false,
    this.isLocked = false,
    this.onDelete,
    super.key,
  });

  final bool isEditing;
  final bool isSubmitting;
  final bool readyToSave;
  final bool editingFriendShare;
  final bool isLocked;
  final VoidCallback onSaveOrNext;
  final VoidCallback? onSaveAndContinue;
  final VoidCallback? onOpenTemplates;
  final VoidCallback? onDelete;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppBar(
      title: Text(
        isEditing ? l10n.editTransactionTitle : l10n.recordTransactionBtn,
      ),
      actions: <Widget>[
        if (!isEditing && !isLocked && onOpenTemplates != null)
          IconButton(
            key: const Key('trx_form_templates_btn'),
            tooltip: l10n.templatesTooltip,
            visualDensity: VisualDensity.compact,
            onPressed: isSubmitting ? null : onOpenTemplates,
            icon: Icon(
              LucideIcons.star,
              size: 19,
              color: AppColors.textSecondary(context),
            ),
          ),
        if (!isEditing &&
            !isLocked &&
            !editingFriendShare &&
            readyToSave &&
            onSaveAndContinue != null)
          Tooltip(
            message: l10n.saveAndContinueTooltip,
            child: TextButton(
              key: const Key('trx_form_save_and_continue_btn'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: isSubmitting ? null : onSaveAndContinue,
              child: Text(
                l10n.saveAndContinueBtn,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        if (isEditing && !isLocked && onDelete != null)
          IconButton(
            tooltip: l10n.delete,
            onPressed: isSubmitting ? null : onDelete,
            icon: Icon(
              LucideIcons.trash2,
              size: 19,
              color: AppColors.negative(context),
            ),
          ),
        if (!isLocked)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: isSubmitting ? null : onSaveOrNext,
              icon: const Icon(LucideIcons.check, size: 17),
              label: Text(
                editingFriendShare
                    ? l10n.doneStepBtn
                    : (readyToSave ? l10n.save : l10n.nextStepBtn),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
  }
}

/// Bagian atas form Transaksi:
/// - Pemilih Mode Transaksi (tanpa geser horizontal)
/// - Field Tanggal terpisah (dengan tombol cepat Hari Ini / Kemarin & kalender)
/// - Field Nominal terpisah
class TransactionFormHeader extends StatelessWidget {
  const TransactionFormHeader({
    required this.isEditing,
    required this.trxType,
    required this.totalWalletAmount,
    required this.trxDate,
    required this.hasExplicitTime,
    required this.isAmountFocused,
    required this.onSelectMode,
    required this.onOpenTransfer,
    required this.onFocusTotalAmount,
    required this.onPickTrxDate,
    required this.onPickTrxTime,
    required this.onSelectQuickDate,
    this.makeRecurring = false,
    this.onToggleMakeRecurring,
    super.key,
  });

  final bool isEditing;
  final String trxType;
  final int totalWalletAmount;
  final DateTime trxDate;
  final bool hasExplicitTime;
  final bool isAmountFocused;
  final bool makeRecurring;
  final VoidCallback? onToggleMakeRecurring;
  final ValueChanged<String> onSelectMode;
  final VoidCallback onOpenTransfer;
  final VoidCallback onFocusTotalAmount;
  final VoidCallback onPickTrxDate;
  final VoidCallback onPickTrxTime;
  final ValueChanged<DateTime> onSelectQuickDate;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime yesterday = today.subtract(const Duration(days: 1));
    final bool isToday = _isSameDay(trxDate, today);
    final bool isYesterday = _isSameDay(trxDate, yesterday);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            _buildModeChip(l10n.modeExpense, 'EXPENSE'),
            _buildModeChip(l10n.modeIncome, 'INCOME'),
            _buildModeChip(l10n.modeReceivable, 'RECEIVABLE_OUT'),
            _buildModeChip(l10n.modePayable, 'DEBT_IN'),
            if (!isEditing)
              ActionChip(
                avatar: const Icon(LucideIcons.arrowLeftRight, size: 14),
                label: Text(l10n.modeTransfer),
                visualDensity: VisualDensity.compact,
                onPressed: onOpenTransfer,
              ),
          ],
        ),
        const SizedBox(height: 8),
        // Field Tanggal & Jam Terpisah (1 baris ringkas agar Dompet/Kategori tetap terlihat di atas Numpad)
        TactileCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            children: <Widget>[
              Expanded(
                flex: 3,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Tooltip(
                        message: l10n.transactionDateLabel,
                        child: InkWell(
                          key: const Key('trx_form_date_picker'),
                          onTap: onPickTrxDate,
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  LucideIcons.calendar,
                                  size: 16,
                                  color: AppColors.accent(context),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  DateFormatter.mediumDate(
                                    trxDate,
                                    localeCode: langCode,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 20,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        color: AppColors.border(context),
                      ),
                      Tooltip(
                        message: l10n.pickTimeTooltip,
                        child: InkWell(
                          key: const Key('trx_form_time_picker'),
                          onTap: onPickTrxTime,
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  LucideIcons.clock,
                                  size: 15,
                                  color: AppColors.accent(context),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  hasExplicitTime
                                      ? DateFormatter.time24(trxDate)
                                      : '--:--',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: hasExplicitTime
                                        ? null
                                        : AppColors.textSecondary(context),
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
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        _QuickDatePill(
                          label: l10n.dateYesterday,
                          selected: isYesterday,
                          onTap: () => onSelectQuickDate(yesterday),
                        ),
                        const SizedBox(width: 4),
                        _QuickDatePill(
                          label: l10n.dateToday,
                          selected: isToday,
                          onTap: () => onSelectQuickDate(today),
                        ),
                        if (!isEditing &&
                            (trxType == 'EXPENSE' || trxType == 'INCOME') &&
                            onToggleMakeRecurring != null) ...<Widget>[
                          const SizedBox(width: 4),
                          Tooltip(
                            message: l10n.makeRecurringTooltip,
                            child: InkWell(
                              key: const Key('trx_form_make_recurring_btn'),
                              onTap: onToggleMakeRecurring,
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: makeRecurring
                                      ? AppColors.accent(context)
                                          .withValues(alpha: 0.14)
                                      : AppColors.surfaceSecondary(context),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: makeRecurring
                                        ? AppColors.accent(context)
                                        : AppColors.border(context),
                                  ),
                                ),
                                child: Icon(
                                  LucideIcons.repeat,
                                  size: 14,
                                  color: makeRecurring
                                      ? AppColors.accent(context)
                                      : AppColors.textSecondary(context),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isEditing &&
            makeRecurring &&
            (trxType == 'EXPENSE' || trxType == 'INCOME')) ...<Widget>[
          const SizedBox(height: 6),
          Container(
            key: const Key('trx_form_recurring_banner'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.accent(context).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.accent(context).withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  LucideIcons.repeat,
                  size: 14,
                  color: AppColors.accent(context),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.makeRecurringSubtitle(trxDate.day),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.accent(context),
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 6),
        // Field Nominal Terpisah
        TactileCard(
          onTap: onFocusTotalAmount,
          backgroundColor: AppColors.surfaceSecondary(context),
          borderColor: isAmountFocused
              ? AppColors.accent(context)
              : AppColors.border(context),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                l10n.transactionAmountLabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: isAmountFocused
                          ? AppColors.accent(context)
                          : AppColors.textSecondary(context),
                    ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: TabularCurrencyText(
                    amount: totalWalletAmount,
                    fontSize: 28,
                    semanticType: trxType == 'INCOME'
                        ? CurrencySemanticType.positive
                        : trxType == 'EXPENSE'
                            ? CurrencySemanticType.negative
                            : CurrencySemanticType.mutation,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildModeChip(String label, String modeValue) {
    return ChoiceChip(
      label: Text(label),
      selected: trxType == modeValue,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => onSelectMode(modeValue),
    );
  }
}

class _QuickDatePill extends StatelessWidget {
  const _QuickDatePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = AppColors.accent(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.14)
              : AppColors.surfaceSecondary(context),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? accent : AppColors.border(context),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? accent : AppColors.textSecondary(context),
          ),
        ),
      ),
    );
  }
}
