import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/providers/ledger_overview_provider.dart';
import '../../reports/providers/report_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../data/wallet_repository.dart';
import '../models/wallet_model.dart';

final Provider<WalletRepository> walletRepositoryProvider =
    Provider<WalletRepository>(
  (Ref ref) => WalletRepository(DatabaseHelper.instance),
);

/// Menyimpan filter pill dompet aktif di Beranda (`null` = Semua Dompet).
final StateProvider<int?> selectedWalletIdProvider =
    StateProvider<int?>((Ref ref) => null);

class WalletsState extends Equatable {
  const WalletsState({
    required this.wallets,
    required this.indicators,
    required this.isOnboardingCompleted,
    this.archivedWallets = const <WalletModel>[],
  });

  final List<WalletModel> wallets;
  final List<WalletModel> archivedWallets;
  final FinancialIndicatorsModel indicators;
  final bool isOnboardingCompleted;

  WalletModel? findById(int? id) {
    if (id == null) {
      return null;
    }
    for (final WalletModel w in wallets) {
      if (w.id == id) {
        return w;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[
        wallets,
        archivedWallets,
        indicators,
        isOnboardingCompleted,
      ];
}

final AsyncNotifierProvider<WalletsNotifier, WalletsState> walletsProvider =
    AsyncNotifierProvider<WalletsNotifier, WalletsState>(WalletsNotifier.new);

class WalletsNotifier extends AsyncNotifier<WalletsState> {
  @override
  Future<WalletsState> build() async {
    final int? selectedWalletId = ref.watch(selectedWalletIdProvider);
    return _fetchState(selectedWalletId);
  }

  Future<WalletsState> _fetchState(int? selectedWalletId) async {
    final WalletRepository repo = ref.read(walletRepositoryProvider);
    final List<WalletModel> allWallets = await repo.getAllWallets();
    final List<WalletModel> wallets =
        allWallets.where((WalletModel w) => !w.isArchived).toList();
    final List<WalletModel> archivedWallets =
        allWallets.where((WalletModel w) => w.isArchived).toList();
    final FinancialIndicatorsModel indicators = await repo.calculateIndicators(
      selectedWalletId: selectedWalletId,
      preloadedWallets: wallets,
    );
    final bool onboardingDone = await repo.isOnboardingPromptShown();
    return WalletsState(
      wallets: wallets,
      archivedWallets: archivedWallets,
      indicators: indicators,
      isOnboardingCompleted: onboardingDone,
    );
  }

  Future<void> refresh() async {
    final int? selectedId = ref.read(selectedWalletIdProvider);
    state = await AsyncValue.guard(() => _fetchState(selectedId));
  }

  Future<void> _syncAfterWalletMutation() async {
    await refresh();
    await ref.read(ledgerOverviewProvider.notifier).refreshOverview();
    await ref.read(transactionsProvider.notifier).refresh();
    ref.invalidate(reportsProvider);
  }

  Future<void> completeOnboarding(int initialCashBalance) async {
    final WalletRepository repo = ref.read(walletRepositoryProvider);
    await repo.completeOnboarding(initialCashBalance: initialCashBalance);
    await _syncAfterWalletMutation();
  }

  Future<void> createWallet({
    required String name,
    required String type,
    required int initialBalance,
    bool excludeFromTotal = false,
  }) async {
    final WalletRepository repo = ref.read(walletRepositoryProvider);
    await repo.createWallet(
      name: name,
      type: type,
      initialBalance: initialBalance,
      excludeFromTotal: excludeFromTotal,
    );
    await _syncAfterWalletMutation();
  }

  Future<void> updateWallet({
    required int id,
    required String name,
    required String type,
    required int currentBalance,
    bool? excludeFromTotal,
  }) async {
    final WalletRepository repo = ref.read(walletRepositoryProvider);
    await repo.updateWallet(
      id: id,
      name: name,
      type: type,
      currentBalance: currentBalance,
      excludeFromTotal: excludeFromTotal,
    );
    await _syncAfterWalletMutation();
  }

  Future<void> reconcileWalletBalance({
    required int id,
    required String name,
    required String type,
    required int targetBalance,
    required DateTime date,
    required String note,
    bool? excludeFromTotal,
  }) async {
    final WalletRepository repo = ref.read(walletRepositoryProvider);
    await repo.reconcileWalletBalance(
      id: id,
      name: name,
      type: type,
      targetBalance: targetBalance,
      date: date,
      note: note,
      excludeFromTotal: excludeFromTotal,
    );
    await _syncAfterWalletMutation();
  }

  Future<void> archiveWallet(int id) async {
    final WalletRepository repo = ref.read(walletRepositoryProvider);
    await repo.archiveWallet(id);
    if (ref.read(selectedWalletIdProvider) == id) {
      ref.read(selectedWalletIdProvider.notifier).state = null;
    }
    await _syncAfterWalletMutation();
  }

  Future<void> unarchiveWallet(int id) async {
    final WalletRepository repo = ref.read(walletRepositoryProvider);
    await repo.unarchiveWallet(id);
    await _syncAfterWalletMutation();
  }

  Future<void> transferBetweenWallets({
    required int sourceWalletId,
    required int targetWalletId,
    required int amount,
    required DateTime date,
    int adminFee = 0,
    String? adminFeeNote,
    String? note,
  }) async {
    final WalletRepository repo = ref.read(walletRepositoryProvider);
    await repo.transferBetweenWallets(
      sourceWalletId: sourceWalletId,
      targetWalletId: targetWalletId,
      amount: amount,
      date: date,
      adminFee: adminFee,
      adminFeeNote: adminFeeNote,
      note: note,
    );
    await _syncAfterWalletMutation();
    syncSelectedPeriodToDate(ref, date);
  }
}

