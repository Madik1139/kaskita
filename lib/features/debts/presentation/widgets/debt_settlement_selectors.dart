import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/debt_models.dart';

/// Bagian pemilih tipe hutang, metode pelunasan (Tunai vs Traktiran),
/// dan mode alokasi (FIFO vs Tagihan Spesifik) pada `DebtSettlementSheet`.
class DebtSettlementSelectors extends StatelessWidget {
  const DebtSettlementSelectors({
    required this.hasBothDebtTypes,
    required this.debtType,
    required this.settlementMethod,
    required this.specificDebtId,
    required this.matchingDebts,
    required this.onSelectDebtType,
    required this.onSelectMethod,
    required this.onSelectFifo,
    required this.onSelectSpecificDebt,
    super.key,
  });

  final bool hasBothDebtTypes;
  final String debtType;
  final String settlementMethod;
  final int? specificDebtId;
  final List<DebtItemModel> matchingDebts;
  final ValueChanged<String> onSelectDebtType;
  final ValueChanged<String> onSelectMethod;
  final VoidCallback onSelectFifo;
  final ValueChanged<DebtItemModel> onSelectSpecificDebt;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (hasBothDebtTypes) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: ChoiceChip(
                  label: Text(l10n.modeReceivable),
                  selected: debtType == 'RECEIVABLE',
                  onSelected: (_) => onSelectDebtType('RECEIVABLE'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: Text(l10n.modePayable),
                  selected: debtType == 'PAYABLE',
                  onSelected: (_) => onSelectDebtType('PAYABLE'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        Row(
          children: <Widget>[
            Expanded(
              child: ChoiceChip(
                avatar: const Icon(LucideIcons.wallet, size: 14),
                label: Text(l10n.settlementMethodCash),
                selected: settlementMethod == 'CASH',
                onSelected: (_) => onSelectMethod('CASH'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ChoiceChip(
                avatar: const Icon(LucideIcons.utensils, size: 14),
                label: Text(l10n.settlementMethodItemTreat),
                selected: settlementMethod == 'ITEM_TREAT',
                onSelected: (_) => onSelectMethod('ITEM_TREAT'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              ChoiceChip(
                label: Text(l10n.allocationModeFifo),
                selected: specificDebtId == null,
                onSelected: (_) => onSelectFifo(),
              ),
              const SizedBox(width: 6),
              for (final DebtItemModel d in matchingDebts) ...<Widget>[
                ChoiceChip(
                  label: Text(
                    '${d.note} (${CurrencyFormatter.format(d.remainingAmount)})',
                  ),
                  selected: specificDebtId == d.id,
                  onSelected: (_) => onSelectSpecificDebt(d),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
