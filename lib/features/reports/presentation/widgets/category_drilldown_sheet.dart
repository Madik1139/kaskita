import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/category_icon_mapper.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../transactions/data/transaction_query_repository.dart';
import '../../../transactions/models/transaction_model.dart';
import '../../../transactions/presentation/widgets/daily_transaction_group_card.dart';
import '../../../transactions/providers/transaction_provider.dart';
import '../../models/report_models.dart';

/// Bottom sheet drill-down untuk melihat daftar transaksi penyusun satu kategori
/// pada periode laporan terpilih.
class CategoryDrilldownSheet extends ConsumerStatefulWidget {
  const CategoryDrilldownSheet({
    required this.item,
    required this.startDate,
    required this.endDate,
    required this.trxType,
    super.key,
  });

  final CategoryBreakdownItem item;
  final DateTime startDate;
  final DateTime endDate;
  final String trxType;

  static Future<void> show(
    BuildContext context, {
    required CategoryBreakdownItem item,
    required DateTime startDate,
    required DateTime endDate,
    required String trxType,
  }) =>
      AppMotion.showSmoothBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => CategoryDrilldownSheet(
          item: item,
          startDate: startDate,
          endDate: endDate,
          trxType: trxType,
        ),
      );

  @override
  ConsumerState<CategoryDrilldownSheet> createState() =>
      _CategoryDrilldownSheetState();
}

class _CategoryDrilldownSheetState
    extends ConsumerState<CategoryDrilldownSheet> {
  bool _isLoading = true;
  List<TransactionItemModel> _items = const <TransactionItemModel>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final List<TransactionItemModel> rows = await ref
          .read(transactionQueryRepositoryProvider)
          .getTransactionsByCategoryRange(
            startDate: widget.startDate,
            endDate: widget.endDate,
            trxType: widget.trxType,
            categoryName: widget.item.categoryName,
          );
      if (mounted) {
        setState(() {
          _items = rows;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Color catColor = CategoryIconMapper.resolveAdaptiveColor(
      context,
      widget.item.colorHex,
    );
    final String localizedCat = LocalizationHelper.localizeCategoryName(
      widget.item.categoryName,
      l10n,
    );
    final List<DailyTransactionGroupModel> groups =
        TransactionQueryRepository.groupTransactionsByDay(_items);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      CategoryIconMapper.getIcon(widget.item.iconName),
                      size: 16,
                      color: catColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          localizedCat,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        TabularCurrencyText(
                          amount: widget.trxType == 'INCOME'
                              ? widget.item.totalAmount
                              : -widget.item.totalAmount,
                          fontSize: 12.5,
                          semanticType: widget.trxType == 'INCOME'
                              ? CurrencySemanticType.positive
                              : CurrencySemanticType.negative,
                          showPlusSign: widget.trxType == 'INCOME',
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: _isLoading
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: CircularProgressIndicator(
                          semanticsLabel: l10n.loadingDataSemantics,
                        ),
                      ),
                    )
                  : groups.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: EmptyStateView(
                            icon: LucideIcons.receiptText,
                            title: l10n.noTransactionsInPeriodTitle,
                            subtitle: l10n.emptyCategoryExpensePeriodText,
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                          itemCount: groups.length,
                          itemBuilder: (BuildContext context, int index) =>
                              DailyTransactionGroupCard(group: groups[index]),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
