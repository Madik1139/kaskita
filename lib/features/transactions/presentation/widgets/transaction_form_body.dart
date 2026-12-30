import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../debts/presentation/widgets/debt_smart_alert_banners.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../models/tag_model.dart';
import '../../models/transaction_model.dart';
import 'receipt_attachment_section.dart';
import 'split_expense_section.dart';
import 'transaction_bottom_panels.dart';
import 'transaction_context_selectors.dart';
import 'transaction_form_header.dart';
import 'transaction_note_field.dart';
import 'transaction_tag_selector.dart';

/// Bagian isi gulir (scrollable body) untuk layar penuh `TransactionFormSheet`.
class TransactionFormBody extends StatelessWidget {
  const TransactionFormBody({
    required this.l10n,
    required this.isEditing,
    required this.trxType,
    required this.totalWalletAmount,
    required this.trxDate,
    required this.hasExplicitTime,
    required this.activePanel,
    required this.editingFriendShare,
    required this.wallets,
    required this.effectiveWalletId,
    required this.modeCategories,
    required this.effectiveCategoryId,
    required this.contacts,
    required this.selectedContactId,
    required this.contactNameController,
    required this.dueDate,
    required this.fallbackWalletName,
    required this.isSplitTalangan,
    required this.splitShares,
    required this.activeSplitIndex,
    required this.existingReceivableAmount,
    required this.noteFieldKey,
    required this.noteController,
    required this.noteFocusNode,
    required this.noteSuggestions,
    required this.descriptionController,
    required this.descriptionFocusNode,
    required this.existingReceiptFileName,
    required this.pendingReceiptTempPath,
    required this.removeExistingReceipt,
    required this.onTapVoiceInput,
    required this.onTapReceiptScan,
    required this.onRemoveReceiptPhoto,
    required this.onReplaceReceiptPhoto,
    required this.onSelectMode,
    required this.onOpenTransfer,
    required this.onFocusTotalAmount,
    required this.onPickTrxDate,
    required this.onPickTrxTime,
    required this.onSelectQuickDate,
    required this.onTapWalletField,
    required this.onTapCategoryField,
    required this.onSelectContact,
    required this.onPickDueDate,
    required this.onClearDueDate,
    required this.onApplyAutoNetting,
    required this.onCloseNoteToNumpad,
    required this.onToggleSplit,
    required this.onSelectSplitAmountInput,
    required this.onSelectSplitContact,
    required this.onAddSplitRow,
    required this.onRemoveSplitRow,
    required this.onSplitEqualWithMe,
    required this.onSplitEqualFriendsOnly,
    required this.onAddContactForIndex,
    this.splitSectionKey,
    this.isAutoEqualWithMe = false,
    this.isAutoFriendsOnly = false,
    this.isLocked = false,
    this.makeRecurring = false,
    this.onToggleMakeRecurring,
    this.availableTags = const <TagModel>[],
    this.selectedTagIds = const <int>{},
    this.onToggleTag,
    this.onCreateTag,
    this.onOpenLinkedContact,
    super.key,
  });

