import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/providers/app_preferences_provider.dart';
import '../../../core/providers/ledger_overview_provider.dart';
import '../../debts/providers/debt_provider.dart';
import '../../settings/data/notification_reminder_service.dart';
import '../../settings/providers/settings_provider.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../data/receipt_storage_service.dart';
import '../data/transaction_query_repository.dart';
import '../data/transaction_repository.dart';
import '../models/transaction_model.dart';

enum LedgerViewSubTab {
  daily,
  calendar,
  monthly,
}

final Provider<ReceiptStorageService> receiptStorageServiceProvider =
    Provider<ReceiptStorageService>(
  (Ref ref) => const ReceiptStorageService(),
);

final Provider<TransactionRepository> transactionRepositoryProvider =
    Provider<TransactionRepository>(
  (Ref ref) => TransactionRepository(
    DatabaseHelper.instance,
    receiptStorage: ref.read(receiptStorageServiceProvider),
  ),
);

final Provider<TransactionQueryRepository> transactionQueryRepositoryProvider =
    Provider<TransactionQueryRepository>(
  (Ref ref) => TransactionQueryRepository(DatabaseHelper.instance),
);

typedef NoteSuggestionQuery = ({String trxType, int? categoryId});

final AutoDisposeFutureProviderFamily<List<String>, NoteSuggestionQuery>
    transactionNoteSuggestionsProvider =
    FutureProvider.autoDispose.family<List<String>, NoteSuggestionQuery>(
  (Ref ref, NoteSuggestionQuery query) async {
    ref.watch(transactionsProvider);
    return ref.read(transactionQueryRepositoryProvider).getNoteSuggestions(
          trxType: query.trxType,
          categoryId: query.categoryId,
        );
  },
);

final StateProvider<DateTime> selectedPeriodProvider = StateProvider<DateTime>(
  (Ref ref) {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  },
);

final StateProvider<DateTime> selectedCalendarDayProvider =
    StateProvider<DateTime>((Ref ref) => DateTime.now());

final StateProvider<LedgerViewSubTab> selectedLedgerSubTabProvider =
    StateProvider<LedgerViewSubTab>((Ref ref) => LedgerViewSubTab.daily);

/// Arah animasi transisi periode (+1 = maju/geser kiri, -1 = mundur/geser kanan).
final StateProvider<int> periodSlideDirectionProvider =
    StateProvider<int>((Ref ref) => 1);

/// Menggeser periode aktif sebanyak [delta] bulan (atau tahun pada sub-tab Bulanan)
/// sekaligus menyinkronkan arah transisi animasi dan tanggal kalender terpilih.
void shiftSelectedPeriod(WidgetRef ref, int delta) {
  if (delta == 0) {
    return;
  }
  final LedgerViewSubTab subTab = ref.read(selectedLedgerSubTabProvider);
  final DateTime current = ref.read(selectedPeriodProvider);
  final DateTime next = subTab == LedgerViewSubTab.monthly
      ? DateTime(current.year + delta, current.month, 1)
      : DateTime(current.year, current.month + delta, 1);
  ref.read(periodSlideDirectionProvider.notifier).state = delta > 0 ? 1 : -1;
  ref.read(selectedPeriodProvider.notifier).state = next;
  ref.read(selectedCalendarDayProvider.notifier).state = next;
}

/// Melompat kembali ke bulan/tahun berjalan jika sedang melihat periode lain.
void jumpToCurrentPeriod(WidgetRef ref) {
  final DateTime now = DateTime.now();
  final DateTime target = DateTime(now.year, now.month, 1);
  final DateTime current = ref.read(selectedPeriodProvider);
  if (current.year == target.year && current.month == target.month) {
    return;
  }
  ref.read(periodSlideDirectionProvider.notifier).state =
      target.isAfter(current) ? 1 : -1;
  ref.read(selectedPeriodProvider.notifier).state = target;
  ref.read(selectedCalendarDayProvider.notifier).state =
      DateTime(now.year, now.month, now.day);
}

