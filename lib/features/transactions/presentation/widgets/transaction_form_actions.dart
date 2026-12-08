import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/widgets/overdraft_confirm_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../debts/providers/debt_provider.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/transaction_model.dart';
import '../../providers/transaction_provider.dart';

/// Helper eksekusi submit, hapus, & auto-netting untuk form Transaksi.
class TransactionFormActions {
  const TransactionFormActions._();

  static WalletModel? _findWallet(List<WalletModel> wallets, int? walletId) {
    if (walletId == null) return null;
    for (final WalletModel w in wallets) {
      if (w.id == walletId) return w;
    }
    return null;
  }

  static int _signedWalletDelta(String trxType, int amount) {
    if (trxType == 'EXPENSE' || trxType == 'RECEIVABLE_OUT') {
      return -amount;
    }
    if (trxType == 'INCOME' || trxType == 'DEBT_IN') {
      return amount;
    }
    return 0;
  }

  static List<OverdraftWalletImpact> _computeSubmitOverdraftImpacts({
    required TransactionItemModel? editingItem,
    required String trxType,
    required int walletId,
    required int totalWalletAmount,
    required List<WalletModel> wallets,
  }) {
    if (totalWalletAmount <= 0) return const <OverdraftWalletImpact>[];
    final List<OverdraftWalletImpact> impacts = <OverdraftWalletImpact>[];

    if (editingItem == null) {
      final int delta = _signedWalletDelta(trxType, totalWalletAmount);
      final WalletModel? wallet = _findWallet(wallets, walletId);
      if (wallet != null && delta < 0) {
        final int projected = wallet.currentBalance + delta;
        if (projected < 0) {
          impacts.add(
            OverdraftWalletImpact(
              walletName: wallet.name,
              currentBalance: wallet.currentBalance,
              projectedBalance: projected,
            ),
          );
        }
      }
      return impacts;
    }

    final int? oldWalletId = editingItem.walletId;
    final int oldUndoDelta =
        -_signedWalletDelta(editingItem.trxType, editingItem.totalWalletAmount);
    final int newApplyDelta = _signedWalletDelta(trxType, totalWalletAmount);

    if (oldWalletId == walletId) {
      final WalletModel? wallet = _findWallet(wallets, walletId);
      final int netDelta = oldUndoDelta + newApplyDelta;
      if (wallet != null && netDelta < 0) {
        final int projected = wallet.currentBalance + netDelta;
        if (projected < 0) {
          impacts.add(
            OverdraftWalletImpact(
              walletName: wallet.name,
              currentBalance: wallet.currentBalance,
              projectedBalance: projected,
            ),
          );
        }
      }
      return impacts;
    }

    final WalletModel? oldWallet = _findWallet(wallets, oldWalletId);
    if (oldWallet != null && oldUndoDelta < 0) {
      final int projectedOld = oldWallet.currentBalance + oldUndoDelta;
      if (projectedOld < 0) {
        impacts.add(
          OverdraftWalletImpact(
            walletName: oldWallet.name,
            currentBalance: oldWallet.currentBalance,
            projectedBalance: projectedOld,
          ),
        );
      }
    }
    final WalletModel? newWallet = _findWallet(wallets, walletId);
    if (newWallet != null && newApplyDelta < 0) {
      final int projectedNew = newWallet.currentBalance + newApplyDelta;
      if (projectedNew < 0) {
        impacts.add(
          OverdraftWalletImpact(
            walletName: newWallet.name,
            currentBalance: newWallet.currentBalance,
            projectedBalance: projectedNew,
          ),
        );
      }
    }
    return impacts;
  }

