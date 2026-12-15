import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_motion.dart';
import '../../utils/date_formatter.dart';
import '../../utils/localization_helper.dart';
import '../../../l10n/app_localizations.dart';

/// Bottom sheet pemilih Bulan & Tahun cepat (grid 4x3) dengan tombol "Bulan Ini".
class PeriodPickerSheet extends StatefulWidget {
  const PeriodPickerSheet({
    required this.initialPeriod,
    super.key,
  });

  final DateTime initialPeriod;

  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime initialPeriod,
  }) =>
      AppMotion.showSmoothBottomSheet<DateTime>(
        context: context,
        useSafeArea: true,
        builder: (_) => PeriodPickerSheet(initialPeriod: initialPeriod),
      );

  @override
  State<PeriodPickerSheet> createState() => _PeriodPickerSheetState();
}

class _PeriodPickerSheetState extends State<PeriodPickerSheet> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.initialPeriod.year;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final Color accent = AppColors.accent(context);
    final DateTime now = DateTime.now();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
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
                    l10n.selectPeriodTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(
                    DateTime(now.year, now.month, 1),
                  ),
                  child: Text(l10n.currentMonthQuickBtn),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                IconButton(
                  tooltip: l10n.previousPeriodTooltip,
                  onPressed: () => setState(() => _year -= 1),
                  icon: const Icon(LucideIcons.chevronLeft, size: 18),
                ),
                Text(
                  '$_year',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                ),
                IconButton(
                  tooltip: l10n.nextPeriodTooltip,
                  onPressed: () => setState(() => _year += 1),
                  icon: const Icon(LucideIcons.chevronRight, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 12,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                mainAxisExtent: 48,
              ),
              itemBuilder: (BuildContext context, int index) {
                final int month = index + 1;
                final bool isSelected = _year == widget.initialPeriod.year &&
                    month == widget.initialPeriod.month;
                final bool isCurrent =
                    _year == now.year && month == now.month;
                final String label = DateFormatter.shortMonthByIndex(
                  month,
                  localeCode: langCode,
                );
                return Material(
                  color: isSelected
                      ? accent.withValues(alpha: 0.14)
                      : AppColors.surfaceSecondary(context),
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => Navigator.of(context).pop(
                      DateTime(_year, month, 1),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? accent
                              : (isCurrent
                                  ? accent.withValues(alpha: 0.5)
                                  : AppColors.inputBorder(context)),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isSelected || isCurrent ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected
                              ? accent
                              : AppColors.textPrimary(context),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
