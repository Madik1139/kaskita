import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../transactions/models/transaction_model.dart';
import '../../providers/debt_provider.dart';

/// Banner pintar di Form Input Transaksi untuk:
/// 1. Peringatan Rem Piutang (Lending Cap) saat total piutang melewati batas.
/// 2. Deteksi Saldo Silang (Auto-Netting) saat mencatat hutang/piutang pada kontak bersaldo lawan.
class DebtSmartAlertBanners extends ConsumerStatefulWidget {
  const DebtSmartAlertBanners({
    required this.trxType,
    required this.isSplitTalangan,
    required this.totalWalletAmount,
    required this.friendShareAmount,
    required this.selectedContact,
    required this.onApplyAutoNetting,
    this.isEditing = false,
    this.existingReceivableAmount = 0,
    super.key,
  });

  final String trxType;
  final bool isSplitTalangan;
  final int totalWalletAmount;
  final int friendShareAmount;
  final ContactOptionModel? selectedContact;
  final void Function({required bool nonCashOnly}) onApplyAutoNetting;
  final bool isEditing;
  final int existingReceivableAmount;

  @override
  ConsumerState<DebtSmartAlertBanners> createState() =>
      _DebtSmartAlertBannersState();
}

class _DebtSmartAlertBannersState extends ConsumerState<DebtSmartAlertBanners> {
  bool _nonCashOnly = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final DebtsDirectoryState? dirState =
        ref.watch(debtsDirectoryProvider).valueOrNull;

    final int addedReceivable = widget.trxType == 'RECEIVABLE_OUT'
        ? widget.totalWalletAmount
        : (widget.trxType == 'EXPENSE' && widget.isSplitTalangan
            ? widget.friendShareAmount
            : 0);

    final int baseReceivables = dirState == null
        ? 0
        : math.max(0, dirState.totalReceivables - widget.existingReceivableAmount);
    final bool showLendingCapWarning = dirState != null &&
        addedReceivable > 0 &&
        dirState.lendingCapLimit > 0 &&
        (baseReceivables + addedReceivable) > dirState.lendingCapLimit;

    final ContactOptionModel? contact = widget.selectedContact;
    final bool hasOppositeBalance = !widget.isEditing &&
        contact != null &&
        ((widget.trxType == 'DEBT_IN' && contact.netBalance > 0) ||
            (widget.trxType == 'RECEIVABLE_OUT' && contact.netBalance < 0));

    if (!showLendingCapWarning && !hasOppositeBalance) {
      return const SizedBox.shrink();
    }

    final Color warningColor = AppColors.warning(context);
    final Color mutationColor = AppColors.mutation(context);

    return Semantics(
      container: true,
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showLendingCapWarning) ...<Widget>[
            const SizedBox(height: 8),
            TactileCard(
              backgroundColor: AppColors.warningBg(context),
              borderColor: warningColor,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: <Widget>[
                  Icon(LucideIcons.triangleAlert, size: 16, color: warningColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.errLendingCapExceededWarning(
                        CurrencyFormatter.format(dirState.lendingCapLimit),
                      ),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: warningColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        if (hasOppositeBalance) ...<Widget>[
          const SizedBox(height: 8),
          TactileCard(
            backgroundColor: AppColors.mutationBg(context),
            borderColor: mutationColor,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        LucideIcons.arrowLeftRight,
                        size: 16,
                        color: mutationColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.autoNettingBannerTitle,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: mutationColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.autoNettingBannerSubtitle(
                              contact.name,
                              CurrencyFormatter.format(
                                contact.netBalance.abs(),
                              ),
                            ),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                CheckboxListTile(
                  value: _nonCashOnly,
                  onChanged: (bool? val) =>
                      setState(() => _nonCashOnly = val ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    l10n.autoNettingNonCashToggle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 4),
                FilledButton.tonal(
                  onPressed: () =>
                      widget.onApplyAutoNetting(nonCashOnly: _nonCashOnly),
                  child: Text(
                    l10n.applyAutoNettingBtn,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        ],
      ),
    );
  }
}

