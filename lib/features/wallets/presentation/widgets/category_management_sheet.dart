import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/category_icon_mapper.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../core/widgets/tactile_filter_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/category_model.dart';
import '../../providers/category_provider.dart';

/// Modal Bottom Sheet untuk melihat & menambah Kategori Kas (Pengeluaran & Pemasukan).
class CategoryManagementSheet extends ConsumerStatefulWidget {
  const CategoryManagementSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const CategoryManagementSheet(),
    );
  }

  @override
  ConsumerState<CategoryManagementSheet> createState() =>
      _CategoryManagementSheetState();
}

class _CategoryManagementSheetState
    extends ConsumerState<CategoryManagementSheet> {
  final TextEditingController _nameController = TextEditingController();
  String _selectedType = 'EXPENSE';
  String? _errorText;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addCategory() async {
    final AppLocalizations l10n = context.l10n;
    setState(() => _errorText = null);
    try {
      await ref.read(categoriesProvider.notifier).addCustomCategory(
            name: _nameController.text,
            type: _selectedType,
            iconName: _selectedType == 'EXPENSE' ? 'shopping_bag' : 'wallet',
            colorHex: _selectedType == 'EXPENSE' ? '#0F5247' : '#0B7057',
          );
      _nameController.clear();
    } catch (error) {
      if (mounted) {
        setState(() => _errorText = AppException.resolveError(error, l10n));
      }
    }
  }

  Future<void> _deleteCategory(CategoryModel cat) async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await AppMotion.showSmoothDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.deleteCategoryConfirmTitle(cat.name)),
        content: Text(l10n.deleteCategoryConfirmSubtitle),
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
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _errorText = null);
    try {
      await ref.read(categoriesProvider.notifier).deleteCustomCategory(cat.id);
    } catch (error) {
      if (mounted) {
        setState(() => _errorText = AppException.resolveError(error, l10n));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<CategoryModel>> categoriesAsync =
        ref.watch(categoriesProvider);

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
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.categoryManagementTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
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
          Row(
            children: <Widget>[
              Expanded(
                child: TactileFilterChip(
                  label: l10n.expenseTab,
                  expand: true,
                  selected: _selectedType == 'EXPENSE',
                  onTap: () => setState(() => _selectedType = 'EXPENSE'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TactileFilterChip(
                  label: l10n.incomeTab,
                  expand: true,
                  selected: _selectedType == 'INCOME',
                  onTap: () => setState(() => _selectedType = 'INCOME'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _nameController,
                  onSubmitted: (_) => _addCategory(),
                  decoration: InputDecoration(
                    hintText: l10n.addCategoryHint,
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _addCategory,
                icon: const Icon(LucideIcons.plus, size: 16),
                label: Text(l10n.addCategoryBtn),
              ),
            ],
          ),
          if (_errorText != null) ...<Widget>[
            const SizedBox(height: 10),
            Semantics(
              container: true,
              liveRegion: true,
              child: TactileCard(
                backgroundColor: AppColors.negativeBg(context),
                borderColor: AppColors.negative(context),
                padding: const EdgeInsets.all(10),
                child: Text(
                  _errorText!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.negative(context),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: categoriesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (Object err, StackTrace _) => Center(
                  child: Text(AppException.resolveError(err, l10n)),
                ),
                data: (List<CategoryModel> allCategories) {
                  final List<CategoryModel> filtered = allCategories
                      .where((CategoryModel c) => c.type == _selectedType)
                      .toList();
                  return TactileCard(
                    padding: EdgeInsets.zero,
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (BuildContext context, int index) {
                        final CategoryModel cat = filtered[index];
                        final String label =
                            LocalizationHelper.localizeCategoryName(
                          cat.name,
                          l10n,
                        );
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            CategoryIconMapper.getIcon(cat.iconName),
                            size: 18,
                            color: AppColors.accent(context),
                          ),
                          title: Text(
                            label,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: cat.isDefault
                              ? null
                              : IconButton(
                                  tooltip: l10n.delete,
                                  onPressed: () => _deleteCategory(cat),
                                  icon: Icon(
                                    LucideIcons.trash2,
                                    size: 16,
                                    color: AppColors.negative(context),
                                  ),
                                ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
        ],
      ),
      ),
    );
  }
}
