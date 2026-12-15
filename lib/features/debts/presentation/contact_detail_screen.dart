import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_motion.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/localization_helper.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/tabular_currency_text.dart';
import '../../../core/widgets/tactile_card.dart';
import '../../../l10n/app_localizations.dart';
import '../../transactions/presentation/widgets/transaction_form_sheet.dart';
import '../models/debt_models.dart';
import '../providers/debt_provider.dart';
import 'widgets/active_debt_row.dart';
import 'widgets/clean_invoice_receipt_sheet.dart';
import 'widgets/contact_and_cap_sheets.dart';
import 'widgets/debt_settlement_sheet.dart';

/// Halaman Detail Kontak Buku Hutang:
/// Menampilkan Saldo Bersih, Trust Badge, Daftar Tagihan Aktif (FIFO),
/// Riwayat Pembayaran/Cicilan, serta tombol Edit, Hapus, & Struk Gambar (PNG).
class ContactDetailScreen extends ConsumerStatefulWidget {
  const ContactDetailScreen({
    required this.contactId,
    super.key,
  });

  final int contactId;

  @override
  ConsumerState<ContactDetailScreen> createState() =>
      _ContactDetailScreenState();
}

class _ContactDetailScreenState extends ConsumerState<ContactDetailScreen> {
  bool _isDeleting = false;

