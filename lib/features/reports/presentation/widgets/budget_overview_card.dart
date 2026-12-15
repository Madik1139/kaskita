import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/category_icon_mapper.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/custom_numpad.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/providers/category_provider.dart';
import '../../models/report_models.dart';
import '../../providers/report_provider.dart';

/// Kartu Anggaran Bulanan per Kategori di Tab Laporan (berbasis Konsumsi Murni).
class BudgetOverviewCard extends ConsumerWidget {
  const BudgetOverviewCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<BudgetStatusItem>> budgetsAsync =
        ref.watch(monthlyBudgetsProvider);

    return TactileCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                LucideIcons.target,
                size: 16,
                color: AppColors.accent(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.monthlyBudgetTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                onPressed: () => _BudgetEditorSheet.show(context),
                icon: const Icon(LucideIcons.slidersHorizontal, size: 14),
                label: Text(l10n.manageBudgetsBtn),
              ),
            ],
          ),
          budgetsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => const SizedBox.shrink(),
            data: (List<BudgetStatusItem> items) {
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    l10n.monthlyBudgetEmptyHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                );
              }
              return Column(
                children: items.map((BudgetStatusItem item) {
                  final Color barColor = item.isExceeded
                      ? AppColors.negative(context)
                      : (item.isWarning
                          ? AppColors.warning(context)
                          : AppColors.positive(context));
                  final Color catColor =
                      CategoryIconMapper.resolveAdaptiveColor(
                    context,
                    item.colorHex,
                  );
                  final String name = LocalizationHelper.localizeCategoryName(
                    item.categoryName,
                    l10n,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _BudgetEditorSheet.show(
                        context,
                        initialCategoryId: item.categoryId,
                        initialLimit: item.monthlyLimit,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  CategoryIconMapper.getIcon(item.iconName),
                                  size: 15,
                                  color: catColor,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (item.isExceeded || item.isWarning) ...<Widget>[
                                  StatusBadge(
                                    label: '${item.percentInt}%',
                                    variant: item.isExceeded
                                        ? BadgeVariant.negative
                                        : BadgeVariant.warning,
                                    compact: true,
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Text(
                                  '${CurrencyFormatter.format(item.spentAmount)} / ${CurrencyFormatter.format(item.monthlyLimit)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: barColor,
                                        fontFeatures: AppTheme.tabularFigures,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: item.ratio.clamp(0.0, 1.0),
                                minHeight: 6,
                                backgroundColor:
                                    AppColors.surfaceSecondary(context),
                                color: barColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BudgetEditorSheet extends ConsumerStatefulWidget {
  const _BudgetEditorSheet({
    this.initialCategoryId,
    this.initialLimit = 0,
  });

  final int? initialCategoryId;
  final int initialLimit;

  static Future<void> show(
    BuildContext context, {
    int? initialCategoryId,
    int initialLimit = 0,
  }) =>
      AppMotion.showSmoothBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => _BudgetEditorSheet(
          initialCategoryId: initialCategoryId,
          initialLimit: initialLimit,
        ),
      );

  @override
  ConsumerState<_BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends ConsumerState<_BudgetEditorSheet> {
  int? _categoryId;
  late int _limitAmount;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.initialCategoryId;
    _limitAmount = widget.initialLimit;
  }

  Future<void> _save() async {
    if (_isSaving || _categoryId == null) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(reportRepositoryProvider).upsertCategoryBudget(
            categoryId: _categoryId!,
            monthlyLimit: _limitAmount,
          );
      ref.invalidate(monthlyBudgetsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.budgetSavedMsg)),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<CategoryModel> expenseCats = (ref
                .watch(categoriesProvider)
                .valueOrNull ??
            const <CategoryModel>[])
        .where((CategoryModel c) => c.type == 'EXPENSE')
        .toList();
    if (_categoryId == null && expenseCats.isNotEmpty) {
      _categoryId = expenseCats.first.id;
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.monthlyBudgetTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (widget.initialCategoryId != null &&
                    widget.initialLimit > 0)
                  IconButton(
                    tooltip: l10n.delete,
                    onPressed: _isSaving
                        ? null
                        : () async {
                            setState(() => _isSaving = true);
                            await ref
                                .read(reportRepositoryProvider)
                                .deleteCategoryBudget(_categoryId!);
                            ref.invalidate(monthlyBudgetsProvider);
                            if (context.mounted) Navigator.of(context).pop();
                          },
                    icon: Icon(
                      LucideIcons.trash2,
                      size: 18,
                      color: AppColors.negative(context),
                    ),
                  ),
                IconButton(
                  tooltip: l10n.close,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: expenseCats.any((CategoryModel c) => c.id == _categoryId)
                  ? _categoryId
                  : null,
              decoration: InputDecoration(
                labelText: l10n.selectCategoryLabel,
                isDense: true,
              ),
              items: expenseCats
                  .map(
                    (CategoryModel c) => DropdownMenuItem<int>(
                      value: c.id,
                      child: Text(
                        LocalizationHelper.localizeCategoryName(c.name, l10n),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (int? val) => setState(() => _categoryId = val),
            ),
            const SizedBox(height: 10),
            TactileCard(
              backgroundColor: AppColors.surfaceSecondary(context),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    l10n.budgetMonthlyLimitLabel,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  TabularCurrencyText(
                    amount: _limitAmount,
                    fontSize: 22,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            CustomNumpad(
              amount: _limitAmount,
              onAmountChanged: (int v) => setState(() => _limitAmount = v),
              submitLabel: l10n.save,
              onSubmit: _isSaving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
