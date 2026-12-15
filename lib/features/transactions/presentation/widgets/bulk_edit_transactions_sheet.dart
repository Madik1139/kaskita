import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/category_icon_mapper.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../core/widgets/tactile_filter_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/category_provider.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/transaction_model.dart';
import '../../providers/transaction_provider.dart';

/// Bottom sheet untuk mengubah Tanggal, Dompet, dan/atau Kategori
/// secara selektif pada banyak transaksi sekaligus.
class BulkEditTransactionsSheet extends ConsumerStatefulWidget {
  const BulkEditTransactionsSheet({
    required this.selectedItems,
    super.key,
  });

  final List<TransactionItemModel> selectedItems;

  static Future<bool?> show(
    BuildContext context, {
    required List<TransactionItemModel> selectedItems,
  }) {
    return AppMotion.showSmoothBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext ctx) => BulkEditTransactionsSheet(
        selectedItems: selectedItems,
      ),
    );
  }

  @override
  ConsumerState<BulkEditTransactionsSheet> createState() =>
      _BulkEditTransactionsSheetState();
}

class _BulkEditTransactionsSheetState
    extends ConsumerState<BulkEditTransactionsSheet> {
  bool _changeDate = false;
  DateTime _selectedDate = DateTime.now();

  bool _changeWallet = false;
  int? _selectedWalletId;

  bool _changeCategory = false;
  int? _selectedCategoryId;

  bool _isSaving = false;

  /// Mengembalikan `'EXPENSE'` atau `'INCOME'` jika seluruh item terpilih
  /// bertipe seragam tersebut; `null` jika campuran atau bertipe hutang/piutang.
  String? get _uniformCategoryType {
    if (widget.selectedItems.isEmpty) {
      return null;
    }
    final String firstType = widget.selectedItems.first.trxType;
    if (firstType != 'EXPENSE' && firstType != 'INCOME') {
      return null;
    }
    for (final TransactionItemModel item in widget.selectedItems) {
      if (item.trxType != firstType) {
        return null;
      }
    }
    return firstType;
  }

  @override
  void initState() {
    super.initState();
    if (widget.selectedItems.isNotEmpty) {
      final DateTime? firstParsed =
          DateTime.tryParse(widget.selectedItems.first.trxDate);
      if (firstParsed != null) {
        _selectedDate = firstParsed;
      }
      _selectedWalletId = widget.selectedItems.first.walletId;
      if (_uniformCategoryType != null) {
        _selectedCategoryId = widget.selectedItems.first.categoryId;
      }
    }
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _changeDate = true;
      });
    }
  }

  bool get _canSubmit {
    if (_isSaving) {
      return false;
    }
    final bool hasAnyChange = _changeDate ||
        (_changeWallet && _selectedWalletId != null) ||
        (_changeCategory && _selectedCategoryId != null);
    return hasAnyChange;
  }

  Future<void> _submit() async {
    if (!_canSubmit) {
      return;
    }
    setState(() => _isSaving = true);
    final AppLocalizations l10n = context.l10n;
    try {
      await ref.read(transactionsProvider.notifier).bulkUpdateTransactions(
            transactionIds:
                widget.selectedItems.map((TransactionItemModel e) => e.id).toList(),
            newDate: _changeDate ? _selectedDate : null,
            newWalletId: _changeWallet ? _selectedWalletId : null,
            newCategoryId: _changeCategory ? _selectedCategoryId : null,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.resolveError(error, l10n))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final List<WalletModel> wallets =
        ref.watch(walletsProvider).valueOrNull?.wallets ?? <WalletModel>[];
    final List<CategoryModel> allCategories =
        ref.watch(categoriesProvider).valueOrNull ?? <CategoryModel>[];
    final String? uniformType = _uniformCategoryType;
    final List<CategoryModel> matchingCategories = uniformType == null
        ? const <CategoryModel>[]
        : allCategories
            .where((CategoryModel c) => c.type == uniformType)
            .toList();

    if (_changeWallet &&
        _selectedWalletId == null &&
        wallets.isNotEmpty) {
      _selectedWalletId = wallets.first.id;
    }
    if (_changeCategory &&
        _selectedCategoryId == null &&
        matchingCategories.isNotEmpty) {
      _selectedCategoryId = matchingCategories.first.id;
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.bulkEditTitle(widget.selectedItems.length),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.bulkEditSubtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x),
                  tooltip: l10n.close,
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 1. Tanggal
            TactileCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Checkbox(
                        value: _changeDate,
                        onChanged: _isSaving
                            ? null
                            : (bool? val) =>
                                setState(() => _changeDate = val ?? false),
                      ),
                      Expanded(
                        child: Text(
                          l10n.bulkEditDateLabel,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isSaving ? null : _pickDate,
                        icon: const Icon(LucideIcons.calendar, size: 15),
                        label: Text(
                          DateFormatter.mediumDate(
                            _selectedDate,
                            localeCode: langCode,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // 2. Dompet
            TactileCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Checkbox(
                        value: _changeWallet,
                        onChanged: _isSaving || wallets.isEmpty
                            ? null
                            : (bool? val) => setState(() {
                                  _changeWallet = val ?? false;
                                  if (_changeWallet &&
                                      _selectedWalletId == null &&
                                      wallets.isNotEmpty) {
                                    _selectedWalletId = wallets.first.id;
                                  }
                                }),
                      ),
                      Expanded(
                        child: Text(
                          l10n.bulkEditWalletLabel,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  if (_changeWallet && wallets.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: wallets.map((WalletModel wallet) {
                        final bool selected = _selectedWalletId == wallet.id;
                        return TactileFilterChip(
                          label: LocalizationHelper.localizeWalletName(
                            wallet.name,
                            l10n,
                          ),
                          selected: selected,
                          onTap: () {
                            if (!_isSaving) {
                              setState(() => _selectedWalletId = wallet.id);
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            // 3. Kategori
            TactileCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Checkbox(
                        value: _changeCategory,
                        onChanged: _isSaving ||
                                uniformType == null ||
                                matchingCategories.isEmpty
                            ? null
                            : (bool? val) => setState(() {
                                  _changeCategory = val ?? false;
                                  if (_changeCategory &&
                                      _selectedCategoryId == null &&
                                      matchingCategories.isNotEmpty) {
                                    _selectedCategoryId =
                                        matchingCategories.first.id;
                                  }
                                }),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.bulkEditCategoryLabel,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: uniformType == null
                                        ? AppColors.textSecondary(context)
                                        : null,
                                  ),
                            ),
                            if (uniformType == null)
                              Text(
                                l10n.bulkEditCategoryMixedHint,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_changeCategory &&
                      matchingCategories.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: matchingCategories.map((CategoryModel cat) {
                        final bool selected = _selectedCategoryId == cat.id;
                        return TactileFilterChip(
                          label: LocalizationHelper.localizeCategoryName(
                            cat.name,
                            l10n,
                          ),
                          icon: CategoryIconMapper.getIcon(cat.iconName),
                          selected: selected,
                          onTap: () {
                            if (!_isSaving) {
                              setState(() => _selectedCategoryId = cat.id);
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _isSaving ? null : () => Navigator.of(context).pop(false),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _canSubmit ? _submit : null,
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
