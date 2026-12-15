import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/debt_models.dart';

/// Baris Tagihan Aktif pada halaman Detail Kontak.
class ActiveDebtRow extends StatelessWidget {
  const ActiveDebtRow({
    required this.item,
    required this.l10n,
    required this.onTap,
    this.onEditDueDate,
    super.key,
  });

  final DebtItemModel item;
  final AppLocalizations l10n;
  final VoidCallback onTap;
  final VoidCallback? onEditDueDate;

  @override
  Widget build(BuildContext context) {
    final bool isReceivable = item.debtType == 'RECEIVABLE';
    final DateTime? parsedDue =
        (item.dueDate != null && item.dueDate!.isNotEmpty)
            ? DateTime.tryParse(item.dueDate!)
            : null;
    final DateTime todayStart = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final bool isOverdue =
        parsedDue != null && parsedDue.isBefore(todayStart);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        item.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      StatusBadge.fromDebtStatus(item.status, l10n: l10n),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.initialAndRemainingLabel(
                      CurrencyFormatter.format(item.principalAmount),
                      CurrencyFormatter.format(item.remainingAmount),
                    ),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                  ),
                  if (item.dueDate != null && item.dueDate!.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (isOverdue) ...<Widget>[
                          Icon(
                            LucideIcons.triangleAlert,
                            size: 13,
                            color: AppColors.negative(context),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            isOverdue
                                ? '${l10n.filterOverdue} • ${_formatIso(item.dueDate!, context.currentLanguageCode)}'
                                : '${l10n.dueDateLabel}: ${_formatIso(item.dueDate!, context.currentLanguageCode)}',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: isOverdue
                                          ? AppColors.negative(context)
                                          : AppColors.warning(context),
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                        ),
                      ],
                    ),
                  if (item.status == 'PARTIAL' &&
                      item.principalAmount > 0) ...<Widget>[
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: ((item.principalAmount - item.remainingAmount) /
                                item.principalAmount)
                            .clamp(0.0, 1.0),
                        minHeight: 5,
                        semanticsLabel: l10n.debtPaidProgressSemantics(
                          (((item.principalAmount - item.remainingAmount) /
                                      item.principalAmount)
                                  .clamp(0.0, 1.0) *
                              100)
                              .round(),
                        ),
                        backgroundColor: AppColors.surfaceSecondary(context),
                        color: AppColors.accent(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: TabularCurrencyText(
                  amount: isReceivable
                      ? item.remainingAmount
                      : -item.remainingAmount,
                  showPlusSign: isReceivable,
                  semanticType: isReceivable
                      ? CurrencySemanticType.positive
                      : CurrencySemanticType.negative,
                ),
              ),
            ),
            if (onEditDueDate != null)
              IconButton(
                tooltip: l10n.editDueDateTooltip,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                padding: EdgeInsets.zero,
                icon: Icon(
                  LucideIcons.calendarClock,
                  size: 16,
                  color: AppColors.textSecondary(context),
                ),
                onPressed: onEditDueDate,
              ),
            const SizedBox(width: 4),
            Icon(
              LucideIcons.chevronRight,
              size: 15,
              color: AppColors.textSecondary(context),
            ),
          ],
        ),
      ),
    );
  }

  String _formatIso(String raw, String langCode) {
    final DateTime? parsed = DateTime.tryParse(raw);
    return parsed != null
        ? DateFormatter.mediumDate(parsed, localeCode: langCode)
        : raw;
  }
}