  Future<void> _editDebtDueDate(DebtItemModel debt) async {
    final DateTime now = DateTime.now();
    final DateTime initial = debt.dueDate != null && debt.dueDate!.isNotEmpty
        ? (DateTime.tryParse(debt.dueDate!) ?? now)
        : now.add(const Duration(days: 7));
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) {
      return;
    }
    try {
      await ref.read(debtsDirectoryProvider.notifier).updateDebtDueDate(
            debtId: debt.id,
            dueDate: picked,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.dueDateUpdatedMsg)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppException.resolveError(error, context.l10n)),
          ),
        );
      }
    }
  }

  Future<void> _confirmCancelPayment(
    BuildContext context,
    DebtPaymentModel payment,
  ) async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await AppMotion.showSmoothDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.cancelPaymentConfirmTitle),
        content: Text(l10n.cancelPaymentConfirmSubtitle),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      try {
        await ref
            .read(debtsDirectoryProvider.notifier)
            .cancelDebtPayment(payment.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.paymentCancelledMsg)),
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
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    if (_isDeleting) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.contactDetailTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final AsyncValue<ContactDetailStateModel> detailAsync =
        ref.watch(contactDetailProvider(widget.contactId));
    final ContactSummaryModel? loadedContact = detailAsync.valueOrNull?.contact;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.contactDetailTitle),
        actions: loadedContact == null
            ? null
            : <Widget>[
                IconButton(
                  tooltip: l10n.edit,
                  onPressed: () => ContactFormSheet.show(
                    context,
                    editingContact: loadedContact,
                  ),
                  icon: const Icon(LucideIcons.pencil, size: 18),
                ),
                IconButton(
                  tooltip: l10n.delete,
                  onPressed: () => ContactActionsHelper.confirmAndDelete(
                    context: context,
                    ref: ref,
                    contact: loadedContact,
                    onBeforeDelete: () => setState(() => _isDeleting = true),
                    onAfterDelete: () => Navigator.of(context).pop(),
                    onDeleteFailed: () {
                      if (mounted) {
                        setState(() => _isDeleting = false);
                      }
                    },
                  ),
                  icon: Icon(
                    LucideIcons.trash2,
                    size: 18,
                    color: AppColors.negative(context),
                  ),
                ),
              ],
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, StackTrace _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: EmptyStateView(
              icon: LucideIcons.triangleAlert,
              title: l10n.errUnexpectedUiTitle,
              subtitle: AppException.resolveError(err, l10n),
              actionLabel: l10n.tryAgainBtn,
              onActionTap: () =>
                  ref.invalidate(contactDetailProvider(widget.contactId)),
            ),
          ),
        ),
        data: (ContactDetailStateModel detail) {
          final ContactSummaryModel contact = detail.contact;
          final String statusSubtitle = contact.netBalance > 0
              ? l10n.contactStatusTheyOwe
              : contact.netBalance < 0
                  ? l10n.contactStatusIOwe
                  : l10n.contactStatusSettled;

          return RefreshIndicator(
            onRefresh: () =>
                ref.refresh(contactDetailProvider(widget.contactId).future),
            child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              TactileCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                contact.name,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              if (contact.phoneNote.isNotEmpty)
                                Text(
                                  contact.phoneNote,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                        StatusBadge.fromTrustBadge(
                          contact.trustBadge,
                          l10n: l10n,
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(),
                    ),
                    Text(
                      statusSubtitle,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: TabularCurrencyText(
                        amount: contact.netBalance,
                        fontSize: 28,
                        showPlusSign: contact.netBalance > 0,
                        semanticType: contact.netBalance > 0
                            ? CurrencySemanticType.positive
                            : contact.netBalance < 0
                                ? CurrencySemanticType.negative
                                : CurrencySemanticType.neutral,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: detail.activeDebts.isEmpty
                                ? null
                                : () => DebtSettlementSheet.show(
                                      context,
                                      contact: contact,
                                      activeDebts: detail.activeDebts,
                                    ),
                            icon: const Icon(LucideIcons.check, size: 16),
                            label: Text(
                              l10n.settleOrPayBtn,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => CleanInvoiceReceiptSheet.show(
                              context,
                              detail: detail,
                            ),
                            icon: const Icon(LucideIcons.receiptText, size: 16),
                            label: Text(
                              l10n.shareInvoiceBtn,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('contact_detail_record_debt_btn'),
                        onPressed: () => TransactionFormSheet.show(
                          context,
                          initialTrxType: contact.netBalance < 0
                              ? 'DEBT_IN'
                              : 'RECEIVABLE_OUT',
                          initialContactId: contact.id,
                          initialContactName: contact.name,
                        ),
                        icon: const Icon(LucideIcons.plus, size: 15),
                        label: Text(l10n.recordDebtForContactBtn),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  l10n.activeDebtsSectionTitle,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              const SizedBox(height: 8),
              if (detail.activeDebts.isEmpty)
                TactileCard(
                  child: Text(
                    l10n.noActiveDebtsText,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                TactileCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: <Widget>[
                      for (int i = 0;
                          i < detail.activeDebts.length;
                          i++) ...<Widget>[
                        if (i > 0) const Divider(),
                        ActiveDebtRow(
                          item: detail.activeDebts[i],
                          l10n: l10n,
                          onEditDueDate: () =>
                              _editDebtDueDate(detail.activeDebts[i]),
                          onTap: () => DebtSettlementSheet.show(
                            context,
                            contact: contact,
                            activeDebts: detail.activeDebts,
                            initialSpecificDebt: detail.activeDebts[i],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  l10n.paymentHistorySectionTitle,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              const SizedBox(height: 8),
              if (detail.paymentHistory.isEmpty)
                TactileCard(
                  child: Text(
                    l10n.noPaymentHistoryText,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                TactileCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: <Widget>[
                      for (int i = 0;
                          i < detail.paymentHistory.length;
                          i++) ...<Widget>[
                        if (i > 0) const Divider(),
                        ListTile(
                          dense: true,
                          title: Text(
                            detail.paymentHistory[i].note,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${_formatIso(detail.paymentHistory[i].paymentDate, context.currentLanguageCode)} • ${_localizeMethod(detail.paymentHistory[i].settlementMethod, l10n)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              TabularCurrencyText(
                                amount: detail.paymentHistory[i].amountPaid,
                                fontSize: 13,
                                semanticType: CurrencySemanticType.mutation,
                              ),
                              IconButton(
                                tooltip: l10n.cancelPaymentConfirmTitle,
                                onPressed: () => _confirmCancelPayment(
                                  context,
                                  detail.paymentHistory[i],
                                ),
                                icon: Icon(
                                  LucideIcons.rotateCcw,
                                  size: 15,
                                  color: AppColors.negative(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
          );
        },
      ),
    );
  }

  String _formatIso(String raw, String langCode) {
    return DateFormatter.formatRawDateTime(raw, localeCode: langCode);
  }

  String _localizeMethod(String method, AppLocalizations l10n) {
    switch (method) {
      case 'CASH':
        return l10n.settlementMethodCash;
      case 'ITEM_TREAT':
        return l10n.settlementMethodItemTreat;
      case 'AUTO_NETTING':
        return 'Auto-Netting';
      default:
        return method;
    }
  }
}
