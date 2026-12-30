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
import '../../../../core/widgets/tactile_filter_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/wallet_model.dart';
import '../../providers/wallet_provider.dart';

/// Modal Bottom Sheet untuk Tambah / Ubah / Arsipkan Dompet.
class WalletFormSheet extends ConsumerStatefulWidget {
  const WalletFormSheet({
    this.editingWallet,
    super.key,
  });

  final WalletModel? editingWallet;

  static Future<void> show(
    BuildContext context, {
    WalletModel? editingWallet,
  }) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => WalletFormSheet(editingWallet: editingWallet),
    );
  }

  @override
  ConsumerState<WalletFormSheet> createState() => _WalletFormSheetState();
}

class _WalletFormSheetState extends ConsumerState<WalletFormSheet> {
  late final TextEditingController _nameController;
  late String _selectedType;
  late int _balance;
  late bool _excludeFromTotal;
  bool _recordReconciliation = true;
  bool _isSubmitting = false;
  String? _errorText;

  static const List<MapEntry<String, String>> _quickPresets =
      <MapEntry<String, String>>[
    MapEntry<String, String>('BCA', 'BANK'),
    MapEntry<String, String>('Mandiri', 'BANK'),
    MapEntry<String, String>('BRI', 'BANK'),
    MapEntry<String, String>('GoPay', 'EWALLET'),
    MapEntry<String, String>('OVO', 'EWALLET'),
    MapEntry<String, String>('ShopeePay', 'EWALLET'),
  ];

  @override
  void initState() {
    super.initState();
    final WalletModel? wallet = widget.editingWallet;
    _nameController = TextEditingController(text: wallet?.name ?? '');
    _selectedType = wallet?.type ?? 'BANK';
    _balance = wallet?.currentBalance ?? 0;
    _excludeFromTotal = wallet?.excludeFromTotal ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveWallet() async {
    if (_isSubmitting) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    final AppLocalizations l10n = context.l10n;
    try {
      final WalletModel? editing = widget.editingWallet;
      if (editing == null) {
        await ref.read(walletsProvider.notifier).createWallet(
              name: _nameController.text,
              type: _selectedType,
              initialBalance: _balance,
              excludeFromTotal: _excludeFromTotal,
            );
      } else if (_recordReconciliation && _balance != editing.currentBalance) {
        await ref.read(walletsProvider.notifier).reconcileWalletBalance(
              id: editing.id,
              name: _nameController.text,
              type: _selectedType,
              targetBalance: _balance,
              date: DateTime.now(),
              note: l10n.walletReconcileNote(editing.name),
              excludeFromTotal: _excludeFromTotal,
            );
      } else {
        await ref.read(walletsProvider.notifier).updateWallet(
              id: editing.id,
              name: _nameController.text,
              type: _selectedType,
              currentBalance: _balance,
              excludeFromTotal: _excludeFromTotal,
            );
      }
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.walletSavedMsg)),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorText = AppException.resolveError(error, l10n));
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _archiveWallet() async {
    final WalletModel? editing = widget.editingWallet;
    if (editing == null || _isSubmitting) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await AppMotion.showSmoothDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.archiveWalletConfirmTitle),
        content: Text(l10n.archiveWalletConfirmSubtitle),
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
            child: Text(l10n.archiveWalletConfirmBtn),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    try {
      await ref.read(walletsProvider.notifier).archiveWallet(editing.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorText = AppException.resolveError(error, l10n));
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool isEditing = widget.editingWallet != null;
    final bool isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    isEditing ? l10n.editWalletTitle : l10n.addWalletTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (isEditing)
                  IconButton(
                    tooltip: l10n.archiveWalletConfirmBtn,
                    onPressed: _isSubmitting ? null : _archiveWallet,
                    icon: Icon(
                      LucideIcons.archive,
                      size: 18,
                      color: AppColors.negative(context),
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
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.walletNameLabel,
                hintText: l10n.walletNameHint,
                isDense: true,
                border: const OutlineInputBorder(),
              ),
            ),
            if (!isEditing) ...<Widget>[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _quickPresets.map((MapEntry<String, String> item) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        label: Text(item.key),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          setState(() {
                            _nameController.text = item.key;
                            _selectedType = item.value;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: TactileFilterChip(
                    label: l10n.walletTypeCash,
                    icon: LucideIcons.wallet,
                    selected: _selectedType == 'CASH',
                    expand: true,
                    onTap: () => setState(() => _selectedType = 'CASH'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TactileFilterChip(
                    label: l10n.walletTypeBank,
                    icon: LucideIcons.landmark,
                    selected: _selectedType == 'BANK',
                    expand: true,
                    onTap: () => setState(() => _selectedType = 'BANK'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TactileFilterChip(
                    label: l10n.walletTypeEwallet,
                    icon: LucideIcons.smartphone,
                    selected: _selectedType == 'EWALLET',
                    expand: true,
                    onTap: () => setState(() => _selectedType = 'EWALLET'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TactileCard(
              backgroundColor: AppColors.surfaceSecondary(context),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    isEditing
                        ? l10n.currentBalanceLabel
                        : l10n.initialBalanceLabel,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: TabularCurrencyText(
                      amount: _balance,
                      fontSize: 28,
                      semanticType: _balance < 0
                          ? CurrencySemanticType.negative
                          : CurrencySemanticType.positive,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('wallet_exclude_from_total_switch'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              value: _excludeFromTotal,
              onChanged: (bool val) => setState(() => _excludeFromTotal = val),
              title: Text(
                l10n.walletExcludeFromTotalTitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary(context),
                    ),
              ),
              subtitle: Text(
                l10n.walletExcludeFromTotalSubtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (isEditing && _balance != widget.editingWallet!.currentBalance) ...<Widget>[
              const SizedBox(height: 8),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _recordReconciliation,
                onChanged: (bool? val) =>
                    setState(() => _recordReconciliation = val ?? true),
                title: Text(
                  l10n.walletReconcileToggleTitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                      ),
                ),
              ),
            ],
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
            if (!isKeyboardOpen) ...<Widget>[
              const SizedBox(height: 12),
              CustomNumpad(
                amount: _balance,
                allowNegative: true,
                onAmountChanged: (int nextValue) => setState(() {
                  _balance = nextValue;
                  _errorText = null;
                }),
                submitLabel: l10n.save,
                onSubmit: _isSubmitting ? null : _saveWallet,
              ),
            ] else ...<Widget>[
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('wallet_form_keyboard_save_btn'),
                onPressed: _isSubmitting ? null : _saveWallet,
                icon: const Icon(LucideIcons.check, size: 16),
                label: Text(l10n.save),
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }
}
