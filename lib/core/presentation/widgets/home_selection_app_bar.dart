import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../features/transactions/models/transaction_model.dart';
import '../../../features/transactions/presentation/widgets/bulk_edit_transactions_sheet.dart';
import '../../../features/transactions/presentation/widgets/transaction_form_sheet.dart';
import '../../../features/transactions/providers/transaction_provider.dart';
import '../../../features/transactions/providers/transaction_selection_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../errors/app_exception.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_motion.dart';
import '../../utils/localization_helper.dart';

/// AppBar kontekstual yang muncul di Beranda saat mode pilih banyak
/// (multi-select) catatan transaksi sedang aktif.
class HomeSelectionAppBar extends ConsumerWidget
    implements PreferredSizeWidget {
  const HomeSelectionAppBar({
    required this.selectedIds,
    required this.periodState,
    super.key,
  });

  final Set<int> selectedIds;
  final TransactionsPeriodState? periodState;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  List<TransactionItemModel> _resolveSelectableInView(WidgetRef ref) {
    final TransactionsPeriodState? state = periodState;
    if (state == null) {
      return const <TransactionItemModel>[];
    }
    final LedgerViewSubTab activeSubTab =
        ref.watch(selectedLedgerSubTabProvider);
    final List<TransactionItemModel> sourceItems;
    if (activeSubTab == LedgerViewSubTab.calendar) {
      final DateTime day = ref.watch(selectedCalendarDayProvider);
      sourceItems =
          state.groupForDate(day)?.items ?? const <TransactionItemModel>[];
    } else {
      sourceItems = state.monthTransactions;
    }
    return sourceItems
        .where(TransactionSelectionNotifier.isSelectable)
        .toList();
  }

  List<TransactionItemModel> _resolveSelectedItems() {
    final TransactionsPeriodState? state = periodState;
    if (state == null) {
      return const <TransactionItemModel>[];
    }
    return state.monthTransactions
        .where((TransactionItemModel item) => selectedIds.contains(item.id))
        .toList();
  }

  Future<void> _handleEdit(
    BuildContext context,
    WidgetRef ref,
    List<TransactionItemModel> selectedItems,
  ) async {
    if (selectedItems.isEmpty) {
      return;
    }
    if (selectedItems.length == 1) {
      ref.read(transactionSelectionProvider.notifier).clear();
      await TransactionFormSheet.show(
        context,
        editingItem: selectedItems.first,
      );
      return;
    }
    final bool? updated = await BulkEditTransactionsSheet.show(
      context,
      selectedItems: selectedItems,
    );
    if (updated == true && context.mounted) {
      ref.read(transactionSelectionProvider.notifier).clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.bulkEditSuccessMsg(selectedItems.length),
          ),
        ),
      );
    }
  }

  Future<void> _handleDelete(
    BuildContext context,
    WidgetRef ref,
    List<TransactionItemModel> selectedItems,
  ) async {
    if (selectedItems.isEmpty) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await AppMotion.showSmoothDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.bulkDeleteConfirmTitle(selectedItems.length)),
        content: Text(l10n.bulkDeleteConfirmSubtitle),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.negative(ctx),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    try {
      await ref.read(transactionsProvider.notifier).bulkDeleteTransactions(
            selectedItems.map((TransactionItemModel e) => e.id).toList(),
          );
      ref.read(transactionSelectionProvider.notifier).clear();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.bulkDeleteSuccessMsg(selectedItems.length)),
          ),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final List<TransactionItemModel> selectableInView =
        _resolveSelectableInView(ref);
    final List<TransactionItemModel> selectedItems = _resolveSelectedItems();
    final bool allSelected = selectableInView.isNotEmpty &&
        selectableInView.every(
          (TransactionItemModel item) => selectedIds.contains(item.id),
        );
    final bool canBulkEdit = selectedItems.isNotEmpty &&
        selectedItems.every(TransactionSelectionNotifier.isBulkEditable);

    return AppBar(
      leading: IconButton(
        onPressed: () => ref.read(transactionSelectionProvider.notifier).clear(),
        icon: const Icon(LucideIcons.x),
        tooltip: l10n.cancelSelectionTooltip,
      ),
      title: Text(l10n.selectedCountLabel(selectedIds.length)),
      actions: <Widget>[
        IconButton(
          onPressed: selectableInView.isEmpty
              ? null
              : () {
                  final TransactionSelectionNotifier notifier =
                      ref.read(transactionSelectionProvider.notifier);
                  if (allSelected) {
                    notifier.clear();
                  } else {
                    notifier.selectAll(
                      selectableInView.map((TransactionItemModel e) => e.id),
                    );
                  }
                },
          icon: const Icon(LucideIcons.checkCheck),
          tooltip: allSelected
              ? l10n.deselectAllTooltip
              : l10n.selectAllTooltip,
        ),
        IconButton(
          onPressed: canBulkEdit
              ? () => _handleEdit(context, ref, selectedItems)
              : null,
          icon: const Icon(LucideIcons.pencil),
          tooltip: canBulkEdit
              ? l10n.edit
              : l10n.bulkEditUnsupportedTooltip,
        ),
        IconButton(
          onPressed: selectedItems.isEmpty
              ? null
              : () => _handleDelete(context, ref, selectedItems),
          icon: Icon(
            LucideIcons.trash2,
            color: selectedItems.isEmpty
                ? null
                : AppColors.negative(context),
          ),
          tooltip: l10n.delete,
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

