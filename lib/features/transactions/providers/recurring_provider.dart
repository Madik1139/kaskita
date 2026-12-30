import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/providers/ledger_overview_provider.dart';
import '../../reports/providers/report_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../data/recurring_repository.dart';
import '../models/recurring_transaction_model.dart';
import 'transaction_provider.dart';

final Provider<RecurringRepository> recurringRepositoryProvider =
    Provider<RecurringRepository>(
  (Ref ref) => RecurringRepository(DatabaseHelper.instance),
);

final AsyncNotifierProvider<RecurringTransactionsNotifier,
        List<RecurringTransactionModel>> recurringTransactionsProvider =
    AsyncNotifierProvider<RecurringTransactionsNotifier,
        List<RecurringTransactionModel>>(
  RecurringTransactionsNotifier.new,
);

class RecurringTransactionsNotifier
    extends AsyncNotifier<List<RecurringTransactionModel>> {
  @override
  Future<List<RecurringTransactionModel>> build() =>
      ref.read(recurringRepositoryProvider).getAll();

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(recurringRepositoryProvider).getAll(),
    );
  }

  Future<void> addRecurring({
    required String title,
    required String trxType,
    required int walletId,
    required int amount,
    required int dayOfMonth,
    int? categoryId,
    String? lastRecordedYm,
  }) async {
    await ref.read(recurringRepositoryProvider).create(
          title: title,
          trxType: trxType,
          walletId: walletId,
          amount: amount,
          dayOfMonth: dayOfMonth,
          categoryId: categoryId,
          lastRecordedYm: lastRecordedYm,
        );
    await refresh();
  }

  Future<void> deleteRecurring(int id) async {
    await ref.read(recurringRepositoryProvider).delete(id);
    await refresh();
  }

  Future<void> recordDueNow(RecurringTransactionModel item) async {
    await ref.read(recurringRepositoryProvider).recordDueNow(item);
    await refresh();
    await ref.read(walletsProvider.notifier).refresh();
    await ref.read(ledgerOverviewProvider.notifier).refreshOverview();
    await ref.read(transactionsProvider.notifier).refresh();
    ref.invalidate(reportsProvider);
    ref.invalidate(monthlyBudgetsProvider);
  }
}
