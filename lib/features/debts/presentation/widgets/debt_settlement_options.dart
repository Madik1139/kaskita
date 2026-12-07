import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/models/wallet_model.dart';

/// Bagian pemilih dompet (Tunai) atau opsi Traktiran/Barang pada form pelunasan.
class DebtSettlementMethodOptions extends StatelessWidget {
  const DebtSettlementMethodOptions({
    required this.settlementMethod,
    required this.wallets,
    required this.effectiveWalletId,
    required this.onSelectWallet,
    required this.recordTreatAsExpense,
    required this.onToggleTreatAsExpense,
    required this.expenseCategories,
    required this.effectiveCategoryId,
    required this.onSelectTreatCategory,
    super.key,
  });

  final String settlementMethod;
  final List<WalletModel> wallets;
  final int effectiveWalletId;
  final ValueChanged<int> onSelectWallet;
  final bool recordTreatAsExpense;
  final ValueChanged<bool> onToggleTreatAsExpense;
  final List<CategoryModel> expenseCategories;
  final int effectiveCategoryId;
  final ValueChanged<int> onSelectTreatCategory;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    if (settlementMethod == 'CASH') {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: wallets.map((WalletModel w) {
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(
                  LocalizationHelper.localizeWalletName(w.name, l10n),
                ),
                selected: w.id == effectiveWalletId,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onSelectWallet(w.id),
              ),
            );
          }).toList(),
        ),
      );
    }

    return TactileCard(
      backgroundColor: AppColors.surfaceSecondary(context),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.recordTreatAsExpenseToggle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.recordTreatAsExpenseSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Switch(
                value: recordTreatAsExpense,
                onChanged: onToggleTreatAsExpense,
              ),
            ],
          ),
          if (recordTreatAsExpense) ...<Widget>[
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: expenseCategories.map((CategoryModel cat) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        LocalizationHelper.localizeCategoryName(
                          cat.name,
                          l10n,
                        ),
                      ),
                      selected: cat.id == effectiveCategoryId,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => onSelectTreatCategory(cat.id),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
