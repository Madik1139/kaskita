import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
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
            AnimatedSize(
              duration: AppMotion.durationOf(context, AppMotion.fast),
              curve: AppMotion.enterCurve,
              alignment: Alignment.topCenter,
              child: filtered.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: _NoteSuggestionsDropdown(
                        title: l10n.noteSuggestionsTitle,
                        suggestions: filtered,
                        onSelect: (String value) {
                          controller.value = TextEditingValue(
                            text: value,
                            selection: TextSelection.collapsed(
                              offset: value.length,
                            ),
                          );
                          onSelectSuggestion(value);
                        },
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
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

/// Kolom opsional Deskripsi Lainnya model terlipat (`+ Tambah deskripsi`)
/// agar form catat transaksi tetap ringkas (< 5 detik) namun tetap mendukung
/// rincian tambahan multi-baris saat diperlukan.
class TransactionDescriptionField extends StatefulWidget {
  const TransactionDescriptionField({
    required this.controller,
    required this.focusNode,
    this.initiallyExpanded = false,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool initiallyExpanded;

  @override
  State<TransactionDescriptionField> createState() =>
      _TransactionDescriptionFieldState();
}

class _TransactionDescriptionFieldState
    extends State<TransactionDescriptionField> {
  final GlobalKey _fieldKey = GlobalKey();
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded =
        widget.initiallyExpanded || widget.controller.text.trim().isNotEmpty;
  }

  void _expandAndFocus() {
    setState(() => _expanded = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.focusNode.requestFocus();
      Future<void>.delayed(const Duration(milliseconds: 220), () {
        if (!mounted) return;
        final BuildContext? fieldCtx = _fieldKey.currentContext;
        if (fieldCtx != null && fieldCtx.mounted) {
          Scrollable.ensureVisible(
            fieldCtx,
            duration: AppMotion.durationOf(
              fieldCtx,
              const Duration(milliseconds: 200),
            ),
            curve: Curves.easeOut,
            alignment: 0.2,
          );
        }
      });
    });
  }

  void _collapse() {
    widget.focusNode.unfocus();
    setState(() => _expanded = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Color accent = AppColors.accent(context);

    return AnimatedSize(
      key: _fieldKey,
      duration: AppMotion.durationOf(context, AppMotion.medium),
      curve: AppMotion.enterCurve,
      alignment: Alignment.topCenter,
      child: _expanded
          ? AnimatedBuilder(
              animation: widget.controller,
              builder: (BuildContext context, _) {
                final bool hasText = widget.controller.text.isNotEmpty;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextField(
                      key: const Key('transaction_description_input'),
                      controller: widget.controller,
                      focusNode: widget.focusNode,
                      minLines: 2,
                      maxLines: 4,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        labelText: l10n.transactionDescriptionLabel,
                        hintText: l10n.transactionDescriptionHint,
                        isDense: true,
                        alignLabelWithHint: true,
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 18),
                          child: Icon(LucideIcons.alignLeft, size: 17),
                        ),
                        suffixIcon: hasText
                            ? IconButton(
                                tooltip: l10n.clearDescriptionTooltip,
                                onPressed: () => widget.controller.clear(),
                                icon: const Icon(LucideIcons.x, size: 16),
                              )
                            : IconButton(
                                tooltip: l10n.hideDescriptionBtn,
                                onPressed: _collapse,
                                icon: const Icon(LucideIcons.chevronUp, size: 16),
                              ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                );
              },
            )
          : InkWell(
              key: const Key('add_description_toggle_btn'),
              onTap: _expandAndFocus,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface(context),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.border(context),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(LucideIcons.alignLeft, size: 17, color: accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.addDescriptionBtn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontSize: 13.5,
                              color: AppColors.textPrimary(context),
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      LucideIcons.plus,
                      size: 16,
                      color: AppColors.textSecondary(context),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
