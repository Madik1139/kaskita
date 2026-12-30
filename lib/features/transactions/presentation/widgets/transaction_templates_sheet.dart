import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/category_icon_mapper.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/transaction_template_model.dart';
import '../../providers/template_provider.dart';

/// Modal Bottom Sheet untuk memilih, menyimpan, atau menghapus Template Transaksi Favorit.
class TransactionTemplatesSheet extends ConsumerWidget {
  const TransactionTemplatesSheet({
    this.onSaveCurrentAsTemplate,
    this.suggestedTitle = '',
    super.key,
  });

  /// Callback opsional ketika dibuka dari Form Transaksi untuk menyimpan isian saat ini.
  final Future<void> Function(String title)? onSaveCurrentAsTemplate;
  final String suggestedTitle;

  static Future<TransactionTemplateModel?> show(
    BuildContext context, {
    Future<void> Function(String title)? onSaveCurrentAsTemplate,
    String suggestedTitle = '',
  }) {
    return AppMotion.showSmoothBottomSheet<TransactionTemplateModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TransactionTemplatesSheet(
        onSaveCurrentAsTemplate: onSaveCurrentAsTemplate,
        suggestedTitle: suggestedTitle,
      ),
    );
  }

  Future<void> _promptSaveCurrent(BuildContext context) async {
    final Future<void> Function(String title)? saver = onSaveCurrentAsTemplate;
    if (saver == null) return;
    final AppLocalizations l10n = context.l10n;
    final TextEditingController controller = TextEditingController(
      text: suggestedTitle,
    );
    final String? title = await AppMotion.showSmoothDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.saveAsTemplateDialogTitle),
        content: TextField(
          key: const Key('template_title_input'),
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: l10n.templateTitleHint,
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
            key: const Key('template_save_confirm_btn'),
            onPressed: () {
              final String text = controller.text.trim();
              if (text.isNotEmpty) {
                Navigator.of(ctx).pop(text);
              }
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.isEmpty || !context.mounted) return;
    try {
      await saver(title);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.templateSavedMsg)),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.resolveError(error, l10n))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<TransactionTemplateModel>> templatesAsync =
        ref.watch(transactionTemplatesProvider);
    final Color accent = AppColors.accent(context);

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
                Icon(LucideIcons.star, size: 19, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.templatesSheetTitle,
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
            if (onSaveCurrentAsTemplate != null) ...<Widget>[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('save_current_as_template_btn'),
                onPressed: () => _promptSaveCurrent(context),
                icon: const Icon(LucideIcons.bookmarkPlus, size: 16),
                label: Text(l10n.saveAsTemplateBtn),
              ),
            ],
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 380),
              child: templatesAsync.when(
                loading: () => Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: l10n.loadingDataSemantics,
                  ),
                ),
                error: (Object err, StackTrace _) => EmptyStateView(
                  icon: LucideIcons.triangleAlert,
                  title: l10n.errUnexpectedUiTitle,
                  subtitle: AppException.resolveError(err, l10n),
                ),
                data: (List<TransactionTemplateModel> items) {
                  if (items.isEmpty) {
                    return EmptyStateView(
                      icon: LucideIcons.star,
                      title: l10n.emptyTemplatesTitle,
                      subtitle: l10n.emptyTemplatesSubtitle,
                    );
                  }
                  return TactileCard(
                    padding: EdgeInsets.zero,
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (BuildContext ctx, int idx) {
                        final TransactionTemplateModel item = items[idx];
                        final bool isDebtMode =
                            item.trxType == 'RECEIVABLE_OUT' ||
                                item.trxType == 'DEBT_IN';
                        final Color iconColor = isDebtMode
                            ? AppColors.mutation(ctx)
                            : CategoryIconMapper.resolveAdaptiveColor(
                                ctx,
                                item.categoryColorHex ?? '#0F5247',
                              );
                        final IconData iconData = isDebtMode
                            ? LucideIcons.bookUser
                            : CategoryIconMapper.getIcon(
                                item.categoryIconName ?? 'more_horizontal',
                              );
                        final List<String> metaParts = <String>[
                          if (item.walletName != null)
                            LocalizationHelper.localizeWalletName(
                              item.walletName!,
                              l10n,
                            ),
                          if (!isDebtMode && item.categoryName != null)
                            LocalizationHelper.localizeCategoryName(
                              item.categoryName,
                              l10n,
                            ),
                          if (isDebtMode && item.contactName != null)
                            item.contactName!,
                        ];
                        final CurrencySemanticType semantic =
                            switch (item.trxType) {
                          'INCOME' => CurrencySemanticType.positive,
                          'EXPENSE' => CurrencySemanticType.negative,
                          _ => CurrencySemanticType.mutation,
                        };
                        return ListTile(
                          key: Key('template_item_${item.id}'),
                          dense: true,
                          leading: CircleAvatar(
                            radius: 17,
                            backgroundColor: iconColor.withValues(alpha: 0.14),
                            child: Icon(iconData, size: 16, color: iconColor),
                          ),
                          title: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: metaParts.isNotEmpty
                              ? Text(
                                  metaParts.join(' • '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(ctx).textTheme.bodySmall,
                                )
                              : null,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              if (item.amount > 0)
                                TabularCurrencyText(
                                  amount: item.amount,
                                  fontSize: 13,
                                  semanticType: semantic,
                                ),
                              IconButton(
                                key: Key('delete_template_btn_${item.id}'),
                                tooltip: l10n.delete,
                                visualDensity: VisualDensity.compact,
                                onPressed: () async {
                                  await ref
                                      .read(
                                        transactionTemplatesProvider.notifier,
                                      )
                                      .deleteTemplate(item.id);
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.templateDeletedMsg),
                                      ),
                                    );
                                  }
                                },
                                icon: Icon(
                                  LucideIcons.trash2,
                                  size: 15,
                                  color: AppColors.textSecondary(ctx),
                                ),
                              ),
                            ],
                          ),
                          onTap: () => Navigator.of(ctx).pop(item),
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
