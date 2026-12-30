import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_motion.dart';
import '../../../core/utils/localization_helper.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/tabular_currency_text.dart';
import '../../../core/widgets/tactile_card.dart';
import '../../../core/widgets/tactile_filter_chip.dart';
import '../../../l10n/app_localizations.dart';
import '../../wallets/models/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../data/transaction_query_repository.dart';
import '../models/tag_model.dart';
import '../models/transaction_model.dart';
import '../providers/tag_provider.dart';
import '../providers/transaction_provider.dart';
import 'widgets/daily_transaction_group_card.dart';

/// Halaman Pencarian Global & Filter Multi-Kriteria Transaksi lintas periode.
class TransactionSearchScreen extends ConsumerStatefulWidget {
  const TransactionSearchScreen({super.key});

  static Future<void> show(BuildContext context) => AppMotion.pushPage<void>(
        context,
        builder: (_) => const TransactionSearchScreen(),
      );

  @override
  ConsumerState<TransactionSearchScreen> createState() =>
      _TransactionSearchScreenState();
}

class _TransactionSearchScreenState
    extends ConsumerState<TransactionSearchScreen> {
  final TextEditingController _queryController = TextEditingController();
  Timer? _debounce;
  String? _trxTypeFilter;
  int? _walletId;
  int? _tagId;
  bool _isLoading = true;
  List<TransactionItemModel> _results = const <TransactionItemModel>[];

  @override
  void initState() {
    super.initState();
    _runSearch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), _runSearch);
  }

  Future<void> _runSearch() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final List<TransactionItemModel> items =
          await ref.read(transactionQueryRepositoryProvider).searchTransactions(
                query: _queryController.text,
                trxTypeFilter: _trxTypeFilter,
                walletId: _walletId,
                tagId: _tagId,
              );
      if (mounted) {
        setState(() {
          _results = items;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _resetFilters() {
    _queryController.clear();
    setState(() {
      _trxTypeFilter = null;
      _walletId = null;
      _tagId = null;
    });
    _runSearch();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<WalletModel> wallets =
        ref.watch(walletsProvider).valueOrNull?.wallets ?? const <WalletModel>[];
    final List<TagModel> tags =
        ref.watch(tagsProvider).valueOrNull ?? const <TagModel>[];
    ref.listen<AsyncValue<TransactionsPeriodState>>(
      transactionsProvider,
      (_, AsyncValue<TransactionsPeriodState> next) {
        if (next.hasValue) {
          _runSearch();
        }
      },
    );

    final List<DailyTransactionGroupModel> groups =
        TransactionQueryRepository.groupTransactionsByDay(_results);
    int totalIncome = 0;
    int totalPureExpense = 0;
    for (final TransactionItemModel item in _results) {
      if (item.trxType == 'INCOME') {
        totalIncome += item.pureConsumptionAmount;
      } else if (item.trxType == 'EXPENSE') {
        totalPureExpense += item.pureConsumptionAmount;
      }
    }
    final bool hasFilters = _queryController.text.trim().isNotEmpty ||
        _trxTypeFilter != null ||
        _walletId != null ||
        _tagId != null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          key: const Key('global_search_input'),
          controller: _queryController,
          autofocus: true,
          onChanged: _onQueryChanged,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _runSearch(),
          decoration: InputDecoration(
            hintText: l10n.searchTransactionsHint,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
        actions: <Widget>[
          if (hasFilters)
            IconButton(
              tooltip: l10n.reset,
              onPressed: _resetFilters,
              icon: const Icon(LucideIcons.x, size: 18),
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Container(
            color: AppColors.surface(context),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      _buildTypeChip(null, l10n.filterAllContacts),
                      const SizedBox(width: 6),
                      _buildTypeChip('EXPENSE', l10n.modeExpense),
                      const SizedBox(width: 6),
                      _buildTypeChip('INCOME', l10n.modeIncome),
                      const SizedBox(width: 6),
                      _buildTypeChip('SPLIT', l10n.searchFilterSplit),
                      const SizedBox(width: 6),
                      _buildTypeChip('RECEIVABLE_OUT', l10n.modeReceivable),
                      const SizedBox(width: 6),
                      _buildTypeChip('DEBT_IN', l10n.modePayable),
                      const SizedBox(width: 6),
                      _buildTypeChip('TRANSFER', l10n.modeTransfer),
                    ],
                  ),
                ),
                if (wallets.length > 1) ...<Widget>[
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        TactileFilterChip(
                          label: l10n.allWallets,
                          selected: _walletId == null,
                          onTap: () {
                            setState(() => _walletId = null);
                            _runSearch();
                          },
                        ),
                        ...wallets.map((WalletModel w) {
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: TactileFilterChip(
                              label: LocalizationHelper.localizeWalletName(
                                w.name,
                                l10n,
                              ),
                              selected: _walletId == w.id,
                              onTap: () {
                                setState(() => _walletId = w.id);
                                _runSearch();
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
                if (tags.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        TactileFilterChip(
                          key: const Key('search_tag_all_chip'),
                          label: l10n.allTagsFilterChip,
                          selected: _tagId == null,
                          onTap: () {
                            setState(() => _tagId = null);
                            _runSearch();
                          },
                        ),
                        ...tags.map((TagModel tag) {
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: TactileFilterChip(
                              key: Key('search_tag_chip_${tag.id}'),
                              label: '#${tag.name}',
                              selected: _tagId == tag.id,
                              onTap: () {
                                setState(() => _tagId = tag.id);
                                _runSearch();
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          if (!_isLoading && _results.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: TactileCard(
                backgroundColor: AppColors.surfaceSecondary(context),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: <Widget>[
                    Text(
                      l10n.searchResultsCount(_results.length),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary(context),
                          ),
                    ),
                    const Spacer(),
                    if (totalIncome > 0) ...<Widget>[
                      TabularCurrencyText(
                        amount: totalIncome,
                        fontSize: 12,
                        semanticType: CurrencySemanticType.positive,
                        showPlusSign: true,
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (totalPureExpense > 0)
                      TabularCurrencyText(
                        amount: -totalPureExpense,
                        fontSize: 12,
                        semanticType: CurrencySemanticType.negative,
                      ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: l10n.loadingDataSemantics,
                    ),
                  )
                : groups.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: EmptyStateView(
                            icon: LucideIcons.searchX,
                            title: l10n.searchEmptyTitle,
                            subtitle: l10n.searchEmptySubtitle,
                            actionLabel: hasFilters ? l10n.reset : null,
                            onActionTap: hasFilters ? _resetFilters : null,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: groups.length,
                        itemBuilder: (BuildContext context, int index) {
                          return DailyTransactionGroupCard(
                            group: groups[index],
                            useWalletFilterOverride: true,
                            walletFilterOverride: _walletId,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChip(String? type, String label) {
    return TactileFilterChip(
      label: label,
      selected: _trxTypeFilter == type,
      onTap: () {
        setState(() => _trxTypeFilter = type);
        _runSearch();
      },
    );
  }
}
