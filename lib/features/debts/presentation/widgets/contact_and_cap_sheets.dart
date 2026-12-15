import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/custom_numpad.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/debt_models.dart';
import '../../providers/debt_provider.dart';

/// Modal Bottom Sheet untuk menambah atau mengubah Kontak Teman.
class ContactFormSheet extends ConsumerStatefulWidget {
  const ContactFormSheet({
    this.editingContact,
    super.key,
  });

  final ContactSummaryModel? editingContact;

  static Future<ContactSummaryModel?> show(
    BuildContext context, {
    ContactSummaryModel? editingContact,
  }) {
    return AppMotion.showSmoothBottomSheet<ContactSummaryModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ContactFormSheet(editingContact: editingContact),
    );
  }

  @override
  ConsumerState<ContactFormSheet> createState() => _ContactFormSheetState();
}

class _ContactFormSheetState extends ConsumerState<ContactFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneNoteController;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.editingContact?.name ?? '',
    );
    _phoneNoteController = TextEditingController(
      text: widget.editingContact?.phoneNote ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneNoteController.dispose();
    super.dispose();
  }

  Future<void> _saveContact() async {
    if (_isSaving) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final ContactSummaryModel? editing = widget.editingContact;
    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    try {
      ContactSummaryModel? createdContact;
      if (editing == null) {
        createdContact =
            await ref.read(debtsDirectoryProvider.notifier).createContact(
                  name: _nameController.text,
                  phoneNote: _phoneNoteController.text,
                );
      } else {
        await ref.read(debtsDirectoryProvider.notifier).updateContact(
              id: editing.id,
              name: _nameController.text,
              phoneNote: _phoneNoteController.text,
            );
      }
      if (mounted) {
        Navigator.of(context).pop(createdContact);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              editing == null ? l10n.contactSavedMsg : l10n.contactUpdatedMsg,
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorText = AppException.resolveError(error, l10n));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool isEditing = widget.editingContact != null;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  isEditing ? l10n.editContactTitle : l10n.addContactTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(LucideIcons.x, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            autofocus: true,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.selectContactLabel,
              hintText: l10n.contactNameHint,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneNoteController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _saveContact(),
            decoration: InputDecoration(
              labelText: l10n.contactPhoneNoteLabel,
              hintText: l10n.contactPhoneNoteHint,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
          if (_errorText != null) ...<Widget>[
            const SizedBox(height: 10),
            Semantics(
              container: true,
              liveRegion: true,
              child: TactileCard(
                backgroundColor: AppColors.negativeBg(context),
                borderColor: AppColors.negative(context),
                padding: const EdgeInsets.all(10),
                child: Text(
                  _errorText!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.negative(context),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _isSaving ? null : _saveContact,
            icon: Icon(
              isEditing ? LucideIcons.check : LucideIcons.userPlus,
              size: 16,
            ),
            label: Text(l10n.save),
          ),
        ],
      ),
      ),
    );
  }
}

/// Helper bersama untuk dialog konfirmasi & eksekusi hapus kontak.
class ContactActionsHelper {
  const ContactActionsHelper._();

  static Future<void> confirmAndDelete({
    required BuildContext context,
    required WidgetRef ref,
    required ContactSummaryModel contact,
    VoidCallback? onBeforeDelete,
    VoidCallback? onAfterDelete,
    VoidCallback? onDeleteFailed,
  }) async {
    final AppLocalizations l10n = context.l10n;
    final bool hasActiveDebts =
        contact.openDebtsCount > 0 || contact.netBalance != 0;
    final bool hasHistoricalDebts = contact.totalDebtsCount > 0;

    if (hasActiveDebts || hasHistoricalDebts) {
      await AppMotion.showSmoothDialog<void>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: Text(l10n.deleteContactBlockedTitle),
          content: Text(
            hasActiveDebts
                ? l10n.deleteContactBlockedSubtitle(contact.name)
                : l10n.deleteContactHasHistorySubtitle(contact.name),
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.close),
            ),
          ],
        ),
      );
      return;
    }

    final bool? confirmed = await AppMotion.showSmoothDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.deleteContactConfirmTitle),
        content: Text(l10n.deleteContactConfirmSubtitle(contact.name)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.negative(ctx),
              foregroundColor: AppColors.onNegative(ctx),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    onBeforeDelete?.call();
    try {
      await ref.read(debtsDirectoryProvider.notifier).deleteContact(contact.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.contactDeletedMsg)),
        );
        onAfterDelete?.call();
      }
    } catch (error) {
      onDeleteFailed?.call();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.resolveError(error, l10n))),
        );
      }
    }
  }
}

/// Modal Bottom Sheet untuk mengatur Batas Rem Piutang (Lending Cap).
class LendingCapSheet extends ConsumerStatefulWidget {
  const LendingCapSheet({
    required this.initialLimit,
    super.key,
  });

  final int initialLimit;

  static Future<void> show(
    BuildContext context, {
    required int initialLimit,
  }) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => LendingCapSheet(initialLimit: initialLimit),
    );
  }

  @override
  ConsumerState<LendingCapSheet> createState() => _LendingCapSheetState();
}

class _LendingCapSheetState extends ConsumerState<LendingCapSheet> {
  late int _limitAmount;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _limitAmount = widget.initialLimit;
  }

  Future<void> _saveLimit() async {
    if (_isSaving) {
      return;
    }
    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    final AppLocalizations l10n = context.l10n;
    try {
      await ref
          .read(debtsDirectoryProvider.notifier)
          .updateLendingCapLimit(_limitAmount);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorText = AppException.resolveError(error, l10n));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.editLendingCapTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(LucideIcons.x, size: 18),
              ),
            ],
          ),
          Text(
            l10n.editLendingCapSubtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TactileCard(
            backgroundColor: AppColors.surfaceSecondary(context),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  l10n.lendingCapBarTitle.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: TabularCurrencyText(
                    amount: _limitAmount,
                    fontSize: 28,
                  ),
                ),
              ],
            ),
          ),
          if (_errorText != null) ...<Widget>[
            const SizedBox(height: 10),
            Semantics(
              container: true,
              liveRegion: true,
              child: TactileCard(
                backgroundColor: AppColors.negativeBg(context),
                borderColor: AppColors.negative(context),
                padding: const EdgeInsets.all(10),
                child: Text(
                  _errorText!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.negative(context),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          CustomNumpad(
            amount: _limitAmount,
            onAmountChanged: (int val) => setState(() {
              _limitAmount = val;
              _errorText = null;
            }),
            submitLabel: l10n.save,
            onSubmit: _isSaving ? null : _saveLimit,
          ),
        ],
      ),
      ),
    );
  }
}

