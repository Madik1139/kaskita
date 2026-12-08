import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/transaction_model.dart';
import '../../providers/transaction_provider.dart';
import 'calendar_ledger_view.dart';
import 'daily_transaction_group_card.dart';
import 'monthly_ledger_view.dart';
import 'transaction_form_sheet.dart';

/// Area daftar catatan (Harian / Kalender / Bulanan) berbasis `PageView.builder`
/// yang mendukung gestur swipe horizontal 1:1 mengikuti jari tanpa menggeser
/// kartu saldo maupun header sticky di atasnya.
class PeriodLedgerPager extends ConsumerStatefulWidget {
  const PeriodLedgerPager({
    required this.onRetry,
    super.key,
  });

  final Future<void> Function() onRetry;

  @override
  ConsumerState<PeriodLedgerPager> createState() => _PeriodLedgerPagerState();
}

class _PeriodLedgerPagerState extends ConsumerState<PeriodLedgerPager> {
  static const int _baseYear = 2000;
  static const int _baseMonth = 1;

  late final PageController _pageController;
  late int _currentPage;
  bool _isProgrammaticScroll = false;

  int _pageFor(DateTime period, LedgerViewSubTab subTab) {
    if (subTab == LedgerViewSubTab.monthly) {
      return (period.year - _baseYear).clamp(0, 200);
    }
    return ((period.year - _baseYear) * 12 + (period.month - _baseMonth))
        .clamp(0, 2400);
  }

  DateTime _periodForPage(
    int page,
    LedgerViewSubTab subTab,
    DateTime referencePeriod,
  ) {
    if (subTab == LedgerViewSubTab.monthly) {
      return DateTime(_baseYear + page, referencePeriod.month, 1);
    }
    return DateTime(_baseYear, _baseMonth + page, 1);
  }

  @override
  void initState() {
    super.initState();
    final DateTime initialPeriod = ref.read(selectedPeriodProvider);
    final LedgerViewSubTab initialSubTab =
        ref.read(selectedLedgerSubTabProvider);
    _currentPage = _pageFor(initialPeriod, initialSubTab);
    _pageController = PageController(initialPage: _currentPage);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _syncPageToPeriod(DateTime targetPeriod, LedgerViewSubTab subTab) {
    final int targetPage = _pageFor(targetPeriod, subTab);
    if (targetPage == _currentPage) {
      return;
    }
    _currentPage = targetPage;
    if (!_pageController.hasClients) {
      return;
    }
    final int visiblePage = _pageController.page?.round() ?? targetPage;
    if ((targetPage - visiblePage).abs() <= 2) {
      _isProgrammaticScroll = true;
      _pageController
          .animateToPage(
            targetPage,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
        if (mounted) {
          _isProgrammaticScroll = false;
        }
      });
    } else {
      _pageController.jumpToPage(targetPage);
    }
  }

  void _handlePageChanged(int page) {
    if (_isProgrammaticScroll || page == _currentPage) {
      return;
    }
    final LedgerViewSubTab subTab = ref.read(selectedLedgerSubTabProvider);
    final DateTime currentPeriod = ref.read(selectedPeriodProvider);
    final int delta = page - _currentPage;
    _currentPage = page;

    final DateTime nextPeriod = _periodForPage(page, subTab, currentPeriod);
    ref.read(periodSlideDirectionProvider.notifier).state = delta >= 0 ? 1 : -1;
    ref.read(selectedPeriodProvider.notifier).state = nextPeriod;
    ref.read(selectedCalendarDayProvider.notifier).state = nextPeriod;
  }

