import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../debts/providers/debt_provider.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/recurring_transaction_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/recurring_provider.dart';
import '../../providers/transaction_provider.dart';

/// Helper eksekusi submit, hapus, & auto-netting untuk form Transaksi.
class TransactionFormActions {
  const TransactionFormActions._();

  static int? resolveEffectiveWalletId(
    int? explicitWalletId,
    WidgetRef ref,
    List<WalletModel> wallets,
  ) =>
      explicitWalletId ??
      ref.read(selectedWalletIdProvider) ??
      (wallets.isNotEmpty ? wallets.first.id : null);

  static int existingReceivableAmount(TransactionItemModel? item) {
    if (item == null) return 0;
    if (item.trxType == 'RECEIVABLE_OUT') return item.totalWalletAmount;
    if (item.isSplitTalangan) {
      return item.totalWalletAmount - item.pureConsumptionAmount;
    }
    return 0;
  }

  static Future<bool> submitTransaction({
    required BuildContext context,
    required WidgetRef ref,
    required AppLocalizations l10n,
    required TransactionItemModel? editingItem,
    required String trxType,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required int? explicitWalletId,
    required int? explicitCategoryId,
    required int totalWalletAmount,
    required DateTime trxDate,
    bool includeTime = true,
    required String note,
    String? description,
    required bool isSplitTalangan,
    required int friendShareAmount,
    List<SplitShareItemModel> splitShares = const <SplitShareItemModel>[],
    required int? contactId,
    required String newContactName,
    required DateTime? dueDate,
    String? pendingReceiptTempPath,
    bool removeExistingReceipt = false,
    bool closeAfterSave = true,
    bool makeRecurring = false,
    List<int> tagIds = const <int>[],
  }) async {
    final int? walletId =
        resolveEffectiveWalletId(explicitWalletId, ref, wallets);
    if (walletId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.errWalletRequired)),
      );
      return false;
    }

    int? effectiveCatId;
    if (trxType == 'EXPENSE' || trxType == 'INCOME') {
      effectiveCatId = explicitCategoryId;
      final List<CategoryModel> matching =
          categories.where((CategoryModel c) => c.type == trxType).toList();
      if (effectiveCatId == null ||
          !matching.any((CategoryModel c) => c.id == effectiveCatId)) {
        effectiveCatId = matching.isNotEmpty ? matching.first.id : null;
      }
    }

    final bool shouldCreateRecurring = makeRecurring &&
        editingItem == null &&
        (trxType == 'EXPENSE' || trxType == 'INCOME') &&
        totalWalletAmount > 0;
    final String successMsg = !closeAfterSave
        ? l10n.savedReadyForNextMsg
        : (shouldCreateRecurring
            ? l10n.recurringAddedWithTrxMsg
            : l10n.transactionSavedMsg);

    return _runAction(
      context: context,
      l10n: l10n,
      successMessage: successMsg,
      closeAfterSave: closeAfterSave,
      action: () async {
        String? persistedReceiptName;
        if (pendingReceiptTempPath != null &&
            pendingReceiptTempPath.isNotEmpty) {
          persistedReceiptName = await ref
              .read(receiptStorageServiceProvider)
              .persistReceiptImage(pendingReceiptTempPath);
        }
        try {
          final bool isSplit = trxType == 'EXPENSE' && isSplitTalangan;
          if (editingItem == null) {
            await ref.read(transactionsProvider.notifier).recordTransaction(
                  trxType: trxType,
                  walletId: walletId,
                  totalWalletAmount: totalWalletAmount,
                  trxDate: trxDate,
                  includeTime: includeTime,
                  categoryId: effectiveCatId,
                  note: note,
                  description: description,
                  receiptImagePath: persistedReceiptName,
                  isSplitTalangan: isSplit,
                  friendShareAmount: friendShareAmount,
                  splitShares: splitShares,
                  contactId: contactId,
                  newContactName: newContactName,
                  dueDate: dueDate,
                  tagIds: tagIds,
                );
            if (shouldCreateRecurring) {
              final CategoryModel? cat = categories
                  .where((CategoryModel c) => c.id == effectiveCatId)
                  .firstOrNull;
              final String recurringTitle = note.trim().isNotEmpty
                  ? note.trim()
                  : (cat != null
                      ? LocalizationHelper.localizeCategoryName(cat.name, l10n)
                      : l10n.recurringTitle);
              await ref
                  .read(recurringTransactionsProvider.notifier)
                  .addRecurring(
                    title: recurringTitle,
                    trxType: trxType,
                    walletId: walletId,
                    amount: totalWalletAmount,
                    dayOfMonth: trxDate.day,
                    categoryId: effectiveCatId,
                    lastRecordedYm: RecurringTransactionModel.formatYm(trxDate),
                  );
            }
          } else {
            await ref.read(transactionsProvider.notifier).updateTransaction(
                  transactionId: editingItem.id,
                  trxType: trxType,
                  walletId: walletId,
                  totalWalletAmount: totalWalletAmount,
                  trxDate: trxDate,
                  includeTime: includeTime,
                  categoryId: effectiveCatId,
                  note: note,
                  description: description,
                  receiptImagePath: persistedReceiptName,
                  keepExistingReceipt: !removeExistingReceipt,
                  isSplitTalangan: isSplit,
                  friendShareAmount: friendShareAmount,
                  splitShares: splitShares,
                  contactId: contactId,
                  newContactName: newContactName,
                  dueDate: dueDate,
                  tagIds: tagIds,
                );
          }
        } catch (_) {
          if (persistedReceiptName != null) {
            await ref
                .read(receiptStorageServiceProvider)
                .deleteReceiptImage(persistedReceiptName);
          }
          rethrow;
        }
      },
    );
  }

  static Future<bool> deleteTransaction({
    required BuildContext context,
    required WidgetRef ref,
    required AppLocalizations l10n,
    required TransactionItemModel item,
  }) async {
    final bool? deleteConfirmed = await AppMotion.showSmoothDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.deleteTransactionConfirmTitle),
        content: Text(l10n.deleteTransactionConfirmSubtitle),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.negative(ctx),
              foregroundColor: AppColors.onNegative(ctx),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (deleteConfirmed != true || !context.mounted) {
      return false;
    }

    return _runAction(
      context: context,
      l10n: l10n,
      successMessage: l10n.transactionDeletedMsg,
      action: () async {
        await ref
            .read(transactionsProvider.notifier)
            .deleteTransaction(item.id);
      },
    );
  }

  static Future<bool> applyAutoNetting({
    required BuildContext context,
    required WidgetRef ref,
    required AppLocalizations l10n,
    required List<WalletModel> wallets,
    required int? explicitWalletId,
    required int? contactId,
    required String trxType,
    required int amount,
    required DateTime trxDate,
    bool includeTime = true,
    required String note,
    required DateTime? dueDate,
    required bool nonCashOnly,
  }) async {
    if (contactId == null) return false;
    final int? walletId = nonCashOnly
        ? null
        : resolveEffectiveWalletId(explicitWalletId, ref, wallets);
    if (!nonCashOnly && walletId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.errWalletRequired)),
      );
      return false;
    }
    return _runAction(
      context: context,
      l10n: l10n,
      successMessage: l10n.settlementSuccessMsg,
      action: () => ref
          .read(debtsDirectoryProvider.notifier)
          .recordDebtWithAutoNetting(
            contactId: contactId,
            newDebtType: trxType == 'DEBT_IN' ? 'PAYABLE' : 'RECEIVABLE',
            amount: amount,
            date: trxDate,
            walletId: walletId,
            note: note,
            dueDate: dueDate,
          ),
    );
  }

  static Future<bool> _runAction({
    required BuildContext context,
    required AppLocalizations l10n,
    required String successMessage,
    required Future<void> Function() action,
    bool closeAfterSave = true,
  }) async {
    try {
      await action();
      if (context.mounted) {
        if (closeAfterSave) {
          Navigator.of(context).pop();
        }
        final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(content: Text(successMessage)),
        );
      }
      return true;
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.resolveError(error, l10n))),
        );
      }
      return false;
    }
  }
}
