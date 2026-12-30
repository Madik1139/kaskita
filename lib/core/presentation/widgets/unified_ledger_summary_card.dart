import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../features/transactions/models/transaction_template_model.dart';
import '../../../features/transactions/presentation/widgets/transaction_form_sheet.dart';
import '../../../features/transactions/presentation/widgets/transaction_templates_sheet.dart';
import '../../../features/wallets/models/wallet_model.dart';
import '../../../features/wallets/presentation/widgets/wallet_management_sheet.dart';
import '../../../features/wallets/presentation/widgets/wallet_transfer_sheet.dart';
import '../../../features/wallets/providers/wallet_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../models/ledger_summary_model.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_motion.dart';
import '../../utils/localization_helper.dart';
import '../../widgets/tabular_currency_text.dart';
import '../../widgets/tactile_card.dart';
import '../../widgets/tactile_filter_chip.dart';

/// Kartu Buku Kas Terpadu (Unified Ledger Card):
/// Menampilkan Filter Pill Multi-Dompet, Pintasan Transfer & Kategori,
/// serta 3 Indikator Utama (S_dompet, D_aman, W_bersih).
class UnifiedLedgerSummaryCard extends ConsumerWidget {
  const UnifiedLedgerSummaryCard({
    required this.overview,
    super.key,
    this.flat = false,
  });

  final LedgerOverviewState overview;
  final bool flat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final int? selectedWalletId = ref.watch(selectedWalletIdProvider);
    final WalletsState? walletsState = ref.watch(walletsProvider).valueOrNull;
    final List<WalletModel> wallets =
        walletsState?.wallets ?? <WalletModel>[];
    final WalletModel? selectedWallet =
        walletsState?.findById(selectedWalletId);