  /// Memeriksa apakah penghapusan [item] akan membuat saldo dompet minus,
  /// lalu menampilkan dialog konfirmasi jika diperlukan.
  static Future<bool> confirmDeleteOverdraftIfNeeded({
    required BuildContext context,
    required WidgetRef ref,
    required AppLocalizations l10n,
    required TransactionItemModel item,
  }) async {
    if (item.totalWalletAmount <= 0) return true;
    final List<WalletModel> wallets =
        ref.read(walletsProvider).valueOrNull?.wallets ?? const <WalletModel>[];
    final List<OverdraftWalletImpact> impacts = <OverdraftWalletImpact>[];

    if (item.trxType == 'INCOME' ||
        item.trxType == 'DEBT_IN' ||
        item.trxType == 'RECEIVABLE_SETTLE') {
      final WalletModel? wallet = _findWallet(wallets, item.walletId);
      if (wallet != null) {
        final int projected = wallet.currentBalance - item.totalWalletAmount;
        if (projected < 0) {
          impacts.add(
            OverdraftWalletImpact(
              walletName: wallet.name,
              currentBalance: wallet.currentBalance,
              projectedBalance: projected,
            ),
          );
        }
      }
    } else if (item.trxType == 'TRANSFER' && item.targetWalletId != null) {
      final WalletModel? targetWallet =
          _findWallet(wallets, item.targetWalletId);
      if (targetWallet != null) {
        final int projected =
            targetWallet.currentBalance - item.totalWalletAmount;
        if (projected < 0) {
          impacts.add(
            OverdraftWalletImpact(
              walletName: targetWallet.name,
              currentBalance: targetWallet.currentBalance,
              projectedBalance: projected,
            ),
          );
        }
      }
    }

    if (impacts.isEmpty) return true;
    return showOverdraftConfirmDialog(
      context,
      impacts: impacts,
      confirmLabel: l10n.overdraftConfirmContinueBtn,
    );
  }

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
    required int? contactId,
    required String newContactName,
    required DateTime? dueDate,
    String? pendingReceiptTempPath,
    bool removeExistingReceipt = false,
  }) async {
    final int? walletId =
        resolveEffectiveWalletId(explicitWalletId, ref, wallets);
    if (walletId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.errWalletRequired)),
      );
      return false;
    }

    int? effectiveCatId = explicitCategoryId;
    if (trxType == 'EXPENSE' || trxType == 'INCOME') {
      final List<CategoryModel> matching =
          categories.where((CategoryModel c) => c.type == trxType).toList();
      if (effectiveCatId == null ||
          !matching.any((CategoryModel c) => c.id == effectiveCatId)) {
        effectiveCatId = matching.isNotEmpty ? matching.first.id : null;
      }
    }

    final List<OverdraftWalletImpact> impacts = _computeSubmitOverdraftImpacts(
      editingItem: editingItem,
      trxType: trxType,
      walletId: walletId,
      totalWalletAmount: totalWalletAmount,
      wallets: wallets,
    );
    if (impacts.isNotEmpty) {
      final bool confirmed = await showOverdraftConfirmDialog(
        context,
        impacts: impacts,
      );
      if (!confirmed || !context.mounted) {
        return false;
      }
    }

    return _runAction(
      context: context,
      l10n: l10n,
      successMessage: l10n.transactionSavedMsg,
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
                  contactId: contactId,
                  newContactName: newContactName,
                  dueDate: dueDate,
                );
          } else {
            await ref.read(transactionsProvider.notifier).updateTransaction(
                  transactionId: editingItem.id,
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
                  contactId: contactId,
                  newContactName: newContactName,
                  dueDate: dueDate,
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

    final bool confirmed = await confirmDeleteOverdraftIfNeeded(
      context: context,
      ref: ref,
      l10n: l10n,
      item: item,
    );
    if (!confirmed || !context.mounted) {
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
    if (!nonCashOnly && trxType != 'DEBT_IN') {
      final bool confirmed = await confirmSingleWalletOverdraftIfNeeded(
        context,
        wallets: wallets,
        walletId: walletId,
        outflowAmount: amount,
      );
      if (!confirmed || !context.mounted) return false;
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
  }) async {
    try {
      await action();
      if (context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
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
