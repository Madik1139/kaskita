import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/tag_model.dart';
import '../../providers/tag_provider.dart';

/// Modal Bottom Sheet untuk mengelola daftar Tag Transaksi (`#tag`).
class TagManagementSheet extends ConsumerStatefulWidget {
  const TagManagementSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const TagManagementSheet(),
    );
  }

  @override
  ConsumerState<TagManagementSheet> createState() => _TagManagementSheetState();
}

class _TagManagementSheetState extends ConsumerState<TagManagementSheet> {
  final TextEditingController _nameController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addTag() async {
    final AppLocalizations l10n = context.l10n;
    setState(() => _errorText = null);
    try {
      await ref.read(tagsProvider.notifier).createTag(
            name: _nameController.text,
          );
      _nameController.clear();
    } catch (error) {
      if (mounted) {
        setState(() => _errorText = AppException.resolveError(error, l10n));
      }
    }
  }

  Future<void> _deleteTag(TagModel tag) async {
    final AppLocalizations l10n = context.l10n;
    await ref.read(tagsProvider.notifier).deleteTag(tag.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tagDeletedMsg)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<TagModel>> tagsAsync = ref.watch(tagsProvider);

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
              children: <Widget>[
                Icon(LucideIcons.hash, size: 19, color: AppColors.accent(context)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.tagManagementTitle,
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
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('tag_management_input'),
                    controller: _nameController,
                    onSubmitted: (_) => _addTag(),
                    decoration: InputDecoration(
                      prefixText: '#',
                      hintText: l10n.addTagHint,
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  key: const Key('tag_management_add_btn'),
                  onPressed: _addTag,
                  icon: const Icon(LucideIcons.plus, size: 16),
                  label: Text(l10n.addTagBtn),
                ),
              ],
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
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: tagsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (Object err, StackTrace _) => Center(
                  child: Text(AppException.resolveError(err, l10n)),
                ),
                data: (List<TagModel> tags) {
                  if (tags.isEmpty) {
                    return EmptyStateView(
                      icon: LucideIcons.hash,
                      title: l10n.emptyTagsTitle,
                      subtitle: l10n.emptyTagsSubtitle,
                    );
                  }
                  return TactileCard(
                    padding: EdgeInsets.zero,
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: tags.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (BuildContext ctx, int idx) {
                        final TagModel tag = tags[idx];
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            LucideIcons.hash,
                            size: 16,
                            color: AppColors.accent(ctx),
                          ),
                          title: Text(
                            '#${tag.name}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: IconButton(
                            key: Key('delete_tag_btn_${tag.id}'),
                            tooltip: l10n.delete,
                            onPressed: () => _deleteTag(tag),
                            icon: Icon(
                              LucideIcons.trash2,
                              size: 15,
                              color: AppColors.negative(ctx),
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
