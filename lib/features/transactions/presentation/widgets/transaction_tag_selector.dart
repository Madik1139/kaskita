import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/tag_model.dart';

/// Strip pemilih Tag (`#tag`) ringkas di dalam Form Transaksi,
/// lengkap dengan tombol `+ Tag` untuk membuat tag baru secara langsung.
class TransactionTagSelector extends StatelessWidget {
  const TransactionTagSelector({
    required this.availableTags,
    required this.selectedTagIds,
    required this.onToggleTag,
    required this.onCreateTag,
    super.key,
  });

  final List<TagModel> availableTags;
  final Set<int> selectedTagIds;
  final ValueChanged<int> onToggleTag;
  final Future<void> Function(String name) onCreateTag;

  Future<void> _promptNewTag(BuildContext context) async {
    final AppLocalizations l10n = context.l10n;
    final TextEditingController controller = TextEditingController();
    final String? name = await AppMotion.showSmoothDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.addTagBtn),
        content: TextField(
          key: const Key('inline_new_tag_input'),
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            prefixText: '#',
            hintText: l10n.addTagHint,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          onSubmitted: (String val) {
            if (val.trim().isNotEmpty) {
              Navigator.of(ctx).pop(val.trim());
            }
          },
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('inline_new_tag_save_btn'),
            onPressed: () {
              final String v = controller.text.trim();
              if (v.isNotEmpty) {
                Navigator.of(ctx).pop(v);
              }
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null && name.isNotEmpty) {
      await onCreateTag(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Color accent = AppColors.accent(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          ActionChip(
            key: const Key('trx_form_add_tag_btn'),
            avatar: Icon(LucideIcons.hash, size: 13, color: accent),
            label: Text(
              l10n.addTagChipLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
            visualDensity: VisualDensity.compact,
            side: BorderSide(color: accent.withValues(alpha: 0.45)),
            onPressed: () => _promptNewTag(context),
          ),
          for (final TagModel tag in availableTags) ...<Widget>[
            const SizedBox(width: 6),
            FilterChip(
              key: Key('trx_form_tag_chip_${tag.id}'),
              label: Text(
                '#${tag.name}',
                style: const TextStyle(fontSize: 12),
              ),
              selected: selectedTagIds.contains(tag.id),
              visualDensity: VisualDensity.compact,
              showCheckmark: false,
              selectedColor: accent.withValues(alpha: 0.16),
              side: BorderSide(
                color: selectedTagIds.contains(tag.id)
                    ? accent
                    : AppColors.border(context),
              ),
              onSelected: (_) => onToggleTag(tag.id),
            ),
          ],
        ],
      ),
    );
  }
}
