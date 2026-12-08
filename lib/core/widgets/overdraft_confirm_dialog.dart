import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../features/wallets/models/wallet_model.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../utils/app_motion.dart';
import '../utils/localization_helper.dart';
import 'tabular_currency_text.dart';

/// Data dampak saldo dompet yang akan menjadi negatif setelah transaksi/aksi.
class OverdraftWalletImpact {
  const OverdraftWalletImpact({
    required this.walletName,
    required this.currentBalance,
    required this.projectedBalance,
  });

  final String walletName;
  final int currentBalance;
  final int projectedBalance;
}

/// Helper ringkas untuk memeriksa 1 dompet keluar (`amount > 0`).
/// Jika saldo akhir `< 0`, menampilkan dialog konfirmasi dan mengembalikan pilihan user.
Future<bool> confirmSingleWalletOverdraftIfNeeded(
  BuildContext context, {
  required List<WalletModel> wallets,
  required int? walletId,
  required int outflowAmount,
  String? confirmLabel,
}) async {
  if (walletId == null || outflowAmount <= 0) {
    return true;
  }
  WalletModel? wallet;
  for (final WalletModel w in wallets) {
    if (w.id == walletId) {
      wallet = w;
      break;
    }
  }
  if (wallet == null) {
    return true;
  }
  final int projected = wallet.currentBalance - outflowAmount;
  if (projected >= 0) {
    return true;
  }
  return showOverdraftConfirmDialog(
    context,
    impacts: <OverdraftWalletImpact>[
      OverdraftWalletImpact(
        walletName: wallet.name,
        currentBalance: wallet.currentBalance,
        projectedBalance: projected,
      ),
    ],
    confirmLabel: confirmLabel,
  );
}

/// Menampilkan dialog konfirmasi *Tactile Financial Ledger* saat transaksi keluar,
/// edit, hapus, atau pembatalan cicilan akan membuat saldo dompet menjadi minus.
/// Mengembalikan `true` jika pengguna memilih tetap melanjutkan.
Future<bool> showOverdraftConfirmDialog(
  BuildContext context, {
  required List<OverdraftWalletImpact> impacts,
  String? confirmLabel,
}) async {
  if (impacts.isEmpty) {
    return true;
  }
  final AppLocalizations l10n = context.l10n;
  final bool? result = await AppMotion.showSmoothDialog<bool>(
    context: context,
    builder: (BuildContext ctx) {
      final Color warningColor = AppColors.warning(ctx);
      final Color borderColor = AppColors.border(ctx);
      final Color secondarySurface = AppColors.surfaceSecondary(ctx);

      return AlertDialog(
        title: Row(
          children: <Widget>[
            Icon(
              LucideIcons.triangleAlert,
              size: 20,
              color: warningColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.overdraftConfirmTitle,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.overdraftConfirmSubtitle,
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary(ctx),
                    ),
              ),
              const SizedBox(height: 12),
              ...impacts.map(
                (OverdraftWalletImpact impact) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: secondarySurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        LocalizationHelper.localizeWalletName(
                          impact.walletName,
                          l10n,
                        ),
                        style: Theme.of(ctx).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              l10n.overdraftCurrentBalanceLabel,
                              style: Theme.of(ctx).textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TabularCurrencyText(
                            amount: impact.currentBalance,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            semanticType: impact.currentBalance < 0
                                ? CurrencySemanticType.negative
                                : CurrencySemanticType.neutral,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              l10n.overdraftProjectedBalanceLabel,
                              style: Theme.of(ctx).textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TabularCurrencyText(
                            amount: impact.projectedBalance,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            semanticType: CurrencySemanticType.negative,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: warningColor,
              foregroundColor: AppColors.onWarning(ctx),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel ?? l10n.overdraftConfirmSaveBtn),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