/// Menyelaraskan periode Beranda (bulan & tanggal kalender terpilih) ke [date]
/// setelah transaksi disimpan atau diperbarui agar catatan langsung terlihat.
void syncSelectedPeriodToDate(Ref ref, DateTime date) {
  final DateTime currentPeriod = ref.read(selectedPeriodProvider);
  final StateController<DateTime> dayCtrl =
      ref.read(selectedCalendarDayProvider.notifier);
  final StateController<int> dirCtrl =
      ref.read(periodSlideDirectionProvider.notifier);
  final StateController<DateTime> periodCtrl =
      ref.read(selectedPeriodProvider.notifier);
  _applySyncedPeriod(
    date: date,
    currentPeriod: currentPeriod,
    dayCtrl: dayCtrl,
    dirCtrl: dirCtrl,
    periodCtrl: periodCtrl,
  );
}

void _applySyncedPeriod({
  required DateTime date,
  required DateTime currentPeriod,
  required StateController<DateTime> dayCtrl,
  required StateController<int> dirCtrl,
  required StateController<DateTime> periodCtrl,
}) {
  final DateTime targetPeriod = DateTime(date.year, date.month, 1);
  dayCtrl.state = DateTime(date.year, date.month, date.day);
  if (currentPeriod.year == targetPeriod.year &&
      currentPeriod.month == targetPeriod.month) {
    return;
  }
  dirCtrl.state = targetPeriod.isAfter(currentPeriod) ? 1 : -1;
  periodCtrl.state = targetPeriod;
}

class TransactionsPeriodState extends Equatable {
  const TransactionsPeriodState({
    required this.activePeriod,
    required this.monthTransactions,
    required this.dailyGroups,
    required this.yearlySummaries,
    required this.contacts,
    required this.monthTotalIncome,
    required this.monthTotalPureExpense,
  });

  final DateTime activePeriod;
  final List<TransactionItemModel> monthTransactions;
  final List<DailyTransactionGroupModel> dailyGroups;
  final List<MonthlySummaryModel> yearlySummaries;
  final List<ContactOptionModel> contacts;
  final int monthTotalIncome;
  final int monthTotalPureExpense;

  int get monthNetDifference => monthTotalIncome - monthTotalPureExpense;