  @override
  Widget build(BuildContext context) {
    final LedgerViewSubTab activeSubTab =
        ref.watch(selectedLedgerSubTabProvider);
    final DateTime activePeriod = ref.watch(selectedPeriodProvider);
    final int? selectedWalletId = ref.watch(selectedWalletIdProvider);

    ref.listen<DateTime>(
      selectedPeriodProvider,
      (DateTime? previous, DateTime next) {
        final LedgerViewSubTab subTab = ref.read(selectedLedgerSubTabProvider);
        _syncPageToPeriod(next, subTab);
      },
    );

    ref.listen<LedgerViewSubTab>(
      selectedLedgerSubTabProvider,
      (LedgerViewSubTab? previous, LedgerViewSubTab next) {
        final bool wasMonthly = previous == LedgerViewSubTab.monthly;
        final bool isMonthly = next == LedgerViewSubTab.monthly;
        if (wasMonthly != isMonthly) {
          final DateTime period = ref.read(selectedPeriodProvider);
          final int targetPage = _pageFor(period, next);
          _currentPage = targetPage;
          if (_pageController.hasClients) {
            _pageController.jumpToPage(targetPage);
          }
        }
      },
    );

    return Material(
      color: AppColors.surface(context),
      child: PageView.builder(
        key: const Key('period_swipe_area'),
        controller: _pageController,
        onPageChanged: _handlePageChanged,
        physics: const PageScrollPhysics(),
        itemBuilder: (BuildContext context, int page) {
          final DateTime pagePeriod =
              _periodForPage(page, activeSubTab, activePeriod);
          return AnimatedSwitcher(
            duration: AppMotion.durationOf(context, AppMotion.fast),
            switchInCurve: AppMotion.enterCurve,
            switchOutCurve: AppMotion.exitCurve,
            child: KeyedSubtree(
              key: ValueKey<LedgerViewSubTab>(activeSubTab),
              child: _PeriodLedgerPageContent(
                pagePeriod: pagePeriod,
                activeSubTab: activeSubTab,
                selectedWalletId: selectedWalletId,
                onRetry: widget.onRetry,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PeriodLedgerPageContent extends ConsumerWidget {
  const _PeriodLedgerPageContent({
    required this.pagePeriod,
    required this.activeSubTab,
    required this.selectedWalletId,
    required this.onRetry,
  });

  final DateTime pagePeriod;
  final LedgerViewSubTab activeSubTab;
  final int? selectedWalletId;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;

    if (activeSubTab == LedgerViewSubTab.monthly) {
      final AsyncValue<List<MonthlySummaryModel>> yearlyAsync = ref.watch(
        yearlyMonthlySummariesProvider(
          (year: pagePeriod.year, walletId: selectedWalletId),
        ),
      );
      return yearlyAsync.when(
        loading: () => _buildLoading(l10n),
        error: (Object error, StackTrace _) =>
            _buildError(context, l10n, error),
        data: (List<MonthlySummaryModel> summaries) => ListView(
          key: PageStorageKey<String>(
            'monthly_${pagePeriod.year}_${selectedWalletId ?? 'all'}',
          ),
          padding: const EdgeInsets.only(bottom: 88),
          physics: const AlwaysScrollableScrollPhysics(),
          children: <Widget>[
            MonthlyLedgerView(
              summaries: summaries,
              embedded: true,
            ),
          ],
        ),
      );
    }

    final AsyncValue<TransactionsPeriodState> periodAsync = ref.watch(
      periodDataProvider(
        (
          year: pagePeriod.year,
          month: pagePeriod.month,
          walletId: selectedWalletId,
        ),
      ),
    );

    return periodAsync.when(
      loading: () => _buildLoading(l10n),
      error: (Object error, StackTrace _) => _buildError(context, l10n, error),
      data: (TransactionsPeriodState periodState) {
        if (activeSubTab == LedgerViewSubTab.calendar) {
          return ListView(
            key: PageStorageKey<String>(
              'calendar_${pagePeriod.year}_${pagePeriod.month}_${selectedWalletId ?? 'all'}',
            ),
            padding: const EdgeInsets.only(bottom: 88),
            physics: const AlwaysScrollableScrollPhysics(),
            children: <Widget>[
              CalendarLedgerView(
                periodState: periodState,
                embedded: true,
                enableInternalSwipe: false,
              ),
            ],
          );
        }

        if (periodState.dailyGroups.isEmpty) {
          return ListView(
            key: PageStorageKey<String>(
              'daily_empty_${pagePeriod.year}_${pagePeriod.month}_${selectedWalletId ?? 'all'}',
            ),
            padding: const EdgeInsets.only(bottom: 88),
            physics: const AlwaysScrollableScrollPhysics(),
            children: <Widget>[
              EmptyStateView(
                icon: LucideIcons.receiptText,
                title: l10n.noTransactionsInPeriodTitle,
                subtitle: l10n.noTransactionsInPeriodSubtitle,
                actionLabel: l10n.recordTransactionBtn,
                onActionTap: () => TransactionFormSheet.show(context),
                framed: false,
              ),
            ],
          );
        }

        final int groupCount = periodState.dailyGroups.length;
        return ListView.separated(
          key: PageStorageKey<String>(
            'daily_${pagePeriod.year}_${pagePeriod.month}_${selectedWalletId ?? 'all'}',
          ),
          padding: const EdgeInsets.only(bottom: 88),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: groupCount + 1,
          separatorBuilder: (BuildContext context, int index) =>
              const Divider(),
          itemBuilder: (BuildContext context, int index) {
            if (index == groupCount) {
              return const SizedBox.shrink();
            }
            return DailyTransactionGroupCard(
              group: periodState.dailyGroups[index],
              embedded: true,
            );
          },
        );
      },
    );
  }

  Widget _buildLoading(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      physics: const AlwaysScrollableScrollPhysics(),
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 56),
          child: Center(
            child: CircularProgressIndicator(
              semanticsLabel: l10n.appTitle,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError(
    BuildContext context,
    AppLocalizations l10n,
    Object error,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 88),
      physics: const AlwaysScrollableScrollPhysics(),
      children: <Widget>[
        EmptyStateView(
          icon: LucideIcons.triangleAlert,
          title: l10n.errUnexpectedUiTitle,
          subtitle: AppException.resolveError(error, l10n),
          actionLabel: l10n.tryAgainBtn,
          onActionTap: onRetry,
          framed: false,
        ),
      ],
    );
  }
}
