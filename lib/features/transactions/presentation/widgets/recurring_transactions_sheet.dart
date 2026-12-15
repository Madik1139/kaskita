import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/custom_numpad.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../core/widgets/tactile_filter_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/category_provider.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/recurring_transaction_model.dart';
import '../../providers/recurring_provider.dart';

/// Banner 1-ketuk di Beranda saat ada Transaksi Berulang yang jatuh tempo bulan ini.
class DueRecurringBanner extends ConsumerWidget {
  const DueRecurringBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<RecurringTransactionModel> items =
        ref.watch(recurringTransactionsProvider).valueOrNull ??
            const <RecurringTransactionModel>[];
    final DateTime now = DateTime.now();
    final List<RecurringTransactionModel> dueItems = items
        .where((RecurringTransactionModel e) => e.isDueThisMonth(now))
        .toList();
    if (dueItems.isEmpty) {
      return const SizedBox.shrink();
    }
    final AppLocalizations l10n = context.l10n;
    final RecurringTransactionModel first = dueItems.first;
    final bool isIncome = first.trxType == 'INCOME';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: TactileCard(
        backgroundColor: AppColors.warningBg(context),
        borderColor: AppColors.warning(context).withValues(alpha: 0.45),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: <Widget>[
            Icon(
              LucideIcons.repeat,
              size: 16,
              color: AppColors.warning(context),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    dueItems.length == 1
                        ? l10n.recurringDueSingleTitle(first.title)
                        : l10n.recurringDueMultiTitle(
                            first.title,
                            dueItems.length - 1,
                          ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(context),
                        ),
                  ),
                  TabularCurrencyText(
                    amount: isIncome ? first.amount : -first.amount,
                    fontSize: 12,
                    semanticType: isIncome
                        ? CurrencySemanticType.positive
                        : CurrencySemanticType.negative,
                    showPlusSign: isIncome,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () async {
                await ref
                    .read(recurringTransactionsProvider.notifier)
                    .recordDueNow(first);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.transactionSavedMsg)),
                  );
                }
              },
              child: Text(l10n.recurringRecordNowBtn),
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal Bottom Sheet untuk mengelola daftar Transaksi Berulang / Tagihan Rutin.
class RecurringTransactionsSheet extends ConsumerStatefulWidget {
  const RecurringTransactionsSheet({super.key});

  static Future<void> show(BuildContext context) =>
      AppMotion.showSmoothBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => const RecurringTransactionsSheet(),
      );

  @override
  ConsumerState<RecurringTransactionsSheet> createState() =>
      _RecurringTransactionsSheetState();
}

