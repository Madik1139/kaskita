import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../l10n/app_localizations.dart';
import '../../providers/transaction_provider.dart';
import 'calendar_ledger_view.dart';
import 'daily_transaction_group_card.dart';
import 'monthly_ledger_view.dart';
import 'period_summary_header.dart';
import 'transaction_form_sheet.dart';

/// Delegate untuk `SliverPersistentHeader(pinned: true)` full-bleed (tanpa card):
/// Menempelkan baris Sub-Tab (`Harian | Kalender | Bulanan`) dan Bar Ringkasan 3 Kolom
/// (`Pemasukan | Konsumsi Murni | Selisih Bersih`) di bawah AppBar saat pengguna scroll.
class StickyLedgerHeaderDelegate extends SliverPersistentHeaderDelegate {
  const StickyLedgerHeaderDelegate({
    required this.totalIncome,
    required this.totalPureExpense,
    required this.showTopBorder,
    required this.height,
  });

  final int totalIncome;
  final int totalPureExpense;
  final bool showTopBorder;
  final double height;

  /// Menghitung tinggi header sticky secara proporsional terhadap skala teks perangkat
  /// agar bebas `RenderFlex overflow`.
  static double computeHeight(
    BuildContext context, {
    required bool showTopBorder,
  }) {
    final double textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);
    return (showTopBorder ? 1.0 : 0.0) + (48.0 + 62.0) * textScale + 2.0;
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
            child: _PeriodSwipeWrapper(
              swipeKey: const Key('sticky_summary_swipe_area'),
              child: _DirectionalPeriodSwitcher(
                childBuilder: (Key contentKey) => Center(
                  key: contentKey,
                  child: PeriodSummaryMetricsBar(
                    totalIncome: totalIncome,
                    totalPureExpense: totalPureExpense,
                  ),
                ),
              ),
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
        oldDelegate.height != height;
  }
}

/// Konten daftar catatan full-bleed (tanpa card) yang menyatu tepat di bawah
/// `StickyLedgerHeaderDelegate`, lengkap dengan gestur swipe horizontal ganti bulan.
class FlatPeriodLedgerBody extends ConsumerWidget {
  const FlatPeriodLedgerBody({
    required this.periodState,
    super.key,
  });

  final TransactionsPeriodState? periodState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final LedgerViewSubTab activeSubTab =
        ref.watch(selectedLedgerSubTabProvider);