  final AppLocalizations l10n;
  final bool isEditing;
  final String trxType;
  final int totalWalletAmount;
  final DateTime trxDate;
  final bool hasExplicitTime;
  final TransactionInputPanel activePanel;
  final bool editingFriendShare;
  final List<WalletModel> wallets;
  final int effectiveWalletId;
  final List<CategoryModel> modeCategories;
  final int? effectiveCategoryId;
  final List<ContactOptionModel> contacts;
  final int? selectedContactId;
  final TextEditingController contactNameController;
  final DateTime? dueDate;
  final String? fallbackWalletName;
  final bool isSplitTalangan;
  final List<SplitShareItemModel> splitShares;
  final int? activeSplitIndex;
  final int existingReceivableAmount;
  final GlobalKey noteFieldKey;
  final TextEditingController noteController;
  final FocusNode noteFocusNode;
  final List<String> noteSuggestions;
  final TextEditingController descriptionController;
  final FocusNode descriptionFocusNode;
  final String? existingReceiptFileName;
  final String? pendingReceiptTempPath;
  final bool removeExistingReceipt;
  final VoidCallback onTapVoiceInput;
  final VoidCallback onTapReceiptScan;
  final VoidCallback onRemoveReceiptPhoto;
  final VoidCallback onReplaceReceiptPhoto;
  final ValueChanged<String> onSelectMode;
  final VoidCallback onOpenTransfer;
  final VoidCallback onFocusTotalAmount;
  final VoidCallback onPickTrxDate;
  final VoidCallback onPickTrxTime;
  final ValueChanged<DateTime> onSelectQuickDate;
  final VoidCallback onTapWalletField;
  final VoidCallback onTapCategoryField;
  final ValueChanged<int?> onSelectContact;
  final VoidCallback onPickDueDate;
  final VoidCallback onClearDueDate;
  final Future<void> Function({required bool nonCashOnly}) onApplyAutoNetting;
  final VoidCallback onCloseNoteToNumpad;
  final ValueChanged<bool> onToggleSplit;
  final ValueChanged<int> onSelectSplitAmountInput;
  final void Function(int index, int? contactId, String contactName)
      onSelectSplitContact;
  final VoidCallback onAddSplitRow;
  final ValueChanged<int> onRemoveSplitRow;
  final VoidCallback onSplitEqualWithMe;
  final VoidCallback onSplitEqualFriendsOnly;
  final ValueChanged<int> onAddContactForIndex;
  final GlobalKey? splitSectionKey;
  final bool isAutoEqualWithMe;
  final bool isAutoFriendsOnly;
  final bool isLocked;
  final bool makeRecurring;
  final VoidCallback? onToggleMakeRecurring;
  final List<TagModel> availableTags;
  final Set<int> selectedTagIds;
  final ValueChanged<int>? onToggleTag;
  final Future<void> Function(String name)? onCreateTag;
  final VoidCallback? onOpenLinkedContact;