class _RecurringTransactionsSheetState
    extends ConsumerState<RecurringTransactionsSheet> {
  final TextEditingController _titleController = TextEditingController();
  String _trxType = 'EXPENSE';
  int? _walletId;
  int? _categoryId;
  int _amount = 0;
  int _dayOfMonth = DateTime.now().day;
  bool _showForm = false;
  bool _isSaving = false;
  String? _errorText;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final AppLocalizations l10n = context.l10n;
    if (_walletId == null) {
      setState(() => _errorText = l10n.errWalletRequired);
      return;
    }
    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    try {
      await ref.read(recurringTransactionsProvider.notifier).addRecurring(
            title: _titleController.text,
            trxType: _trxType,
            walletId: _walletId!,
            categoryId: _categoryId,
            amount: _amount,
            dayOfMonth: _dayOfMonth,
          );
      _titleController.clear();
      setState(() {
        _amount = 0;
        _showForm = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _errorText = AppException.resolveError(error, l10n));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<RecurringTransactionModel>> listAsync =
        ref.watch(recurringTransactionsProvider);
    final List<WalletModel> wallets =
        ref.watch(walletsProvider).valueOrNull?.wallets ?? const <WalletModel>[];
    final List<CategoryModel> categories = (ref
                .watch(categoriesProvider)
                .valueOrNull ??
            const <CategoryModel>[])
        .where((CategoryModel c) => c.type == _trxType)
        .toList();
    if (_walletId == null && wallets.isNotEmpty) {
      _walletId = wallets.first.id;
    }
    if ((_categoryId == null ||
            !categories.any((CategoryModel c) => c.id == _categoryId)) &&
        categories.isNotEmpty) {
      _categoryId = categories.first.id;
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.recurringTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => setState(() => _showForm = !_showForm),
                  icon: Icon(_showForm ? LucideIcons.list : LucideIcons.plus,
                      size: 15),
                  label: Text(_showForm ? l10n.cancel : l10n.addCategoryBtn),
                ),
                IconButton(
                  tooltip: l10n.close,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
            if (_showForm) ...<Widget>[
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TactileFilterChip(
                      label: l10n.modeExpense,
                      selected: _trxType == 'EXPENSE',
                      expand: true,
                      onTap: () => setState(() => _trxType = 'EXPENSE'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TactileFilterChip(
                      label: l10n.modeIncome,
                      selected: _trxType == 'INCOME',
                      expand: true,
                      onTap: () => setState(() => _trxType = 'INCOME'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _titleController,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: l10n.recurringNameHint,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: wallets.any((WalletModel w) => w.id == _walletId)
                          ? _walletId
                          : null,
                      decoration: InputDecoration(
                        labelText: l10n.selectWalletLabel,
                        isDense: true,
                      ),
                      items: wallets
                          .map(
                            (WalletModel w) => DropdownMenuItem<int>(
                              value: w.id,
                              child: Text(
                                LocalizationHelper.localizeWalletName(
                                  w.name,
                                  l10n,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (int? v) => setState(() => _walletId = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 112,
                    child: DropdownButtonFormField<int>(
                      initialValue: _dayOfMonth,
                      decoration: InputDecoration(
                        labelText: l10n.recurringDayLabel,
                        isDense: true,
                      ),
                      items: List<DropdownMenuItem<int>>.generate(
                        28,
                        (int i) => DropdownMenuItem<int>(
                          value: i + 1,
                          child: Text('${i + 1}'),
                        ),
                      ),
                      onChanged: (int? v) =>
                          setState(() => _dayOfMonth = v ?? 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TactileCard(
                backgroundColor: AppColors.surfaceSecondary(context),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      l10n.transactionAmountLabel,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    TabularCurrencyText(amount: _amount, fontSize: 20),
                  ],
                ),
              ),
              if (_errorText != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  _errorText!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.negative(context),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
              const SizedBox(height: 8),
              CustomNumpad(
                amount: _amount,
                onAmountChanged: (int v) => setState(() => _amount = v),
                submitLabel: l10n.save,
                onSubmit: _isSaving ? null : _save,
              ),
            ] else ...<Widget>[
              const SizedBox(height: 8),
              listAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (Object err, StackTrace _) =>
                    Text(AppException.resolveError(err, l10n)),
                data: (List<RecurringTransactionModel> items) {
                  if (items.isEmpty) {
                    return EmptyStateView(
                      icon: LucideIcons.repeat,
                      title: l10n.recurringEmptyTitle,
                      subtitle: l10n.recurringEmptySubtitle,
                      actionLabel: l10n.addCategoryBtn,
                      onActionTap: () => setState(() => _showForm = true),
                    );
                  }
                  final DateTime now = DateTime.now();
                  return TactileCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: List<Widget>.generate(items.length, (int idx) {
                        final RecurringTransactionModel item = items[idx];
                        final bool isIncome = item.trxType == 'INCOME';
                        final bool doneThisMonth = item.isRecordedInMonth(now);
                        return Column(
                          children: <Widget>[
                            if (idx > 0) const Divider(),
                            ListTile(
                              dense: true,
                              title: Text(
                                item.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${l10n.recurringEveryDayLabel(item.dayOfMonth)} • ${item.walletName ?? ''}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  TabularCurrencyText(
                                    amount: isIncome
                                        ? item.amount
                                        : -item.amount,
                                    fontSize: 13,
                                    semanticType: isIncome
                                        ? CurrencySemanticType.positive
                                        : CurrencySemanticType.negative,
                                    showPlusSign: isIncome,
                                  ),
                                  if (!doneThisMonth)
                                    IconButton(
                                      tooltip: l10n.recurringRecordNowBtn,
                                      onPressed: () => ref
                                          .read(
                                            recurringTransactionsProvider
                                                .notifier,
                                          )
                                          .recordDueNow(item),
                                      icon: Icon(
                                        LucideIcons.circleCheck,
                                        size: 18,
                                        color: AppColors.positive(context),
                                      ),
                                    ),
                                  IconButton(
                                    tooltip: l10n.delete,
                                    onPressed: () => ref
                                        .read(
                                          recurringTransactionsProvider
                                              .notifier,
                                        )
                                        .deleteRecurring(item.id),
                                    icon: Icon(
                                      LucideIcons.trash2,
                                      size: 16,
                                      color: AppColors.negative(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
