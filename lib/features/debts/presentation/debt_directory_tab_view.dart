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

/// Tampilan Tab 2 (Buku Hutang & Direktori Kontak):
/// Menampilkan Total Piutang vs Hutang, Indikator Rem Piutang (Lending Cap),
/// Filter Cepat, dan Daftar Kontak beserta Trust Badge otomatis.
class DebtDirectoryTabView extends ConsumerWidget {
  const DebtDirectoryTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        final List<ContactSummaryModel> filtered =
            state.filterContacts(activeFilter);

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
                    label: l10n.filterTheyOweMe,
                    filter: ContactFilterType.theyOweMe,
                    active: activeFilter,
                  ),
                  _buildFilterChip(
                    context,
                    ref,
                    label: l10n.filterIOweThem,
                    filter: ContactFilterType.iOweThem,
                    active: activeFilter,
                  ),
                  _buildFilterChip(
                    context,
                    ref,
                    label: l10n.filterOverdue,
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
