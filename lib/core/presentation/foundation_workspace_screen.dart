import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../features/debts/presentation/debt_directory_tab_view.dart';
import '../../features/debts/providers/debt_provider.dart';
import '../../features/reports/presentation/reports_tab_view.dart';
import '../../features/reports/providers/report_provider.dart';
import '../../features/settings/data/ota_update_service.dart';
import '../../features/settings/data/release_notes_service.dart';
import '../../features/settings/models/settings_models.dart';
import '../../features/settings/presentation/settings_tab_view.dart';
import '../../features/settings/presentation/widgets/ota_update_dialog.dart';
import '../../features/settings/presentation/widgets/whats_new_sheet.dart';
import '../../features/settings/providers/settings_provider.dart';
import '../../features/transactions/models/smart_input_result.dart';
import '../../features/transactions/models/transaction_model.dart';
import '../../features/transactions/presentation/widgets/period_ledger_pager.dart';
import '../../features/transactions/presentation/widgets/recurring_transactions_sheet.dart';
import '../../features/transactions/presentation/widgets/transaction_form_sheet.dart';
import '../../features/transactions/presentation/widgets/unified_period_ledger_card.dart';
import '../../features/transactions/providers/transaction_provider.dart';
import '../../features/transactions/providers/transaction_selection_provider.dart';
import '../../features/wallets/presentation/widgets/onboarding_balance_sheet.dart';
import '../../features/wallets/presentation/widgets/welcome_tour_sheet.dart';
import '../../features/wallets/providers/category_provider.dart';
import '../../features/wallets/providers/wallet_provider.dart';
import '../../l10n/app_localizations.dart';
import '../errors/app_exception.dart';
import '../models/ledger_summary_model.dart';
import '../providers/app_preferences_provider.dart';
import '../providers/ledger_overview_provider.dart';
import '../providers/share_intent_provider.dart';
import '../services/home_widget_sync_service.dart';
import '../theme/app_colors.dart';
import '../utils/app_motion.dart';
import '../utils/localization_helper.dart';
import '../widgets/empty_state_view.dart';
import 'widgets/home_app_bar_actions.dart';
import 'widgets/home_selection_app_bar.dart';
import 'widgets/quick_record_speed_dial.dart';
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
    extends ConsumerState<FoundationWorkspaceScreen>
    with SingleTickerProviderStateMixin {
  int _selectedTabIndex = 0;
  int _tabSlideDirection = 1;
  final Set<int> _mountedTabs = <int>{0};
  bool _onboardingDialogOpened = false;
  bool _whatsNewChecked = false;
  bool _isSpeedDialOpen = false;
  bool _isHandlingSharedImage = false;
  bool _isHandlingQuickAction = false;
  String? _lastSyncedWidgetSignature;
  late final AnimationController _tabAnimController;
  late final Animation<double> _tabAnim;

  @override
  void initState() {
    super.initState();
    _tabAnimController = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
      value: 1.0,
    );
    _tabAnim = CurvedAnimation(
      parent: _tabAnimController,
      curve: AppMotion.enterCurve,
    );
  }

  @override
  void dispose() {
    _tabAnimController.dispose();
    super.dispose();
  }

  Future<void> _refreshAllProviders() async {
    await ref.read(walletsProvider.notifier).refresh();
    await ref.read(categoriesProvider.notifier).refresh();
    await ref.read(transactionsProvider.notifier).refresh();
    await ref.read(debtsDirectoryProvider.notifier).refresh();
    await ref.read(ledgerOverviewProvider.notifier).refreshOverview();
    ref.invalidate(reportsProvider);
    await ref.read(settingsProvider.notifier).refresh();
  }

  void _closeSpeedDial() {
    if (_isSpeedDialOpen) {
      setState(() => _isSpeedDialOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<LedgerOverviewState> overviewAsync =
        ref.watch(ledgerOverviewProvider);
    final AsyncValue<TransactionsPeriodState> transactionsAsync =
        ref.watch(transactionsProvider);
    final AppLocalizations l10n = context.l10n;
    final Set<int> selectedIds = ref.watch(transactionSelectionProvider);
    final bool isHomeSelectionMode =
        _selectedTabIndex == 0 && selectedIds.isNotEmpty;
    final bool showQuickRecordFab =
        _selectedTabIndex < 2 && !isHomeSelectionMode;
    final String? pendingSharedImagePath =
        ref.watch(pendingSharedImagePathProvider);
    final String? pendingQuickAction = ref.watch(pendingQuickActionProvider);
    final bool lockEnabled =
        ref.watch(settingsProvider).valueOrNull?.appLockEnabled ?? false;
    final bool isLocked = ref.watch(isAppLockedProvider);
    final bool isUnlocked = !lockEnabled || !isLocked;
    final WalletsState? walletsState = ref.watch(walletsProvider).valueOrNull;
    final bool onboardingCompleted = walletsState?.isOnboardingCompleted ?? false;
    final String langCode = ref.watch(appLocaleProvider).languageCode;

    if (walletsState != null) {
      final int totalBal = walletsState.indicators.totalWalletBalance;
      final int safeBal = walletsState.indicators.safeToSpend;
      final String sig = '$totalBal|$safeBal|$lockEnabled|$langCode';
      if (_lastSyncedWidgetSignature != sig) {
        _lastSyncedWidgetSignature = sig;
        HomeWidgetSyncService.syncSummary(
          walletBalance: totalBal,
          safeToSpend: safeBal,
          appLockEnabled: lockEnabled,
          languageCode: langCode,
        );
      }
    }

    if (pendingQuickAction == 'record' &&
        isUnlocked &&
        onboardingCompleted &&
        !_isHandlingQuickAction &&
        pendingSharedImagePath == null) {
      _isHandlingQuickAction = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) {
          _isHandlingQuickAction = false;
          return;
        }
        ref.read(pendingQuickActionProvider.notifier).state = null;
        _closeSpeedDial();
        try {
          await TransactionFormSheet.show(context);
        } finally {
          _isHandlingQuickAction = false;
        }
      });
    }

    if (pendingSharedImagePath != null &&
        isUnlocked &&
        onboardingCompleted &&
        !_isHandlingSharedImage) {
      _isHandlingSharedImage = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) {
          _isHandlingSharedImage = false;
          return;
        }
        ref.read(pendingSharedImagePathProvider.notifier).state = null;
        _closeSpeedDial();
        try {
          await TransactionFormSheet.show(
            context,
            initialSharedImagePath: pendingSharedImagePath,
          );
        } finally {
          _isHandlingSharedImage = false;
        }
      });
    }

    if (onboardingCompleted &&
        isUnlocked &&
        !_whatsNewChecked &&
        !_onboardingDialogOpened &&
        pendingSharedImagePath == null) {
      _whatsNewChecked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!context.mounted) return;
        try {
          final ReleaseNotesService releaseService =
              ref.read(releaseNotesServiceProvider);
          final bool shouldShowWhatsNew =
              await releaseService.shouldShowWhatsNew();
          if (shouldShowWhatsNew && context.mounted) {
            await releaseService.markVersionSeen();
            if (context.mounted) {
              await WhatsNewSheet.show(context);
            }
          }
          if (!context.mounted) return;
          final OtaUpdateService otaService = ref.read(otaUpdateServiceProvider);
          final OtaReleaseCheckResult? pendingUpdate =
              await otaService.checkForAutoUpdate();
          if (pendingUpdate == null || !context.mounted) return;
          final OtaDialogAction? action = await OtaUpdateDialog.show(
            context,
            release: pendingUpdate,
            showIgnoreOption: true,
            apkInstaller: ref.read(otaApkInstallerServiceProvider),
            onDownload: () async {
              try {
                await otaService.openReleaseUrl(
                  pendingUpdate.downloadUrl ?? pendingUpdate.releaseUrl,
                );
              } catch (_) {}
            },
          );
          if (action == OtaDialogAction.ignore && !pendingUpdate.isMandatory) {
            await otaService.setIgnoredVersion(pendingUpdate.latestVersion);
          }
        } catch (_) {
          // Abaikan bila sesi/database ditutup saat pemeriksaan latar belakang.
        }
      });
    }

    ref.listen<AsyncValue<WalletsState>>(
      walletsProvider,
      (AsyncValue<WalletsState>? previous, AsyncValue<WalletsState> next) {
        final WalletsState? state = next.valueOrNull;
        if (state != null &&
            !state.isOnboardingCompleted &&
            !_onboardingDialogOpened) {
          _onboardingDialogOpened = true;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            if (!context.mounted) return;
            await WelcomeTourSheet.show(context);
            if (!context.mounted) return;
            await OnboardingBalanceSheet.show(context);
          });
        }
      },
    );

    ref.listen<DateTime>(
      selectedPeriodProvider,
      (DateTime? previous, DateTime next) {
        if (previous != next) {
          ref.read(transactionSelectionProvider.notifier).clear();
        }
      },
    );
    ref.listen<LedgerViewSubTab>(
      selectedLedgerSubTabProvider,
      (LedgerViewSubTab? previous, LedgerViewSubTab next) {
        if (previous != next) {
          ref.read(transactionSelectionProvider.notifier).clear();
        }
      },
    );
    ref.listen<int?>(
      selectedWalletIdProvider,
      (int? previous, int? next) {
        if (previous != next) {
          ref.read(transactionSelectionProvider.notifier).clear();
        }
      },
    );
    ref.listen<DateTime>(
      selectedCalendarDayProvider,
      (DateTime? previous, DateTime next) {
        if (previous != null &&
            (previous.year != next.year ||
                previous.month != next.month ||
                previous.day != next.day)) {
          ref.read(transactionSelectionProvider.notifier).clear();
        }
      },
    );

    return PopScope(
      canPop: !_isSpeedDialOpen && !isHomeSelectionMode,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }
        if (_isSpeedDialOpen) {
          _closeSpeedDial();
        } else if (isHomeSelectionMode) {
          ref.read(transactionSelectionProvider.notifier).clear();
        }
      },
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: Scaffold(
          appBar: isHomeSelectionMode
              ? HomeSelectionAppBar(
                  selectedIds: selectedIds,
                  periodState: transactionsAsync.valueOrNull,
                )
              : AppBar(
                  titleSpacing: 10,
                  title: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: Image.asset(
                          'assets/icons/app_icon_1024.png',
                          width: 26,
                          height: 26,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l10n.appTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  actions: _selectedTabIndex == 0
                      ? const <Widget>[HomeAppBarActions()]
                      : null,
                ),
          body: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              FocusTraversalOrder(
                order: const NumericFocusOrder(1),
                child: AnimatedBuilder(
                  animation: _tabAnim,
                  builder: (BuildContext context, Widget? child) {
                    final double value = _tabAnim.value;
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(
                          _tabSlideDirection * 14 * (1 - value),
                          0,
                        ),
                        child: child,
                      ),
                    );
                  },
                  child: ExcludeSemantics(
                    excluding: _isSpeedDialOpen,
                    child: FocusScope(
                      canRequestFocus: !_isSpeedDialOpen,
                      child: IndexedStack(
                        index: _selectedTabIndex,
                        children: <Widget>[
                          _buildHomeTab(
                            context,
                            overviewAsync,
                            transactionsAsync,
                            l10n,
                          ),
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
                  ),
                ),
              ),
              if (showQuickRecordFab)
                FocusTraversalOrder(
                  order: const NumericFocusOrder(2),
                  child: QuickRecordSpeedDial(
                    isOpen: _isSpeedDialOpen,
                    onToggle: () =>
                        setState(() => _isSpeedDialOpen = !_isSpeedDialOpen),
                    onClose: _closeSpeedDial,
                    onManualTap: () => TransactionFormSheet.show(
                      context,
                      initialTrxType:
                          _selectedTabIndex == 1 ? 'RECEIVABLE_OUT' : null,
                    ),
                    onScanTap: () => TransactionFormSheet.show(
                      context,
                      initialQuickInput: TransactionQuickInputAction.receipt,
                    ),
                    onVoiceTap: () => TransactionFormSheet.show(
                      context,
                      initialQuickInput: TransactionQuickInputAction.voice,
                    ),
                  ),
                ),
            ],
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
                onDestinationSelected: (int index) {
                  final bool tabChanged = index != _selectedTabIndex;
                  if (tabChanged) {
                    ref.read(transactionSelectionProvider.notifier).clear();
                  }
                  setState(() {
                    if (tabChanged) {
                      _tabSlideDirection = index > _selectedTabIndex ? 1 : -1;
                    }
                    _selectedTabIndex = index;
                    _mountedTabs.add(index);
                    _isSpeedDialOpen = false;
                  });
                  if (tabChanged) {
                    if (MediaQuery.disableAnimationsOf(context)) {
                      _tabAnimController.value = 1.0;
                    } else {
                      _tabAnimController.forward(from: 0.0);
                    }
                  }
                },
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
      ),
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
        final double stickyHeight = StickyLedgerHeaderDelegate.computeHeight(
          context,
          showTopBorder: isBalanceCardVisible,
        );

        return RefreshIndicator(
          notificationPredicate: (ScrollNotification notification) =>
              notification.metrics.axis == Axis.vertical &&
              (notification.depth == 0 || notification.depth == 2),
          onRefresh: _refreshAllProviders,
          child: NestedScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            headerSliverBuilder:
                (BuildContext context, bool innerBoxIsScrolled) => <Widget>[
              const SliverToBoxAdapter(
                child: DueRecurringBanner(),
              ),
              SliverToBoxAdapter(
                child: AnimatedSize(
                  duration: AppMotion.durationOf(
                    context,
                    const Duration(milliseconds: 220),
                  ),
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
                  theme: Theme.of(context),
                  localeCode: context.currentLanguageCode,
                ),
              ),
            ],
            body: PeriodLedgerPager(
              onRetry: _refreshAllProviders,
            ),
          ),
        );
      },
    );
  }
}
