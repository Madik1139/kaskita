import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/debts/providers/debt_provider.dart';
import '../../features/reports/providers/report_provider.dart';
import '../../features/settings/providers/settings_provider.dart';
import '../../features/transactions/providers/transaction_provider.dart';
import '../../features/wallets/providers/category_provider.dart';
import '../../features/wallets/providers/wallet_provider.dart';
import '../data/ledger_overview_repository.dart';
import '../database/database_helper.dart';
import '../models/ledger_summary_model.dart';
import 'app_preferences_provider.dart';

final Provider<LedgerOverviewRepository> ledgerOverviewRepositoryProvider =
    Provider<LedgerOverviewRepository>(
  (Ref ref) => LedgerOverviewRepository(DatabaseHelper.instance),
);

final AsyncNotifierProvider<LedgerOverviewNotifier, LedgerOverviewState>
    ledgerOverviewProvider =
    AsyncNotifierProvider<LedgerOverviewNotifier, LedgerOverviewState>(
  LedgerOverviewNotifier.new,
);

class LedgerOverviewNotifier extends AsyncNotifier<LedgerOverviewState> {
  @override
  Future<LedgerOverviewState> build() async {
    final LedgerOverviewRepository repo =
        ref.watch(ledgerOverviewRepositoryProvider);
    final int? selectedWalletId = ref.watch(selectedWalletIdProvider);
    return repo.fetchOverview(selectedWalletId: selectedWalletId);
  }

  Future<void> refreshOverview() async {
    final int? selectedWalletId = ref.read(selectedWalletIdProvider);
    state = await AsyncValue.guard(() async {
      return ref
          .read(ledgerOverviewRepositoryProvider)
          .fetchOverview(selectedWalletId: selectedWalletId);
    });
  }

  Future<void> loadDemoData() async {
    state = const AsyncLoading<LedgerOverviewState>();
    state = await AsyncValue.guard(() async {
      final LedgerOverviewRepository repo =
          ref.read(ledgerOverviewRepositoryProvider);
      await repo.seedDemoData();
      ref.read(selectedWalletIdProvider.notifier).state = null;
      ref.invalidate(walletsProvider);
      ref.invalidate(categoriesProvider);
      ref.invalidate(yearlyMonthlySummariesProvider);
      ref.invalidate(transactionContactsProvider);
      ref.invalidate(periodDataProvider);
      ref.invalidate(transactionsProvider);
      ref.invalidate(debtsDirectoryProvider);
      ref.invalidate(reportsProvider);
      await ref.read(settingsProvider.notifier).refresh();
      await ref.read(notificationReminderServiceProvider).syncIfEnabled(
            languageCode: ref.read(appLocaleProvider).languageCode,
          );
      return repo.fetchOverview();
    });
  }

  Future<void> resetAllData() async {
    state = const AsyncLoading<LedgerOverviewState>();
    state = await AsyncValue.guard(() async {
      final LedgerOverviewRepository repo =
          ref.read(ledgerOverviewRepositoryProvider);
      await repo.resetAllData();
      ref.read(selectedWalletIdProvider.notifier).state = null;
      ref.invalidate(walletsProvider);
      ref.invalidate(categoriesProvider);
      ref.invalidate(yearlyMonthlySummariesProvider);
      ref.invalidate(transactionContactsProvider);
      ref.invalidate(periodDataProvider);
      ref.invalidate(transactionsProvider);
      ref.invalidate(debtsDirectoryProvider);
      return repo.fetchOverview();
    });
  }
}
