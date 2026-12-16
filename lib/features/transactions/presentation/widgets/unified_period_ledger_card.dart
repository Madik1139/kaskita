import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../providers/transaction_provider.dart';
import 'period_summary_header.dart';

/// Delegate untuk `SliverPersistentHeader(pinned: true)` full-bleed (tanpa card):
/// Menempelkan baris Sub-Tab (`Harian | Kalender | Bulanan`) dan Bar Ringkasan 3 Kolom
/// (`Pemasukan | Konsumsi Murni | Selisih Bersih`) di bawah AppBar saat pengguna scroll.
/// Tetap diam saat daftar catatan di bawahnya digeser ke bulan/tahun lain.
class StickyLedgerHeaderDelegate extends SliverPersistentHeaderDelegate {
  const StickyLedgerHeaderDelegate({
    required this.totalIncome,
    required this.totalPureExpense,
    required this.showTopBorder,
    required this.height,
    required this.theme,
    required this.localeCode,
  });

  final int totalIncome;
  final int totalPureExpense;
  final bool showTopBorder;
  final double height;
  final ThemeData theme;
  final String localeCode;

  /// Menghitung tinggi header sticky secara proporsional terhadap skala teks perangkat
  /// agar bebas `RenderFlex overflow`.
  static double computeHeight(
    BuildContext context, {
    required bool showTopBorder,
  }) {
    final double textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 3.0);
    return (showTopBorder ? 1.0 : 0.0) + (56.0 + 62.0) * textScale + 2.0;
  }

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      color: AppColors.surface(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showTopBorder) const Divider(),
          const PeriodSubTabBar(),
          const Divider(),
          Expanded(
            child: _SubtleSummaryFadeSwitcher(
              totalIncome: totalIncome,
              totalPureExpense: totalPureExpense,
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant StickyLedgerHeaderDelegate oldDelegate) {
    return oldDelegate.totalIncome != totalIncome ||
        oldDelegate.totalPureExpense != totalPureExpense ||
        oldDelegate.showTopBorder != showTopBorder ||
        oldDelegate.height != height ||
        oldDelegate.theme != theme ||
        oldDelegate.localeCode != localeCode;
  }
}

/// Transisi fade ringan untuk angka ringkasan periode agar bagian atas
/// tetap diam tenang saat daftar catatan di bawahnya digeser.
class _SubtleSummaryFadeSwitcher extends ConsumerWidget {
  const _SubtleSummaryFadeSwitcher({
    required this.totalIncome,
    required this.totalPureExpense,
  });

  final int totalIncome;
  final int totalPureExpense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime activePeriod = ref.watch(selectedPeriodProvider);
    final LedgerViewSubTab activeSubTab =
        ref.watch(selectedLedgerSubTabProvider);
    final ValueKey<String> summaryKey = ValueKey<String>(
      '${activePeriod.year}-${activePeriod.month}-${activeSubTab.name}-$totalIncome-$totalPureExpense',
    );

    return AnimatedSwitcher(
      duration: AppMotion.durationOf(context, AppMotion.fast),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: Center(
        key: summaryKey,
        child: PeriodSummaryMetricsBar(
          totalIncome: totalIncome,
          totalPureExpense: totalPureExpense,
        ),
      ),
    );
  }
}