  @override
  Widget build(BuildContext context) {
    final int totalFriendShare = splitShares.fold<int>(
      0,
      (int sum, SplitShareItemModel s) => sum + s.amount,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (isLocked) ...<Widget>[
            TactileCard(
              backgroundColor: AppColors.warningBg(context),
              borderColor: AppColors.warning(context).withValues(alpha: 0.45),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        LucideIcons.lock,
                        size: 16,
                        color: AppColors.warning(context),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.lockedTransactionBannerTitle,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.warning(context),
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.lockedTransactionBannerSubtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textPrimary(context),
                        ),
                  ),
                  if (onOpenLinkedContact != null) ...<Widget>[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: onOpenLinkedContact,
                      icon: const Icon(LucideIcons.bookUser, size: 15),
                      label: Text(l10n.openInDebtBookBtn),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          IgnorePointer(
            ignoring: isLocked,
            child: Opacity(
              opacity: isLocked ? 0.65 : 1.0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TransactionFormHeader(
            isEditing: isEditing,
            trxType: trxType,
            totalWalletAmount: totalWalletAmount,
            trxDate: trxDate,
            hasExplicitTime: hasExplicitTime,
            isAmountFocused:
                activePanel == TransactionInputPanel.numpad &&
                    !editingFriendShare,
            onSelectMode: onSelectMode,
            onOpenTransfer: onOpenTransfer,
            onFocusTotalAmount: onFocusTotalAmount,
            onPickTrxDate: onPickTrxDate,
            onPickTrxTime: onPickTrxTime,
            onSelectQuickDate: onSelectQuickDate,
            makeRecurring: makeRecurring,
            onToggleMakeRecurring: onToggleMakeRecurring,
          ),
          const SizedBox(height: 6),
          TransactionContextSelectors(
            trxType: trxType,
            activePanel: activePanel,
            wallets: wallets,
            selectedWalletId: effectiveWalletId,
            onTapWalletField: onTapWalletField,
            modeCategories: modeCategories,
            selectedCategoryId: effectiveCategoryId,
            onTapCategoryField: onTapCategoryField,
            contacts: contacts,
            selectedContactId: selectedContactId,
            onSelectContact: onSelectContact,
            contactNameController: contactNameController,
            dueDate: dueDate,
            onPickDueDate: onPickDueDate,
            onClearDueDate: onClearDueDate,
            fallbackWalletName: fallbackWalletName,
          ),
          DebtSmartAlertBanners(
            trxType: trxType,
            isSplitTalangan: isSplitTalangan,
            totalWalletAmount: totalWalletAmount,
            friendShareAmount: totalFriendShare,
            isEditing: isEditing,
            existingReceivableAmount: existingReceivableAmount,
            selectedContact: contacts
                .where((ContactOptionModel c) => c.id == selectedContactId)
                .firstOrNull,
            onApplyAutoNetting: onApplyAutoNetting,
          ),
          const SizedBox(height: 8),
          TransactionNoteField(
            key: noteFieldKey,
            controller: noteController,
            focusNode: noteFocusNode,
            suggestions: noteSuggestions,
            onSelectSuggestion: (_) => onCloseNoteToNumpad(),
            onSubmitted: onCloseNoteToNumpad,
          ),
          const SizedBox(height: 6),
          TransactionDescriptionField(
            controller: descriptionController,
            focusNode: descriptionFocusNode,
            initiallyExpanded: descriptionController.text.trim().isNotEmpty,
          ),
          if (onToggleTag != null && onCreateTag != null) ...<Widget>[
            const SizedBox(height: 6),
            TransactionTagSelector(
              availableTags: availableTags,
              selectedTagIds: selectedTagIds,
              onToggleTag: onToggleTag!,
              onCreateTag: onCreateTag!,
            ),
          ],
          const SizedBox(height: 8),
          SmartInputActionBar(
            onTapVoice: onTapVoiceInput,
            onTapReceiptScan: onTapReceiptScan,
          ),
          if ((pendingReceiptTempPath != null &&
                  pendingReceiptTempPath!.isNotEmpty) ||
              (!removeExistingReceipt &&
                  existingReceiptFileName != null &&
                  existingReceiptFileName!.isNotEmpty)) ...<Widget>[
            const SizedBox(height: 8),
            ReceiptAttachmentSection(
              existingReceiptFileName: existingReceiptFileName,
              pendingTempImagePath: pendingReceiptTempPath,
              removeExistingReceipt: removeExistingReceipt,
              onRemovePhoto: onRemoveReceiptPhoto,
              onReplacePhoto: onReplaceReceiptPhoto,
            ),
          ],
                  if (trxType == 'EXPENSE') ...<Widget>[
                    const SizedBox(height: 10),
                    SplitExpenseSection(
                      key: splitSectionKey,
                      enabled: isSplitTalangan,
                      onToggle: onToggleSplit,
                      totalWalletAmount: totalWalletAmount,
                      splitShares: splitShares,
                      activeSplitIndex: activeSplitIndex,
                      isAutoEqualWithMe: isAutoEqualWithMe,
                      isAutoFriendsOnly: isAutoFriendsOnly,
                      onSelectSplitAmountInput: onSelectSplitAmountInput,
                      onSelectSplitContact: onSelectSplitContact,
                      onAddSplitRow: onAddSplitRow,
                      onRemoveSplitRow: onRemoveSplitRow,
                      onSplitEqualWithMe: onSplitEqualWithMe,
                      onSplitEqualFriendsOnly: onSplitEqualFriendsOnly,
                      contacts: contacts,
                      onAddContactForIndex: onAddContactForIndex,
                      dueDate: dueDate,
                      onPickDueDate: onPickDueDate,
                      onClearDueDate: onClearDueDate,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