  DailyTransactionGroupModel? groupForDate(DateTime date) {
    final String iso =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    for (final DailyTransactionGroupModel g in dailyGroups) {
      if (g.isoDate == iso ||
          (g.date.year == date.year &&
              g.date.month == date.month &&
              g.date.day == date.day)) {
        return g;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[
        activePeriod,
        monthTransactions,
        dailyGroups,
        yearlySummaries,
        contacts,
        monthTotalIncome,
        monthTotalPureExpense,
      ];
}

typedef YearlySummaryQuery = ({int year, int? walletId});
typedef PeriodQuery = ({int year, int month, int? walletId});

final FutureProviderFamily<List<MonthlySummaryModel>, YearlySummaryQuery>
    yearlyMonthlySummariesProvider =
    FutureProvider.family<List<MonthlySummaryModel>, YearlySummaryQuery>(
  (Ref ref, YearlySummaryQuery query) {
    return ref
        .read(transactionQueryRepositoryProvider)
        .getYearlyMonthlySummaries(
          year: query.year,
          selectedWalletId: query.walletId,
        );
  },
);

final FutureProvider<List<ContactOptionModel>> transactionContactsProvider =
    FutureProvider<List<ContactOptionModel>>(
  (Ref ref) => ref.read(transactionRepositoryProvider).getContacts(),
);

Future<TransactionsPeriodState> _loadTransactionsPeriodState({
  required TransactionQueryRepository queryRepo,
  required TransactionRepository trxRepo,
  required DateTime period,
  required int? selectedWalletId,
  int monthlyStartDay = 1,
  List<MonthlySummaryModel>? yearlySummaries,
  List<ContactOptionModel>? contacts,
}) async {
  final List<TransactionItemModel> monthItems =
      await queryRepo.getTransactionsByMonth(
    year: period.year,
    month: period.month,
    selectedWalletId: selectedWalletId,
    monthlyStartDay: monthlyStartDay,
  );
  final List<DailyTransactionGroupModel> dailyGroups =
      TransactionQueryRepository.groupTransactionsByDay(monthItems);
  final List<MonthlySummaryModel> resolvedYearlySummaries = yearlySummaries ??
      await queryRepo.getYearlyMonthlySummaries(
        year: period.year,
        selectedWalletId: selectedWalletId,
      );
  final List<ContactOptionModel> resolvedContacts =
      contacts ?? await trxRepo.getContacts();

  int totalIncome = 0;
  int totalPureExpense = 0;
  for (final TransactionItemModel item in monthItems) {
    if (item.trxType == 'INCOME') {
      totalIncome += item.pureConsumptionAmount;
    } else if (item.trxType == 'EXPENSE') {
      totalPureExpense += item.pureConsumptionAmount;
    }
  }

  return TransactionsPeriodState(
    activePeriod: period,
    monthTransactions: monthItems,
    dailyGroups: dailyGroups,
    yearlySummaries: resolvedYearlySummaries,
    contacts: resolvedContacts,
    monthTotalIncome: totalIncome,
    monthTotalPureExpense: totalPureExpense,
  );
}

final FutureProviderFamily<TransactionsPeriodState, PeriodQuery>
    periodDataProvider =
    FutureProvider.family<TransactionsPeriodState, PeriodQuery>(
  (Ref ref, PeriodQuery query) async {
    final DateTime period = DateTime(query.year, query.month, 1);
    final int monthlyStartDay = ref.watch(monthlyStartDayProvider);
    final List<MonthlySummaryModel> yearlySummaries = await ref.watch(
      yearlyMonthlySummariesProvider(
        (year: query.year, walletId: query.walletId),
      ).future,
    );
    final List<ContactOptionModel> contacts =
        await ref.watch(transactionContactsProvider.future);
    return _loadTransactionsPeriodState(
      queryRepo: ref.read(transactionQueryRepositoryProvider),
      trxRepo: ref.read(transactionRepositoryProvider),
      period: period,
      selectedWalletId: query.walletId,
      monthlyStartDay: monthlyStartDay,
      yearlySummaries: yearlySummaries,
      contacts: contacts,
    );
  },
);

final AsyncNotifierProvider<TransactionsNotifier, TransactionsPeriodState>
    transactionsProvider =
    AsyncNotifierProvider<TransactionsNotifier, TransactionsPeriodState>(
  TransactionsNotifier.new,
);

class TransactionsNotifier extends AsyncNotifier<TransactionsPeriodState> {
  @override
  Future<TransactionsPeriodState> build() async {
    final DateTime period = ref.watch(selectedPeriodProvider);
    final int? selectedWalletId = ref.watch(selectedWalletIdProvider);
    return ref.watch(
      periodDataProvider(
        (year: period.year, month: period.month, walletId: selectedWalletId),
      ).future,
    );
  }

  Future<void> refresh() async {
    final DateTime period = ref.read(selectedPeriodProvider);
    final int? walletId = ref.read(selectedWalletIdProvider);
    final int monthlyStartDay = ref.read(monthlyStartDayProvider);
    final TransactionQueryRepository queryRepo =
        ref.read(transactionQueryRepositoryProvider);
    final TransactionRepository trxRepo =
        ref.read(transactionRepositoryProvider);
    ref.invalidate(yearlyMonthlySummariesProvider);
    ref.invalidate(transactionContactsProvider);
    ref.invalidate(periodDataProvider);
    state = await AsyncValue.guard(
      () => _loadTransactionsPeriodState(
        queryRepo: queryRepo,
        trxRepo: trxRepo,
        period: period,
        selectedWalletId: walletId,
        monthlyStartDay: monthlyStartDay,
      ),
    );
  }

  Future<void> _syncAllLedgers({DateTime? syncPeriodDate}) async {
    final WalletsNotifier walletsNotifier = ref.read(walletsProvider.notifier);
    final DebtsDirectoryNotifier debtsNotifier =
        ref.read(debtsDirectoryProvider.notifier);
    final LedgerOverviewNotifier overviewNotifier =
        ref.read(ledgerOverviewProvider.notifier);
    final NotificationReminderService reminderService =
        ref.read(notificationReminderServiceProvider);
    final String langCode = ref.read(appLocaleProvider).languageCode;
    final DateTime currentPeriod = ref.read(selectedPeriodProvider);
    final StateController<DateTime> dayCtrl =
        ref.read(selectedCalendarDayProvider.notifier);
    final StateController<int> dirCtrl =
        ref.read(periodSlideDirectionProvider.notifier);
    final StateController<DateTime> periodCtrl =
        ref.read(selectedPeriodProvider.notifier);

    await refresh();
    await walletsNotifier.refresh();
    await debtsNotifier.refresh();
    await overviewNotifier.refreshOverview();
    try {
      await reminderService.syncIfEnabled(languageCode: langCode);
    } catch (_) {}
    if (syncPeriodDate != null) {
      _applySyncedPeriod(
        date: syncPeriodDate,
        currentPeriod: currentPeriod,
        dayCtrl: dayCtrl,
        dirCtrl: dirCtrl,
        periodCtrl: periodCtrl,
      );
    }
  }

  Future<void> recordTransaction({
    required String trxType,
    required int walletId,
    required int totalWalletAmount,
    required DateTime trxDate,
    bool includeTime = true,
    int? categoryId,
    String? note,
    String? description,
    String? receiptImagePath,
    bool isSplitTalangan = false,
    int friendShareAmount = 0,
    List<SplitShareItemModel> splitShares = const <SplitShareItemModel>[],
    int? contactId,
    String? newContactName,
    DateTime? dueDate,
    List<int> tagIds = const <int>[],
  }) async {
    await ref.read(transactionRepositoryProvider).recordTransaction(
          trxType: trxType,
          walletId: walletId,
          totalWalletAmount: totalWalletAmount,
          trxDate: trxDate,
          includeTime: includeTime,
          categoryId: categoryId,
          note: note,
          description: description,
          receiptImagePath: receiptImagePath,
          isSplitTalangan: isSplitTalangan,
          friendShareAmount: friendShareAmount,
          splitShares: splitShares,
          contactId: contactId,
          newContactName: newContactName,
          dueDate: dueDate,
          tagIds: tagIds,
        );
    await _syncAllLedgers(syncPeriodDate: trxDate);
  }

  Future<void> updateTransaction({
    required int transactionId,
    String? trxType,
    required int walletId,
    required int totalWalletAmount,
    required DateTime trxDate,
    bool includeTime = true,
    int? categoryId,
    String? note,
    String? description,
    String? receiptImagePath,
    bool keepExistingReceipt = true,
    bool isSplitTalangan = false,
    int friendShareAmount = 0,
    List<SplitShareItemModel> splitShares = const <SplitShareItemModel>[],
    int? contactId,
    String? newContactName,
    DateTime? dueDate,
    List<int>? tagIds,
  }) async {
    await ref.read(transactionRepositoryProvider).updateTransaction(
          transactionId: transactionId,
          trxType: trxType,
          walletId: walletId,
          totalWalletAmount: totalWalletAmount,
          trxDate: trxDate,
          includeTime: includeTime,
          categoryId: categoryId,
          note: note,
          description: description,
          receiptImagePath: receiptImagePath,
          keepExistingReceipt: keepExistingReceipt,
          isSplitTalangan: isSplitTalangan,
          friendShareAmount: friendShareAmount,
          splitShares: splitShares,
          contactId: contactId,
          newContactName: newContactName,
          dueDate: dueDate,
          tagIds: tagIds,
        );
    await _syncAllLedgers(syncPeriodDate: trxDate);
  }

  Future<void> deleteTransaction(int transactionId) async {
    await ref
        .read(transactionRepositoryProvider)
        .deleteTransaction(transactionId);
    await _syncAllLedgers();
  }

  Future<void> bulkDeleteTransactions(List<int> transactionIds) async {
    await ref
        .read(transactionRepositoryProvider)
        .bulkDeleteTransactions(transactionIds);
    await _syncAllLedgers();
  }

  Future<void> bulkUpdateTransactions({
    required List<int> transactionIds,
    DateTime? newDate,
    int? newWalletId,
    int? newCategoryId,
  }) async {
    await ref.read(transactionRepositoryProvider).bulkUpdateTransactions(
          transactionIds: transactionIds,
          newDate: newDate,
          newWalletId: newWalletId,
          newCategoryId: newCategoryId,
        );
    await _syncAllLedgers(syncPeriodDate: newDate);
  }
}

