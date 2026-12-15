import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/custom_numpad.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../core/widgets/tactile_filter_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/wallet_model.dart';
import '../../providers/wallet_provider.dart';
import 'wallet_form_sheet.dart';

/// Modal Bottom Sheet untuk Transfer Antar Dompet (`trx_type = 'TRANSFER'`).
class WalletTransferSheet extends ConsumerStatefulWidget {
  const WalletTransferSheet({
    required this.wallets,
    this.initialSourceWalletId,
    super.key,
  });

  final List<WalletModel> wallets;
  final int? initialSourceWalletId;

  static Future<void> show(
    BuildContext context, {
    required List<WalletModel> wallets,
    int? initialSourceWalletId,
  }) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => WalletTransferSheet(
        wallets: wallets,
        initialSourceWalletId: initialSourceWalletId,
      ),
    );
  }

  @override
  ConsumerState<WalletTransferSheet> createState() =>
      _WalletTransferSheetState();
}

class _WalletTransferSheetState extends ConsumerState<WalletTransferSheet> {
  final TextEditingController _noteController = TextEditingController();
  late int? _sourceWalletId;
  late int? _targetWalletId;
  DateTime _transferDate = DateTime.now();
  int _amount = 0;
  int _adminFee = 0;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final List<WalletModel> list = widget.wallets;
    if (list.isNotEmpty) {
      _sourceWalletId = widget.initialSourceWalletId ?? list.first.id;
      final WalletModel? second = list
          .where((WalletModel w) => w.id != _sourceWalletId)
          .firstOrNull;
      _targetWalletId = second?.id ?? list.first.id;
    } else {
      _sourceWalletId = null;
      _targetWalletId = null;
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _swapWallets() {
    setState(() {
      final int? temp = _sourceWalletId;
      _sourceWalletId = _targetWalletId;
      _targetWalletId = temp;
      _errorText = null;
    });
  }

  Future<void> _openAddWallet() async {
    await WalletFormSheet.show(context);
    if (!mounted) return;
    final List<WalletModel> updatedWallets =
        ref.read(walletsProvider).valueOrNull?.wallets ?? widget.wallets;
    if (updatedWallets.length >= 2 &&
        (_targetWalletId == null || _targetWalletId == _sourceWalletId)) {
      final WalletModel? candidate = updatedWallets
          .where((WalletModel w) => w.id != _sourceWalletId)
          .lastOrNull;
      if (candidate != null) {
        setState(() {
          _targetWalletId = candidate.id;
          _errorText = null;
        });
      }
    }
  }

  Future<void> _pickTransferDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _transferDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(
        () => _transferDate = DateFormatter.combineDateAndTime(
          picked,
          _transferDate.hour,
          _transferDate.minute,
        ),
      );
    }
  }

  Future<void> _pickTransferTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_transferDate),
      builder: (BuildContext ctx, Widget? child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(
        () => _transferDate = DateFormatter.combineDateAndTime(
          _transferDate,
          picked.hour,
          picked.minute,
        ),
      );
    }
  }

  Future<void> _submitTransfer() async {
    if (_isSubmitting) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    if (_sourceWalletId == null || _targetWalletId == null) {
      setState(() => _errorText = l10n.errWalletRequired);
      return;
    }
    if (_sourceWalletId == _targetWalletId) {
      setState(() => _errorText = l10n.errTransferSameWallet);
      return;
    }
    if (_amount <= 0) {
      setState(() => _errorText = l10n.errAmountMustBePositive);
      return;
    }
    setState(() => _errorText = null);
    setState(() => _isSubmitting = true);
    try {
      await ref.read(walletsProvider.notifier).transferBetweenWallets(
            sourceWalletId: _sourceWalletId!,
            targetWalletId: _targetWalletId!,
            amount: _amount,
            date: _transferDate,
            adminFee: _adminFee,
            adminFeeNote: l10n.transferAdminFeeNote,
            note: _noteController.text,
          );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.transferSuccessMsg)),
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

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<WalletModel> wallets =
        ref.watch(walletsProvider).valueOrNull?.wallets ?? widget.wallets;
    final bool isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bool hasMultipleWallets = wallets.length >= 2;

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
                Icon(
                  LucideIcons.arrowLeftRight,
                  size: 19,
                  color: AppColors.mutation(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.transferTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: _openAddWallet,
                  icon: const Icon(LucideIcons.plus, size: 15),
                  label: Text(l10n.addWallet),
                ),
                IconButton(
                  tooltip: l10n.close,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
            Text(
              l10n.transferSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (!hasMultipleWallets) ...<Widget>[
              const SizedBox(height: 10),
              TactileCard(
                backgroundColor: AppColors.warningBg(context),
                borderColor: AppColors.warning(context),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      l10n.errTransferSameWallet,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.warning(context),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: _openAddWallet,
                      icon: const Icon(LucideIcons.plus, size: 15),
                      label: Text(l10n.addWalletTitle),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            _WalletDropdownField(
              label: l10n.sourceWalletLabel,
              wallets: wallets,
              selectedId: _sourceWalletId,
              onChanged: (int? val) => setState(() {
                if (val == _targetWalletId && _sourceWalletId != null) {
                  _targetWalletId = _sourceWalletId;
                }
                _sourceWalletId = val;
                _errorText = null;
              }),
            ),
            Center(
              child: IconButton(
                tooltip: l10n.swapWalletsTooltip,
                onPressed: _swapWallets,
                icon: const Icon(LucideIcons.arrowUpDown, size: 18),
              ),
            ),
            _WalletDropdownField(
              label: l10n.targetWalletLabel,
              wallets: wallets,
              selectedId: _targetWalletId,
              onChanged: (int? val) => setState(() {
                if (val == _sourceWalletId && _targetWalletId != null) {
                  _sourceWalletId = _targetWalletId;
                }
                _targetWalletId = val;
                _errorText = null;
              }),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteController,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: l10n.transferNoteHint,
                isDense: true,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                ActionChip(
                  avatar: const Icon(LucideIcons.calendar, size: 14),
                  label: Text(
                    DateFormatter.mediumDate(
                      _transferDate,
                      localeCode: context.currentLanguageCode,
                    ),
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: _pickTransferDate,
                ),
                ActionChip(
                  key: const Key('transfer_time_picker'),
                  avatar: const Icon(LucideIcons.clock, size: 14),
                  label: Text(
                    DateFormatter.time24(_transferDate),
                    style: const TextStyle(
                      fontFeatures: <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: _pickTransferTime,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Text(
                  l10n.transferAdminFeeLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <int>[0, 2500, 6500].map((int fee) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: TactileFilterChip(
                            label: fee == 0
                                ? l10n.transferAdminFeeNone
                                : CurrencyFormatter.format(fee),
                            selected: _adminFee == fee,
                            onTap: () => setState(() => _adminFee = fee),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TactileCard(
              backgroundColor: AppColors.surfaceSecondary(context),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    l10n.transferAmountLabel,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: TabularCurrencyText(
                      amount: _amount,
                      fontSize: 28,
                      semanticType: CurrencySemanticType.mutation,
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
            if (!isKeyboardOpen) ...<Widget>[
              const SizedBox(height: 12),
              CustomNumpad(
                amount: _amount,
                onAmountChanged: (int nextValue) => setState(() {
                  _amount = nextValue;
                  _errorText = null;
                }),
                submitLabel: l10n.transferAction,
                onSubmit:
                    (_isSubmitting || !hasMultipleWallets) ? null : _submitTransfer,
              ),
            ] else ...<Widget>[
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('wallet_transfer_keyboard_submit_btn'),
                onPressed:
                    (_isSubmitting || !hasMultipleWallets) ? null : _submitTransfer,
                icon: const Icon(LucideIcons.arrowLeftRight, size: 16),
                label: Text(l10n.transferAction),
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }
}

class _WalletDropdownField extends StatelessWidget {
  const _WalletDropdownField({
    required this.label,
    required this.wallets,
    required this.selectedId,
    required this.onChanged,
  });

  final String label;
  final List<WalletModel> wallets;
  final int? selectedId;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final int? effectiveValue =
        wallets.any((WalletModel w) => w.id == selectedId)
            ? selectedId
            : (wallets.isNotEmpty ? wallets.first.id : null);

    return DropdownButtonFormField<int>(
      key: ValueKey<String>('$label-$effectiveValue'),
      initialValue: effectiveValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        border: const OutlineInputBorder(),
      ),
      items: wallets.map((WalletModel wallet) {
        final String displayName = LocalizationHelper.localizeWalletName(
          wallet.name,
          l10n,
        );
        return DropdownMenuItem<int>(
          value: wallet.id,
          child: Text(
            '$displayName (${CurrencyFormatter.format(wallet.currentBalance)})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}