    return Material(
      key: const Key('flat_period_ledger_body'),
      color: AppColors.surface(context),
      child: _PeriodSwipeWrapper(
        swipeKey: const Key('period_swipe_area'),
        child: _DirectionalPeriodSwitcher(
          childBuilder: (Key contentKey) => Padding(
            key: contentKey,
            padding: const EdgeInsets.only(bottom: 88),
            child: _buildLedgerBody(
              context,
              l10n: l10n,
              activeSubTab: activeSubTab,
              periodState: periodState,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLedgerBody(
    BuildContext context, {
    required AppLocalizations l10n,
    required LedgerViewSubTab activeSubTab,
    required TransactionsPeriodState? periodState,
  }) {
    if (periodState == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 56),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (activeSubTab == LedgerViewSubTab.calendar) {
      return CalendarLedgerView(
        periodState: periodState,
        embedded: true,
        enableInternalSwipe: false,
      );
    }

    if (activeSubTab == LedgerViewSubTab.monthly) {
      return MonthlyLedgerView(
        summaries: periodState.yearlySummaries,
        embedded: true,
      );
    }

    if (periodState.dailyGroups.isEmpty) {
      return EmptyStateView(
        icon: LucideIcons.receiptText,
        title: l10n.noTransactionsInPeriodTitle,
        subtitle: l10n.noTransactionsInPeriodSubtitle,
        actionLabel: l10n.recordTransactionBtn,
        onActionTap: () => TransactionFormSheet.show(context),
        framed: false,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < periodState.dailyGroups.length; i++) ...<Widget>[
          if (i > 0) const Divider(),
          DailyTransactionGroupCard(
            group: periodState.dailyGroups[i],
            embedded: true,
          ),
        ],
        const Divider(),
      ],
    );
  }
}

/// Pembungkus gestur swipe horizontal dengan umpan balik *rubber-band* halus.
/// Geser ke kiri (`dx < 0`) -> periode berikutnya (+1),
/// Geser ke kanan (`dx > 0`) -> periode sebelumnya (-1).
class _PeriodSwipeWrapper extends ConsumerStatefulWidget {
  const _PeriodSwipeWrapper({
    required this.child,
    this.swipeKey,
  });

  final Widget child;
  final Key? swipeKey;

  @override
  ConsumerState<_PeriodSwipeWrapper> createState() =>
      _PeriodSwipeWrapperState();
}

class _PeriodSwipeWrapperState extends ConsumerState<_PeriodSwipeWrapper> {
  static const double _swipeDistanceThreshold = 56.0;
  static const double _swipeVelocityThreshold = 300.0;
  static const double _maxVisualDragOffset = 36.0;

  double _rawDragDx = 0.0;

  void _handleHorizontalDragStart(DragStartDetails details) {
    if (_rawDragDx != 0.0) {
      setState(() => _rawDragDx = 0.0);
    }
  }

  void _handleHorizontalDragUpdate(DragUpdateDetails details) {
    setState(() {
      _rawDragDx += details.delta.dx;
    });
  }

  void _handleHorizontalDragEnd(DragEndDetails details) {
    final double velocityX = details.primaryVelocity ?? 0.0;
    int delta = 0;

    if (velocityX <= -_swipeVelocityThreshold ||
        _rawDragDx <= -_swipeDistanceThreshold) {
      delta = 1;
    } else if (velocityX >= _swipeVelocityThreshold ||
        _rawDragDx >= _swipeDistanceThreshold) {
      delta = -1;
    }

    setState(() => _rawDragDx = 0.0);

    if (delta != 0) {
      shiftSelectedPeriod(ref, delta);
    }
  }

  void _handleHorizontalDragCancel() {
    if (_rawDragDx != 0.0) {
      setState(() => _rawDragDx = 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double visualOffset =
        (_rawDragDx * 0.35).clamp(-_maxVisualDragOffset, _maxVisualDragOffset);

    return GestureDetector(
      key: widget.swipeKey,
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _handleHorizontalDragStart,
      onHorizontalDragUpdate: _handleHorizontalDragUpdate,
      onHorizontalDragEnd: _handleHorizontalDragEnd,
      onHorizontalDragCancel: _handleHorizontalDragCancel,
      child: ClipRect(
        child: Transform.translate(
          offset: Offset(visualOffset, 0),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Transisi geser horizontal searah perubahan periode (`periodSlideDirectionProvider`).
class _DirectionalPeriodSwitcher extends ConsumerWidget {
  const _DirectionalPeriodSwitcher({
    required this.childBuilder,
  });

  final Widget Function(Key contentKey) childBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime activePeriod = ref.watch(selectedPeriodProvider);
    final LedgerViewSubTab activeSubTab =
        ref.watch(selectedLedgerSubTabProvider);
    final int slideDirection = ref.watch(periodSlideDirectionProvider);

    final ValueKey<String> contentKey = ValueKey<String>(
      '${activePeriod.year}-${activePeriod.month}-${activeSubTab.name}',
    );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (
        Widget? currentChild,
        List<Widget> previousChildren,
      ) {
        return Stack(
          alignment: Alignment.topCenter,
          children: <Widget>[
            ...previousChildren,
            ?currentChild,
          ],
        );
      },
      transitionBuilder: (Widget child, Animation<double> animation) {
        final bool isIncoming = child.key == contentKey;
        final double beginX = isIncoming
            ? (slideDirection > 0 ? 0.14 : -0.14)
            : (slideDirection > 0 ? -0.14 : 0.14);
        final Animation<Offset> offsetAnim = Tween<Offset>(
          begin: Offset(beginX, 0),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offsetAnim,
            child: child,
          ),
        );
      },
      child: childBuilder(contentKey),
    );
  }
}
