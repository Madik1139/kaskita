import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';

/// Kolom input Catatan Transaksi dengan daftar rekomendasi vertikal (dropdown autocomplete)
/// dari catatan yang pernah disimpan sebelumnya.
class TransactionNoteField extends StatelessWidget {
  const TransactionNoteField({
    required this.controller,
    required this.focusNode,
    required this.suggestions,
    required this.onSelectSuggestion,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final List<String> suggestions;
  final ValueChanged<String> onSelectSuggestion;
  final VoidCallback? onSubmitted;

  /// Menyaring daftar rekomendasi berdasarkan teks yang sedang diketik.
  /// Hanya menampilkan rekomendasi setelah pengguna mengetikkan minimal 1 huruf,
  /// mengutamakan kecocokan awalan (*prefix match*) lalu kecocokan potongan teks.
  static List<String> filterSuggestions(
    List<String> suggestions,
    String rawQuery,
  ) {
    final String query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return const <String>[];
    }

    final List<String> prefixMatches = <String>[];
    final List<String> containsMatches = <String>[];

    for (final String item in suggestions) {
      final String lower = item.toLowerCase();
      if (lower == query) continue;
      if (lower.startsWith(query)) {
        prefixMatches.add(item);
      } else if (lower.contains(query)) {
        containsMatches.add(item);
      }
    }

    return <String>[...prefixMatches, ...containsMatches].take(10).toList();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Listenable listenable = Listenable.merge(<Listenable>[
      focusNode,
      controller,
    ]);

    return AnimatedBuilder(
      animation: listenable,
      builder: (BuildContext context, _) {
        final bool hasText = controller.text.isNotEmpty;
        final List<String> filtered = focusNode.hasFocus
            ? filterSuggestions(suggestions, controller.text)
            : const <String>[];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              controller: controller,
              focusNode: focusNode,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onSubmitted?.call(),
              decoration: InputDecoration(
                hintText: l10n.transactionNoteHint,
                isDense: true,
                prefixIcon: const Icon(LucideIcons.fileText, size: 17),
                suffixIcon: hasText
                    ? IconButton(
                        tooltip: l10n.clearNoteTooltip,
                        onPressed: () {
                          controller.clear();
                          if (!focusNode.hasFocus) {
                            focusNode.requestFocus();
                          }
                        },
                        icon: const Icon(LucideIcons.x, size: 16),
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
            if (filtered.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              _NoteSuggestionsDropdown(
                title: l10n.noteSuggestionsTitle,
                suggestions: filtered,
                onSelect: (String value) {
                  controller.value = TextEditingValue(
                    text: value,
                    selection: TextSelection.collapsed(offset: value.length),
                  );
                  onSelectSuggestion(value);
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

class _NoteSuggestionsDropdown extends StatelessWidget {
  const _NoteSuggestionsDropdown({
    required this.title,
    required this.suggestions,
    required this.onSelect,
  });

  final String title;
  final List<String> suggestions;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final Color borderColor = AppColors.border(context);
    final Color secondaryText = AppColors.textSecondary(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondary(context),
              border: Border(
                bottom: BorderSide(color: borderColor, width: 1),
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(LucideIcons.history, size: 13, color: secondaryText),
                const SizedBox(width: 6),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    label: context.l10n
                        .noteSuggestionsCountSemantics(suggestions.length),
                    child: Text(
                      title.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: secondaryText,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 196),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: suggestions.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                thickness: 1,
                color: borderColor,
              ),
              itemBuilder: (BuildContext ctx, int idx) {
                final String note = suggestions[idx];
                return InkWell(
                  onTap: () => onSelect(note),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            note,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary(ctx),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          LucideIcons.arrowUpLeft,
                          size: 14,
                          color: secondaryText,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
