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
import 'category_form_sheet.dart';

/// Modal Bottom Sheet untuk mengelola Kategori Kas (Pengeluaran & Pemasukan):
/// - Tambah kategori kustom (nama, ikon, warna)
/// - Ubah nama, ikon, & warna kategori (bawaan maupun kustom)
/// - Atur urutan kategori (drag-to-reorder)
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
  String _selectedType = 'EXPENSE';
  String? _errorText;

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

  Future<void> _handleReorder(
    List<CategoryModel> currentList,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex == newIndex) return;
    final int adjustedNewIndex = newIndex > oldIndex ? newIndex - 1 : newIndex;
    if (oldIndex == adjustedNewIndex) return;

    final List<CategoryModel> reordered = List<CategoryModel>.from(currentList);
    final CategoryModel moved = reordered.removeAt(oldIndex);
    reordered.insert(adjustedNewIndex, moved);
    final List<int> orderedIds =
        reordered.map((CategoryModel c) => c.id).toList();
    try {
      await ref.read(categoriesProvider.notifier).reorderCategories(orderedIds);
    } catch (error) {
      if (mounted) {
        setState(
          () => _errorText = AppException.resolveError(error, context.l10n),
        );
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
      child: Padding(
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
            const SizedBox(height: 8),
            Text(
              l10n.categoryReorderHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_errorText != null) ...<Widget>[
              const SizedBox(height: 8),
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
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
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
                    child: ReorderableListView.builder(
                      shrinkWrap: true,
                      buildDefaultDragHandles: false,
                      itemCount: filtered.length,
                      onReorder: (int oldIdx, int newIdx) =>
                          _handleReorder(filtered, oldIdx, newIdx),
                      itemBuilder: (BuildContext ctx, int index) {
                        final CategoryModel cat = filtered[index];
                        final String label =
                            LocalizationHelper.localizeCategoryName(
                          cat.name,
                          l10n,
                        );
                        final Color catColor =
                            CategoryIconMapper.resolveAdaptiveColor(
                          ctx,
                          cat.colorHex,
                        );
                        return Column(
                          key: ValueKey<int>(cat.id),
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (index > 0) const Divider(),
                            ListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.only(
                                left: 12,
                                right: 6,
                              ),
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor:
                                    catColor.withValues(alpha: 0.14),
                                child: Icon(
                                  CategoryIconMapper.getIcon(cat.iconName),
                                  size: 16,
                                  color: catColor,
                                ),
                              ),
                              title: Text(
                                label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onTap: () => CategoryFormSheet.show(
                                ctx,
                                type: _selectedType,
                                editingCategory: cat,
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  IconButton(
                                    key: Key('edit_cat_btn_${cat.id}'),
                                    tooltip: l10n.edit,
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => CategoryFormSheet.show(
                                      ctx,
                                      type: _selectedType,
                                      editingCategory: cat,
                                    ),
                                    icon: Icon(
                                      LucideIcons.pencil,
                                      size: 15,
                                      color: AppColors.textSecondary(ctx),
                                    ),
                                  ),
                                  if (!cat.isDefault)
                                    IconButton(
                                      key: Key('delete_cat_btn_${cat.id}'),
                                      tooltip: l10n.delete,
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _deleteCategory(cat),
                                      icon: Icon(
                                        LucideIcons.trash2,
                                        size: 15,
                                        color: AppColors.negative(ctx),
                                      ),
                                    ),
                                  ReorderableDragStartListener(
                                    index: index,
                                    child: Tooltip(
                                      message: l10n.reorderHandleTooltip,
                                      child: Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Icon(
                                          LucideIcons.gripVertical,
                                          size: 17,
                                          color: AppColors.textSecondary(ctx),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('open_add_category_btn'),
              onPressed: () => CategoryFormSheet.show(
                context,
                type: _selectedType,
              ),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l10n.addCategorySheetTitle),
            ),
          ],
        ),
      ),
    );
  }
}
