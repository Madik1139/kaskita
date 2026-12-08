import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../debts/presentation/widgets/debt_smart_alert_banners.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../models/transaction_model.dart';
import 'receipt_attachment_section.dart';
import 'split_expense_section.dart';
import 'transaction_bottom_panels.dart';
import 'transaction_context_selectors.dart';
import 'transaction_form_header.dart';
import 'transaction_note_field.dart';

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
    required this.friendShareAmount,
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
    required this.onSelectFriendShareInput,
    required this.onSplitEqual5050,
    required this.onAddContact,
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
  final int friendShareAmount;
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
  final ValueChanged<bool> onSelectFriendShareInput;
  final VoidCallback onSplitEqual5050;
  final VoidCallback onAddContact;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
            friendShareAmount: friendShareAmount,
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
              enabled: isSplitTalangan,
              onToggle: onToggleSplit,
              totalWalletAmount: totalWalletAmount,
              friendShareAmount: friendShareAmount,
              editingFriendShare: editingFriendShare,
              onSelectFriendShareInput: onSelectFriendShareInput,
              onSplitEqual5050: onSplitEqual5050,
              contacts: contacts,
              selectedContactId: selectedContactId,
              onSelectContactId: onSelectContact,
              contactNameController: contactNameController,
              onAddContact: onAddContact,
              dueDate: dueDate,
              onPickDueDate: onPickDueDate,
              onClearDueDate: onClearDueDate,
            ),
          ],
        ],
      ),
    );
  }
}
