import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/category_icon_mapper.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/category_model.dart';
import '../../providers/category_provider.dart';

/// Modal Bottom Sheet untuk menambah atau mengubah Kategori (Nama, Ikon, & Warna).
class CategoryFormSheet extends ConsumerStatefulWidget {
  const CategoryFormSheet({
    required this.type,
    this.editingCategory,
    super.key,
  });

  final String type;
  final CategoryModel? editingCategory;

  static Future<void> show(
    BuildContext context, {
    required String type,
    CategoryModel? editingCategory,
  }) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CategoryFormSheet(
        type: type,
        editingCategory: editingCategory,
      ),
    );
  }

  @override
  ConsumerState<CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends ConsumerState<CategoryFormSheet> {
  final TextEditingController _nameController = TextEditingController();
  late String _selectedIcon;
  late String _selectedColorHex;
  String? _initialLocalizedName;
  bool _initializedName = false;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final CategoryModel? editing = widget.editingCategory;
    _selectedIcon = editing?.iconName ??
        (widget.type == 'EXPENSE' ? 'shopping_bag' : 'wallet');
    _selectedColorHex = editing?.colorHex ??
        (widget.type == 'EXPENSE' ? '#0F5247' : '#0D7A5F');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedName) {
      _initializedName = true;
      final CategoryModel? editing = widget.editingCategory;
      if (editing != null) {
        final String display =
            LocalizationHelper.localizeCategoryName(editing.name, context.l10n);
        _initialLocalizedName = display;
        _nameController.text = display;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    final AppLocalizations l10n = context.l10n;
    try {
      final CategoryModel? editing = widget.editingCategory;
      final String typedName = _nameController.text.trim();
      if (editing == null) {
        await ref.read(categoriesProvider.notifier).addCustomCategory(
              name: typedName,
              type: widget.type,
              iconName: _selectedIcon,
              colorHex: _selectedColorHex,
            );
      } else {
        // Pertahankan nama kanonik jika pengguna tidak mengubah teks kategori bawaan
        final String finalName =
            (editing.isDefault && typedName == _initialLocalizedName)
                ? editing.name
                : typedName;
        await ref.read(categoriesProvider.notifier).updateCategory(
              id: editing.id,
              name: finalName,
              iconName: _selectedIcon,
              colorHex: _selectedColorHex,
            );
      }
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.categorySavedMsg)),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorText = AppException.resolveError(error, l10n));
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool isEditing = widget.editingCategory != null;
    final Color activeColor =
        CategoryIconMapper.resolveAdaptiveColor(context, _selectedColorHex);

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
              children: <Widget>[
                CircleAvatar(
                  radius: 17,
                  backgroundColor: activeColor.withValues(alpha: 0.14),
                  child: Icon(
                    CategoryIconMapper.getIcon(_selectedIcon),
                    size: 17,
                    color: activeColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isEditing
                        ? l10n.editCategoryTitle
                        : l10n.addCategorySheetTitle,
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
            const SizedBox(height: 12),
            TextField(
              key: const Key('category_form_name_field'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.categoryNameLabel,
                hintText: l10n.addCategoryHint,
                isDense: true,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_errorText != null) ...<Widget>[
              const SizedBox(height: 8),
              TactileCard(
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
            ],
            const SizedBox(height: 14),
            Text(
              l10n.categoryColorLabel,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: CategoryIconMapper.selectableColorHexes
                  .map((String hex) {
                final Color swatch =
                    CategoryIconMapper.resolveAdaptiveColor(context, hex);
                final bool selected =
                    _selectedColorHex.toUpperCase() == hex.toUpperCase();
                return InkWell(
                  key: Key('cat_color_$hex'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => _selectedColorHex = hex),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? AppColors.textPrimary(context)
                            : AppColors.border(context),
                        width: selected ? 2.5 : 1,
                      ),
                    ),
                    child: selected
                        ? Icon(
                            LucideIcons.check,
                            size: 16,
                            color: swatch.computeLuminance() > 0.5
                                ? Colors.black
                                : Colors.white,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.categoryIconLabel,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: CategoryIconMapper.selectableIconNames.length,
              itemBuilder: (BuildContext ctx, int idx) {
                final String iconName =
                    CategoryIconMapper.selectableIconNames[idx];
                final bool selected = _selectedIcon == iconName;
                return InkWell(
                  key: Key('cat_icon_$iconName'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _selectedIcon = iconName),
                  child: Container(
                    decoration: BoxDecoration(
                      color: selected
                          ? activeColor.withValues(alpha: 0.16)
                          : AppColors.surfaceSecondary(ctx),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? activeColor : AppColors.border(ctx),
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Icon(
                      CategoryIconMapper.getIcon(iconName),
                      size: 19,
                      color: selected
                          ? activeColor
                          : AppColors.textSecondary(ctx),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('category_form_save_btn'),
              onPressed: _isSubmitting ? null : _save,
              icon: const Icon(LucideIcons.check, size: 17),
              label: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}
