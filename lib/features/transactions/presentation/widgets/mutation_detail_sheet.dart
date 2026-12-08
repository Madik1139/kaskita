import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/transaction_model.dart';

/// Modal Bottom Sheet ringkas untuk menampilkan detail transaksi mutasi
/// (`TRANSFER`, `RECEIVABLE_SETTLE`, `PAYABLE_SETTLE`, atau sisa Auto-Netting
/// non-tunai) beserta tombol hapus destruktif yang aman di dalamnya.
class MutationDetailSheet extends StatelessWidget {
  const MutationDetailSheet({
    required this.item,
    super.key,
  });

  final TransactionItemModel item;

  /// Mengembalikan `true` jika pengguna memilih untuk menghapus transaksi ini.
  static Future<bool?> show(
    BuildContext context, {
    required TransactionItemModel item,
  }) {
    return AppMotion.showSmoothBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => MutationDetailSheet(item: item),
    );
  }

  String _resolveTypeLabel(AppLocalizations l10n) {
    switch (item.trxType) {
      case 'TRANSFER':
        return l10n.transferCategoryLabel;
      case 'RECEIVABLE_SETTLE':
        return l10n.trxTypeReceivableSettle;
      case 'PAYABLE_SETTLE':
        return l10n.trxTypePayableSettle;
      case 'RECEIVABLE_OUT':
        return l10n.trxTypeReceivableOut;
      case 'DEBT_IN':
        return l10n.trxTypeDebtIn;
      default:
        return l10n.mutationDetailTitle;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final String dateLabel = DateFormatter.formatRawDateTime(
      item.trxDate,
      localeCode: langCode,
    );
    final String localizedWallet = item.walletName != null
        ? LocalizationHelper.localizeWalletName(item.walletName!, l10n)
        : l10n.nonCashLabel;
    final String localizedTargetWallet = item.targetWalletName != null
        ? LocalizationHelper.localizeWalletName(item.targetWalletName!, l10n)
        : '-';
    final String walletLabel = item.trxType == 'TRANSFER'
        ? '$localizedWallet -> $localizedTargetWallet'
        : localizedWallet;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
              Expanded(
                child: Text(
                  l10n.mutationDetailTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).pop(false),
                icon: const Icon(LucideIcons.x, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TactileCard(
            backgroundColor: AppColors.surfaceSecondary(context),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _resolveTypeLabel(l10n).toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.mutation(context),
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: TabularCurrencyText(
                    amount: item.displayMutationAmount,
                    fontSize: 26,
                    semanticType: CurrencySemanticType.mutation,
                  ),
                ),
                const SizedBox(height: 12),
                _DetailRow(label: l10n.transactionDateLabel, value: dateLabel),
                const SizedBox(height: 6),
                _DetailRow(label: l10n.selectWalletLabel, value: walletLabel),
                if (item.note.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    item.note,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
                if (item.hasDescription) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    item.description!.trim(),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.negative(context),
              foregroundColor: AppColors.onNegative(context),
            ),
            onPressed: () async {
              final bool? confirmed = await AppMotion.showSmoothDialog<bool>(
                context: context,
                builder: (BuildContext ctx) => AlertDialog(
                  title: Text(l10n.deleteTransactionConfirmTitle),
                  content: Text(l10n.deleteTransactionConfirmSubtitle),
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
              if (confirmed == true && context.mounted) {
                Navigator.of(context).pop(true);
              }
            },
            icon: const Icon(LucideIcons.trash2, size: 16),
            label: Text(l10n.deleteMutationActionBtn),
          ),
        ],
      ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );
  }
}