    final String selectedWalletLabel = selectedWallet != null
        ? LocalizationHelper.localizeWalletName(selectedWallet.name, l10n)
        : '';

    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                TactileFilterChip(
                  label: l10n.allWallets,
                  icon: LucideIcons.layers,
                  selected: selectedWalletId == null,
                  onTap: () =>
                      ref.read(selectedWalletIdProvider.notifier).state = null,
                ),
                const SizedBox(width: 6),
                for (final WalletModel wallet in wallets) ...<Widget>[
                  TactileFilterChip(
                    label: LocalizationHelper.localizeWalletName(
                      wallet.name,
                      l10n,
                    ),
                    icon: _walletTypeIcon(wallet.type),
                    selected: selectedWalletId == wallet.id,
                    onTap: () {
                      ref.read(selectedWalletIdProvider.notifier).state =
                          wallet.id;
                    },
                  ),
                  const SizedBox(width: 6),
                ],
                TactileFilterChip(
                  label: l10n.manageWalletsShortBtn,
                  icon: LucideIcons.slidersHorizontal,
                  selected: false,
                  onTap: () => WalletManagementSheet.show(context),
                ),
                const SizedBox(width: 6),
                TactileFilterChip(
                  key: const Key('home_templates_btn'),
                  label: l10n.templatesSheetTitle,
                  icon: LucideIcons.star,
                  selected: false,
                  onTap: () async {
                    final TransactionTemplateModel? picked =
                        await TransactionTemplatesSheet.show(context);
                    if (picked != null && context.mounted) {
                      await TransactionFormSheet.show(
                        context,
                        initialTemplate: picked,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      selectedWallet != null
                          ? l10n
                              .selectedWalletBalanceLabel(
                                selectedWalletLabel,
                              )
                              .toUpperCase()
                          : l10n.activeWalletBalanceLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: TabularCurrencyText(
                        amount: overview.walletBalance,
                        fontSize: 28,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: AppColors.mutation(context).withValues(alpha: 0.45),
                  ),
                ),
                onPressed: () => WalletTransferSheet.show(
                  context,
                  wallets: wallets,
                  initialSourceWalletId: selectedWalletId,
                ),
                icon: Icon(
                  LucideIcons.arrowLeftRight,
                  size: 15,
                  color: AppColors.mutation(context),
                ),
                label: Text(
                  l10n.transferAction,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.mutation(context),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        InkWell(
          onTap: () => _showBalanceExplainerSheet(
            context,
            l10n: l10n,
            wallets: wallets,
          ),
          child: IntrinsicHeight(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                l10n.safeToSpendLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            Icon(
                              LucideIcons.info,
                              size: 13,
                              color: AppColors.textSecondary(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: TabularCurrencyText(
                            amount: overview.safeToSpend,
                            fontSize: 15,
                            semanticType: overview.safeToSpend >= 0
                                ? CurrencySemanticType.positive
                                : CurrencySemanticType.negative,
                          ),
                        ),
                        if (selectedWallet != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            l10n.allWallets,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(fontSize: 9.5),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, thickness: 1),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                l10n.netWorthLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            Icon(
                              LucideIcons.info,
                              size: 13,
                              color: AppColors.textSecondary(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: TabularCurrencyText(
                            amount: overview.netWorth,
                            fontSize: 15,
                          ),
                        ),
                        if (selectedWallet != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            l10n.allWallets,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(fontSize: 9.5),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (flat) {
      return Material(
        color: AppColors.surface(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            body,
            const Divider(),
          ],
        ),
      );
    }

    return TactileCard(
      padding: EdgeInsets.zero,
      child: body,
    );
  }

  Future<void> _showBalanceExplainerSheet(
    BuildContext context, {
    required AppLocalizations l10n,
    required List<WalletModel> wallets,
  }) {
    final int totalAllWallets = wallets.isEmpty
        ? overview.walletBalance
        : wallets.fold<int>(0, (int s, WalletModel w) => s + w.currentBalance);
    final int totalPayables = totalAllWallets - overview.safeToSpend;
    final int totalReceivables = overview.netWorth - overview.safeToSpend;

    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (BuildContext ctx) => SafeArea(
        top: false,
        child: Padding(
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
                    color: AppColors.border(ctx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.balanceExplainerTitle,
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TactileCard(
                backgroundColor: AppColors.surfaceSecondary(ctx),
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: <Widget>[
                    _explainerRow(
                      ctx,
                      label: l10n.allWallets,
                      amount: totalAllWallets,
                    ),
                    const SizedBox(height: 6),
                    _explainerRow(
                      ctx,
                      label: '− ${l10n.modePayable}',
                      amount: -totalPayables,
                      semanticType: CurrencySemanticType.negative,
                    ),
                    const Divider(height: 16),
                    _explainerRow(
                      ctx,
                      label: '= ${l10n.safeToSpendLabel}',
                      amount: overview.safeToSpend,
                      semanticType: overview.safeToSpend >= 0
                          ? CurrencySemanticType.positive
                          : CurrencySemanticType.negative,
                      bold: true,
                    ),
                    const SizedBox(height: 8),
                    _explainerRow(
                      ctx,
                      label: '+ ${l10n.modeReceivable}',
                      amount: totalReceivables,
                      semanticType: CurrencySemanticType.positive,
                      showPlusSign: true,
                    ),
                    const Divider(height: 16),
                    _explainerRow(
                      ctx,
                      label: '= ${l10n.netWorthLabel}',
                      amount: overview.netWorth,
                      bold: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.balanceExplainerSubtitle,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _explainerRow(
    BuildContext context, {
    required String label,
    required int amount,
    CurrencySemanticType semanticType = CurrencySemanticType.neutral,
    bool showPlusSign = false,
    bool bold = false,
  }) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                  color: bold
                      ? AppColors.textPrimary(context)
                      : AppColors.textSecondary(context),
                ),
          ),
        ),
        TabularCurrencyText(
          amount: amount,
          fontSize: bold ? 14 : 13,
          semanticType: semanticType,
          showPlusSign: showPlusSign,
        ),
      ],
    );
  }

  IconData _walletTypeIcon(String type) {
    switch (type) {
      case 'BANK':
        return LucideIcons.landmark;
      case 'EWALLET':
        return LucideIcons.smartphone;
      default:
        return LucideIcons.wallet;
    }
  }
}
