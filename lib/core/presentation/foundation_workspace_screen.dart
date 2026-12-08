import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../features/debts/presentation/debt_directory_tab_view.dart';
import '../../features/debts/providers/debt_provider.dart';
import '../../features/reports/presentation/reports_tab_view.dart';
import '../../features/reports/providers/report_provider.dart';
import '../../features/settings/presentation/settings_tab_view.dart';
import '../../features/settings/providers/settings_provider.dart';
import '../../features/transactions/models/smart_input_result.dart';
import '../../features/transactions/models/transaction_model.dart';
import '../../features/transactions/presentation/widgets/transaction_form_sheet.dart';
import '../../features/transactions/presentation/widgets/unified_period_ledger_card.dart';
import '../../features/transactions/providers/transaction_provider.dart';
import '../../features/wallets/presentation/widgets/onboarding_balance_sheet.dart';
import '../../features/wallets/providers/category_provider.dart';
import '../../features/wallets/providers/wallet_provider.dart';
import '../../l10n/app_localizations.dart';
import '../errors/app_exception.dart';
import '../models/ledger_summary_model.dart';
import '../providers/app_preferences_provider.dart';
import '../providers/ledger_overview_provider.dart';
import '../theme/app_colors.dart';
import '../utils/localization_helper.dart';
import '../widgets/empty_state_view.dart';
import 'widgets/home_app_bar_actions.dart';
import 'widgets/unified_ledger_summary_card.dart';

/// Kerangka Navigasi 4 Tab & Beranda KasKita:
/// 100% murni UI (mengambil state melalui Riverpod tanpa impor SQLite).
class FoundationWorkspaceScreen extends ConsumerStatefulWidget {
  const FoundationWorkspaceScreen({super.key});

  @override
  ConsumerState<FoundationWorkspaceScreen> createState() =>
      _FoundationWorkspaceScreenState();
}

