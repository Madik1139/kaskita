import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/wallet_model.dart';
import '../../providers/wallet_provider.dart';
import 'wallet_form_sheet.dart';

/// Modal Bottom Sheet untuk mengelola daftar Dompet Kas:
/// - Pengelompokan otomatis per tipe (Tunai / Bank / E-Wallet) beserta subtotal
/// - Penanda dompet yang dikecualikan dari total saldo utama
/// - Bagian Dompet Diarsipkan dengan aksi Pulihkan (unarchive)
class WalletManagementSheet extends ConsumerStatefulWidget {
  const WalletManagementSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const WalletManagementSheet(),
    );
  }

  @override
  ConsumerState<WalletManagementSheet> createState() =>
      _WalletManagementSheetState();
}

class _WalletManagementSheetState extends ConsumerState<WalletManagementSheet> {
  bool _showArchived = false;

  Future<void> _restoreWallet(WalletModel wallet) async {
    final AppLocalizations l10n = context.l10n;
    try {
      await ref.read(walletsProvider.notifier).unarchiveWallet(wallet.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.walletRestoredMsg)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.resolveError(error, l10n))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<WalletsState> walletsAsync = ref.watch(walletsProvider);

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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.walletManagementSheetTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: walletsAsync.when(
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
                data: (WalletsState state) {
                  if (state.wallets.isEmpty && state.archivedWallets.isEmpty) {
                    return EmptyStateView(
                      icon: LucideIcons.wallet,
                      title: l10n.walletManagementTitle,
                      subtitle: l10n.emptyTransactionsSubtitle,
                    );
                  }
                  const List<String> groupOrder = <String>[
                    'CASH',
                    'BANK',
                    'EWALLET',
                  ];
                  return SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (final String type in groupOrder)
                          ..._buildWalletGroup(
                            context,
                            type: type,
                            wallets: state.wallets
                                .where((WalletModel w) => w.type == type)
                                .toList(),
                            l10n: l10n,
                          ),
                        if (state.archivedWallets.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 8),
                          TactileCard(
                            padding: EdgeInsets.zero,
                            backgroundColor:
                                AppColors.surfaceSecondary(context),
                            child: Column(
                              children: <Widget>[
                                ListTile(
                                  key: const Key('archived_wallets_toggle'),
                                  dense: true,
                                  leading: Icon(
                                    LucideIcons.archive,
                                    size: 16,
                                    color: AppColors.textSecondary(context),
                                  ),
                                  title: Text(
                                    l10n.archivedWalletsSectionTitle(
                                      state.archivedWallets.length,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  trailing: Icon(
                                    _showArchived
                                        ? LucideIcons.chevronUp
                                        : LucideIcons.chevronDown,
                                    size: 16,
                                  ),
                                  onTap: () => setState(
                                    () => _showArchived = !_showArchived,
                                  ),
                                ),
                                if (_showArchived)
                                  for (final WalletModel archived
                                      in state.archivedWallets) ...<Widget>[
                                    const Divider(),
                                    ListTile(
                                      dense: true,
                                      title: Text(
                                        LocalizationHelper.localizeWalletName(
                                          archived.name,
                                          l10n,
                                        ),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              AppColors.textSecondary(context),
                                        ),
                                      ),
                                      subtitle: Text(
                                        _typeLabel(archived.type, l10n),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      trailing: OutlinedButton(
                                        key: Key(
                                          'restore_wallet_btn_${archived.id}',
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                        ),
                                        onPressed: () =>
                                            _restoreWallet(archived),
                                        child: Text(l10n.restoreWalletBtn),
                                      ),
                                    ),
                                  ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => WalletFormSheet.show(context),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l10n.addNewWalletBtn),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildWalletGroup(
    BuildContext context, {
    required String type,
    required List<WalletModel> wallets,
    required AppLocalizations l10n,
  }) {
    if (wallets.isEmpty) return const <Widget>[];
    final int subtotal = wallets.fold<int>(
      0,
      (int sum, WalletModel w) => sum + w.currentBalance,
    );
    final IconData typeIcon = switch (type) {
      'BANK' => LucideIcons.landmark,
      'EWALLET' => LucideIcons.smartphone,
      _ => LucideIcons.wallet,
    };

    return <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(typeIcon, size: 14, color: AppColors.textSecondary(context)),
                const SizedBox(width: 6),
                Text(
                  _typeLabel(type, l10n).toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            TabularCurrencyText(
              amount: subtotal,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              semanticType: subtotal < 0
                  ? CurrencySemanticType.negative
                  : CurrencySemanticType.neutral,
            ),
          ],
        ),
      ),
      TactileCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: <Widget>[
            for (int i = 0; i < wallets.length; i++) ...<Widget>[
              if (i > 0) const Divider(),
              _buildWalletRow(context, wallets[i], typeIcon, l10n),
            ],
          ],
        ),
      ),
      const SizedBox(height: 8),
    ];
  }

  Widget _buildWalletRow(
    BuildContext context,
    WalletModel wallet,
    IconData typeIcon,
    AppLocalizations l10n,
  ) {
    return ListTile(
      leading: CircleAvatar(
        radius: 17,
        backgroundColor: AppColors.accent(context).withValues(alpha: 0.12),
        child: Icon(typeIcon, size: 16, color: AppColors.accent(context)),
      ),
      title: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(
            LocalizationHelper.localizeWalletName(wallet.name, l10n),
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          if (wallet.excludeFromTotal)
            StatusBadge(
              label: l10n.walletExcludedBadge,
              variant: BadgeVariant.warning,
              compact: true,
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: TabularCurrencyText(
                amount: wallet.currentBalance,
                fontSize: 13.5,
                semanticType: wallet.currentBalance < 0
                    ? CurrencySemanticType.negative
                    : CurrencySemanticType.neutral,
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: l10n.edit,
            onPressed: () => WalletFormSheet.show(
              context,
              editingWallet: wallet,
            ),
            icon: Icon(
              LucideIcons.pencil,
              size: 16,
              color: AppColors.textSecondary(context),
            ),
          ),
        ],
      ),
      onTap: () => WalletFormSheet.show(context, editingWallet: wallet),
    );
  }

  String _typeLabel(String type, AppLocalizations l10n) => switch (type) {
        'BANK' => l10n.walletTypeBank,
        'EWALLET' => l10n.walletTypeEwallet,
        _ => l10n.walletTypeCash,
      };
}
