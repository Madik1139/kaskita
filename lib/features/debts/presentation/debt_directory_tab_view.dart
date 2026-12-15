import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_motion.dart';
import '../../../core/utils/localization_helper.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/tactile_card.dart';
import '../../../core/widgets/tactile_filter_chip.dart';
import '../../../l10n/app_localizations.dart';
import '../models/debt_models.dart';
import '../providers/debt_provider.dart';
import 'contact_detail_screen.dart';
import 'widgets/contact_and_cap_sheets.dart';
import 'widgets/debt_directory_widgets.dart';

enum _ContactSortMode { balanceDesc, dueDateAsc, nameAsc }

/// Tampilan Tab 2 (Buku Hutang & Direktori Kontak):
/// Menampilkan Total Piutang vs Hutang, Indikator Rem Piutang (Lending Cap),
/// Pencarian, Urutkan, Filter Cepat, dan Daftar Kontak beserta Trust Badge otomatis.
class DebtDirectoryTabView extends ConsumerStatefulWidget {
  const DebtDirectoryTabView({super.key});

  @override
  ConsumerState<DebtDirectoryTabView> createState() =>
      _DebtDirectoryTabViewState();
}

class _DebtDirectoryTabViewState extends ConsumerState<DebtDirectoryTabView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  _ContactSortMode _sortMode = _ContactSortMode.balanceDesc;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ContactSummaryModel> _applySearchAndSort(
    List<ContactSummaryModel> items,
  ) {
    final String q = _searchQuery.trim().toLowerCase();
    final List<ContactSummaryModel> list = q.isEmpty
        ? List<ContactSummaryModel>.from(items)
        : items
            .where(
              (ContactSummaryModel c) =>
                  c.name.toLowerCase().contains(q) ||
                  c.phoneNote.toLowerCase().contains(q),
            )
            .toList();
    switch (_sortMode) {
      case _ContactSortMode.balanceDesc:
        list.sort((ContactSummaryModel a, ContactSummaryModel b) {
          final int cmp = b.netBalance.abs().compareTo(a.netBalance.abs());
          return cmp != 0
              ? cmp
              : a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
      case _ContactSortMode.dueDateAsc:
        list.sort((ContactSummaryModel a, ContactSummaryModel b) {
          final String aDue = a.earliestDueDate ?? '9999-12-31';
          final String bDue = b.earliestDueDate ?? '9999-12-31';
          final int cmp = aDue.compareTo(bDue);
          return cmp != 0
              ? cmp
              : b.netBalance.abs().compareTo(a.netBalance.abs());
        });
      case _ContactSortMode.nameAsc:
        list.sort(
          (ContactSummaryModel a, ContactSummaryModel b) =>
              a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<DebtsDirectoryState> dirAsync =
        ref.watch(debtsDirectoryProvider);
    final ContactFilterType activeFilter =
        ref.watch(selectedContactFilterProvider);

    return dirAsync.when(
      loading: () => Center(
        child: CircularProgressIndicator(
          semanticsLabel: l10n.loadingDataSemantics,
        ),
      ),
      error: (Object err, StackTrace _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: EmptyStateView(
            icon: LucideIcons.triangleAlert,
            title: l10n.errUnexpectedUiTitle,
            subtitle: AppException.resolveError(err, l10n),
            actionLabel: l10n.tryAgainBtn,
            onActionTap: () =>
                ref.read(debtsDirectoryProvider.notifier).refresh(),
          ),
        ),
      ),
      data: (DebtsDirectoryState state) {
        final List<ContactSummaryModel> filtered = _applySearchAndSort(
          state.filterContacts(activeFilter),
        );
        final int theyOweCount =
            state.filterContacts(ContactFilterType.theyOweMe).length;
        final int iOweCount =
            state.filterContacts(ContactFilterType.iOweThem).length;
        final int overdueCount =
            state.filterContacts(ContactFilterType.overdue).length;

        return RefreshIndicator(
          onRefresh: () => ref.read(debtsDirectoryProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: <Widget>[
              DebtOverviewHeaderCard(state: state, l10n: l10n),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.contactListHeader(filtered.length),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<_ContactSortMode>(
                    tooltip: l10n.sortContactsTooltip,
                    initialValue: _sortMode,
                    onSelected: (_ContactSortMode mode) =>
                        setState(() => _sortMode = mode),
                    itemBuilder: (BuildContext ctx) =>
                        <PopupMenuEntry<_ContactSortMode>>[
                      PopupMenuItem<_ContactSortMode>(
                        value: _ContactSortMode.balanceDesc,
                        child: Text(l10n.sortByBalanceLabel),
                      ),
                      PopupMenuItem<_ContactSortMode>(
                        value: _ContactSortMode.dueDateAsc,
                        child: Text(l10n.sortByDueDateLabel),
                      ),
                      PopupMenuItem<_ContactSortMode>(
                        value: _ContactSortMode.nameAsc,
                        child: Text(l10n.sortByNameLabel),
                      ),
                    ],
                    icon: Icon(
                      LucideIcons.arrowUpDown,
                      size: 18,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => ContactFormSheet.show(context),
                    icon: const Icon(LucideIcons.userPlus, size: 15),
                    label: Text(l10n.addContactBtn),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      side: BorderSide(color: AppColors.accent(context)),
                      foregroundColor: AppColors.accent(context),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
              if (state.contacts.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                TextField(
                  key: const Key('debt_contact_search_input'),
                  controller: _searchController,
                  onChanged: (String val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.searchContactsHint,
                    prefixIcon: const Icon(LucideIcons.search, size: 16),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: l10n.reset,
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(LucideIcons.x, size: 16),
                          )
                        : null,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  _buildFilterChip(
                    context,
                    ref,
                    label: l10n.filterAllContacts,
                    filter: ContactFilterType.all,
                    active: activeFilter,
                  ),
                  _buildFilterChip(
                    context,
                    ref,
                    label: theyOweCount > 0
                        ? '${l10n.filterTheyOweMe} ($theyOweCount)'
                        : l10n.filterTheyOweMe,
                    filter: ContactFilterType.theyOweMe,
                    active: activeFilter,
                  ),
                  _buildFilterChip(
                    context,
                    ref,
                    label: iOweCount > 0
                        ? '${l10n.filterIOweThem} ($iOweCount)'
                        : l10n.filterIOweThem,
                    filter: ContactFilterType.iOweThem,
                    active: activeFilter,
                  ),
                  _buildFilterChip(
                    context,
                    ref,
                    label: overdueCount > 0
                        ? '${l10n.filterOverdue} ($overdueCount)'
                        : l10n.filterOverdue,
                    filter: ContactFilterType.overdue,
                    active: activeFilter,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                EmptyStateView(
                  icon: LucideIcons.bookUser,
                  title: state.contacts.isEmpty
                      ? l10n.emptyContactsTitle
                      : l10n.emptyFilteredContactsTitle,
                  subtitle: state.contacts.isEmpty
                      ? l10n.emptyContactsSubtitle
                      : l10n.emptyFilteredContactsSubtitle,
                  actionLabel: state.contacts.isEmpty
                      ? l10n.addContactBtn
                      : l10n.filterAllContacts,
                  onActionTap: state.contacts.isEmpty
                      ? () => ContactFormSheet.show(context)
                      : () => ref
                          .read(selectedContactFilterProvider.notifier)
                          .state = ContactFilterType.all,
                )
              else
                TactileCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: <Widget>[
                      for (int i = 0; i < filtered.length; i++) ...<Widget>[
                        if (i > 0) const Divider(),
                        ContactDirectoryRow(
                          contact: filtered[i],
                          l10n: l10n,
                          onTap: () {
                            AppMotion.pushPage<void>(
                              context,
                              builder: (_) => ContactDetailScreen(
                                contactId: filtered[i].id,
                              ),
                            );
                          },
                          onEdit: () => ContactFormSheet.show(
                            context,
                            editingContact: filtered[i],
                          ),
                          onDelete: () => ContactActionsHelper.confirmAndDelete(
                            context: context,
                            ref: ref,
                            contact: filtered[i],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(
    BuildContext context,
    WidgetRef ref, {
    required String label,
    required ContactFilterType filter,
    required ContactFilterType active,
  }) {
    return TactileFilterChip(
      label: label,
      selected: filter == active,
      onTap: () =>
          ref.read(selectedContactFilterProvider.notifier).state = filter,
    );
  }
}