class _FoundationWorkspaceScreenState
    extends ConsumerState<FoundationWorkspaceScreen> {
  int _selectedTabIndex = 0;
  final Set<int> _mountedTabs = <int>{0};
  bool _onboardingDialogOpened = false;

  Future<void> _refreshAllProviders() async {
    await ref.read(walletsProvider.notifier).refresh();
    await ref.read(categoriesProvider.notifier).refresh();
    await ref.read(transactionsProvider.notifier).refresh();
    await ref.read(debtsDirectoryProvider.notifier).refresh();
    await ref.read(ledgerOverviewProvider.notifier).refreshOverview();
    ref.invalidate(reportsProvider);
    await ref.read(settingsProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<LedgerOverviewState> overviewAsync =
        ref.watch(ledgerOverviewProvider);
    final AsyncValue<TransactionsPeriodState> transactionsAsync =
        ref.watch(transactionsProvider);
    final AppLocalizations l10n = context.l10n;

    ref.listen<AsyncValue<WalletsState>>(
      walletsProvider,
      (AsyncValue<WalletsState>? previous, AsyncValue<WalletsState> next) {
        final WalletsState? state = next.valueOrNull;
        if (state != null &&
            !state.isOnboardingCompleted &&
            !_onboardingDialogOpened) {
          _onboardingDialogOpened = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              OnboardingBalanceSheet.show(context);
            }
          });
        }
      },
    );

    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 12,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/icons/app_icon_1024.png',
                  width: 30,
                  height: 30,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l10n.appTitle,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          actions: _selectedTabIndex == 0
              ? const <Widget>[HomeAppBarActions()]
              : null,
        ),
        body: FocusTraversalOrder(
          order: const NumericFocusOrder(1),
          child: IndexedStack(
            index: _selectedTabIndex,
            children: <Widget>[
              _buildHomeTab(context, overviewAsync, transactionsAsync, l10n),
              if (_mountedTabs.contains(1))
                const DebtDirectoryTabView()
              else
                const SizedBox.shrink(),
              if (_mountedTabs.contains(2))
                const ReportsTabView()
              else
                const SizedBox.shrink(),
              if (_mountedTabs.contains(3))
                const SettingsTabView()
              else
                const SizedBox.shrink(),
            ],
          ),
        ),
        floatingActionButton: _selectedTabIndex >= 2
            ? null
            : FocusTraversalOrder(
                order: const NumericFocusOrder(2),
                child: _buildFloatingActions(context, l10n),
              ),
        bottomNavigationBar: FocusTraversalOrder(
          order: const NumericFocusOrder(3),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.border(context), width: 1),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _selectedTabIndex,
              onDestinationSelected: (int index) => setState(() {
                _selectedTabIndex = index;
                _mountedTabs.add(index);
              }),
              destinations: <NavigationDestination>[
                NavigationDestination(
                  icon: const Icon(LucideIcons.wallet),
                  label: l10n.navHome,
                ),
                NavigationDestination(
                  icon: const Icon(LucideIcons.bookUser),
                  label: l10n.navDebtBook,
                ),
                NavigationDestination(
                  icon: const Icon(LucideIcons.chartColumn),
                  label: l10n.navReports,
                ),
                NavigationDestination(
                  icon: const Icon(LucideIcons.settings),
                  label: l10n.navSettings,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingActions(BuildContext context, AppLocalizations l10n) {
    final Widget primaryFab = FloatingActionButton.extended(
      heroTag: 'primary_quick_record_fab',
      tooltip: l10n.quickRecord,
      onPressed: () => TransactionFormSheet.show(context),
      backgroundColor: AppColors.accent(context),
      foregroundColor:
          AppColors.isDark(context) ? AppColors.darkBackground : Colors.white,
      icon: const Icon(LucideIcons.plus, size: 20),
      label: Text(
        l10n.quickRecord,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
    if (_selectedTabIndex != 0) {
      return primaryFab;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _HomeQuickShortcutButton(
          key: const Key('home_quick_voice_btn'),
          icon: LucideIcons.mic,
          tooltip: l10n.voiceRecordTooltip,
          onTap: () => TransactionFormSheet.show(
            context,
            initialQuickInput: TransactionQuickInputAction.voice,
          ),
        ),
        const SizedBox(width: 8),
        _HomeQuickShortcutButton(
          key: const Key('home_quick_receipt_btn'),
          icon: LucideIcons.scanLine,
          tooltip: l10n.receiptScanTooltip,
          onTap: () => TransactionFormSheet.show(
            context,
            initialQuickInput: TransactionQuickInputAction.receipt,
          ),
        ),
        const SizedBox(width: 8),
        primaryFab,
      ],
    );
  }

  Widget _buildHomeTab(
    BuildContext context,
    AsyncValue<LedgerOverviewState> overviewAsync,
    AsyncValue<TransactionsPeriodState> transactionsAsync,
    AppLocalizations l10n,
  ) {
    final LedgerViewSubTab activeSubTab =
        ref.watch(selectedLedgerSubTabProvider);
    final bool isBalanceCardVisible =
        ref.watch(homeBalanceCardVisibleProvider);

    return overviewAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object err, StackTrace _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: EmptyStateView(
            icon: LucideIcons.triangleAlert,
            title: l10n.errUnexpectedUiTitle,
            subtitle: AppException.resolveError(err, l10n),
            actionLabel: l10n.tryAgainBtn,
            onActionTap: _refreshAllProviders,
          ),
        ),
      ),
      data: (LedgerOverviewState overview) {
        final TransactionsPeriodState? periodState =
            transactionsAsync.valueOrNull;
        final bool isMonthlyTab = activeSubTab == LedgerViewSubTab.monthly;
        final int headerIncome = isMonthlyTab
            ? (periodState?.yearlySummaries.fold<int>(
                  0,
                  (int sum, MonthlySummaryModel m) => sum + m.totalIncome,
                ) ??
                0)
            : (periodState?.monthTotalIncome ?? 0);
        final int headerPureExpense = isMonthlyTab
            ? (periodState?.yearlySummaries.fold<int>(
                  0,
                  (int sum, MonthlySummaryModel m) => sum + m.totalPureExpense,
                ) ??
                0)
            : (periodState?.monthTotalPureExpense ?? 0);

        return RefreshIndicator(
          onRefresh: _refreshAllProviders,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double stickyHeight =
                  StickyLedgerHeaderDelegate.computeHeight(
                context,
                showTopBorder: isBalanceCardVisible,
              );
              final double minBodyHeight =
                  (constraints.maxHeight - stickyHeight)
                      .clamp(0.0, double.infinity);

              return PeriodSwipeWrapper(
                swipeKey: const Key('period_swipe_area'),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: <Widget>[
                    SliverToBoxAdapter(
                      child: AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: isBalanceCardVisible
                            ? Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: UnifiedLedgerSummaryCard(
                                  overview: overview,
                                  flat: true,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: StickyLedgerHeaderDelegate(
                        totalIncome: headerIncome,
                        totalPureExpense: headerPureExpense,
                        showTopBorder: isBalanceCardVisible,
                        height: stickyHeight,
                      ),
                    ),
                    FlatPeriodLedgerBody(
                      transactionsAsync: transactionsAsync,
                      minBodyHeight: minBodyHeight,
                      onRetry: _refreshAllProviders,
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _HomeQuickShortcutButton extends StatelessWidget {
  const _HomeQuickShortcutButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: AppColors.surface(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AppColors.border(context), width: 1),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(
                icon,
                size: 20,
                color: AppColors.accent(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
