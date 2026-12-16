import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/presentation/widgets/period_picker_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../core/widgets/tactile_filter_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/monthly_statement_model.dart';
import '../../providers/report_provider.dart';
import 'statement_period_selector.dart';

/// Modal Bottom Sheet untuk mengekspor e-Statement (Bulanan, Tahunan, atau Rentang Kustom)
/// dalam format PDF Rekening Koran atau CSV.
class MonthlyStatementSheet extends ConsumerStatefulWidget {
  const MonthlyStatementSheet({
    required this.initialYear,
    required this.initialMonth,
    this.initialPeriodType = StatementPeriodType.monthly,
    this.initialWalletId,
    super.key,
  });

  final int initialYear;
  final int initialMonth;
  final StatementPeriodType initialPeriodType;
  final int? initialWalletId;

  static Future<void> show(
    BuildContext context, {
    DateTime? initialPeriod,
    StatementPeriodType initialPeriodType = StatementPeriodType.monthly,
    int? initialWalletId,
  }) {
    final DateTime base = initialPeriod ?? DateTime.now();
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => MonthlyStatementSheet(
        initialYear: base.year,
        initialMonth: base.month,
        initialPeriodType: initialPeriodType,
        initialWalletId: initialWalletId,
      ),
    );
  }

  @override
  ConsumerState<MonthlyStatementSheet> createState() =>
      _MonthlyStatementSheetState();
}

class _MonthlyStatementSheetState extends ConsumerState<MonthlyStatementSheet> {
  late StatementPeriodType _periodType;
  late DateTime _selectedPeriod;
  late int _selectedYear;
  late DateTimeRange _customRange;
  int? _selectedWalletId;
  StatementExportFormat _format = StatementExportFormat.pdf;
  String? _activeExportAction;
  String? _inlineFeedbackMsg;
  bool _inlineFeedbackIsError = false;
  int? _previewCount;
  bool _isLoadingPreview = true;
  int _previewRequestId = 0;

  bool get _isExporting => _activeExportAction != null;

  @override
  void initState() {
    super.initState();
    _periodType = widget.initialPeriodType;
    _selectedPeriod = DateTime(widget.initialYear, widget.initialMonth, 1);
    _selectedYear = widget.initialYear;
    final DateTime monthStart = DateTime(widget.initialYear, widget.initialMonth, 1);
    final DateTime monthEnd = DateTime(widget.initialYear, widget.initialMonth + 1, 0);
    _customRange = DateTimeRange(start: monthStart, end: monthEnd);
    _selectedWalletId = widget.initialWalletId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPreviewCount());
  }

  ({DateTime start, DateTime end}) _currentRange() {
    switch (_periodType) {
      case StatementPeriodType.annual:
        return (
          start: DateTime(_selectedYear, 1, 1),
          end: DateTime(_selectedYear, 12, 31),
        );
      case StatementPeriodType.custom:
        return (start: _customRange.start, end: _customRange.end);
      case StatementPeriodType.monthly:
        return (
          start: DateTime(_selectedPeriod.year, _selectedPeriod.month, 1),
          end: DateTime(_selectedPeriod.year, _selectedPeriod.month + 1, 0),
        );
    }
  }

  Future<void> _loadPreviewCount() async {
    if (!mounted) return;
    final int reqId = ++_previewRequestId;
    final String langCode = context.currentLanguageCode;
    final ({DateTime start, DateTime end}) range = _currentRange();
    final StatementPeriodType type = _periodType;
    final int? walletId = _selectedWalletId;
    if (!_isLoadingPreview) {
      setState(() => _isLoadingPreview = true);
    }
    try {
      final MonthlyStatementData preview = await ref
          .read(monthlyStatementServiceProvider)
          .buildStatementDataForRange(
            periodType: type,
            startDate: range.start,
            endDateInclusive: range.end,
            walletId: walletId,
            languageCode: langCode,
          );
      if (mounted && reqId == _previewRequestId) {
        setState(() {
          _previewCount = preview.entries.length;
          _isLoadingPreview = false;
        });
      }
    } catch (_) {
      if (mounted && reqId == _previewRequestId) {
        setState(() => _isLoadingPreview = false);
      }
    }
  }

  void _selectPeriodType(StatementPeriodType type) {
    if (_isExporting || _periodType == type) return;
    setState(() {
      _periodType = type;
      _inlineFeedbackMsg = null;
      _isLoadingPreview = true;
    });
    unawaited(_loadPreviewCount());
  }

  void _selectWallet(int? walletId) {
    if (_isExporting || _selectedWalletId == walletId) return;
    setState(() {
      _selectedWalletId = walletId;
      _inlineFeedbackMsg = null;
      _isLoadingPreview = true;
    });
    unawaited(_loadPreviewCount());
  }

  void _shiftMonth(int delta) {
    setState(() {
      _selectedPeriod = DateTime(
        _selectedPeriod.year,
        _selectedPeriod.month + delta,
        1,
      );
      _selectedYear = _selectedPeriod.year;
      _inlineFeedbackMsg = null;
      _isLoadingPreview = true;
    });
    unawaited(_loadPreviewCount());
  }

  void _shiftYear(int delta) {
    setState(() {
      _selectedYear += delta;
      _inlineFeedbackMsg = null;
      _isLoadingPreview = true;
    });
    unawaited(_loadPreviewCount());
  }

  Future<void> _pickMonthYear() async {
    final DateTime? picked = await PeriodPickerSheet.show(
      context,
      initialPeriod: _selectedPeriod,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedPeriod = DateTime(picked.year, picked.month, 1);
        _selectedYear = picked.year;
        _inlineFeedbackMsg = null;
        _isLoadingPreview = true;
      });
      await _loadPreviewCount();
    }
  }

  Future<void> _pickCustomRange() async {
    final DateTime now = DateTime.now();
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(now.year + 5, 12, 31),
      initialDateRange: _customRange,
    );
    if (picked != null && mounted) {
      setState(() {
        _customRange = picked;
        _inlineFeedbackMsg = null;
        _isLoadingPreview = true;
      });
      await _loadPreviewCount();
    }
  }

  Future<void> _export({required bool saveToDevice}) async {
    if (_isExporting) return;
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final ({DateTime start, DateTime end}) range = _currentRange();
    final String actionKey = saveToDevice ? 'save' : 'share';

    setState(() {
      _activeExportAction = actionKey;
      _inlineFeedbackMsg = null;
      _inlineFeedbackIsError = false;
    });

    try {
      if (saveToDevice) {
        final bool saved = await ref
            .read(monthlyStatementServiceProvider)
            .saveStatementToDevice(
              year: _periodType == StatementPeriodType.annual
                  ? _selectedYear
                  : _selectedPeriod.year,
              month: _selectedPeriod.month,
              periodType: _periodType,
              startDate: range.start,
              endDateInclusive: range.end,
              walletId: _selectedWalletId,
              format: _format,
              languageCode: langCode,
            );
        if (!mounted) return;
        if (saved) {
          Navigator.of(context).pop();
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.statementSavedMsg)),
          );
        } else {
          setState(() {
            _inlineFeedbackMsg = l10n.statementSaveCancelledMsg;
            _inlineFeedbackIsError = false;
          });
        }
      } else {
        await ref.read(monthlyStatementServiceProvider).exportAndShareStatement(
              year: _periodType == StatementPeriodType.annual
                  ? _selectedYear
                  : _selectedPeriod.year,
              month: _selectedPeriod.month,
              periodType: _periodType,
              startDate: range.start,
              endDateInclusive: range.end,
              walletId: _selectedWalletId,
              format: _format,
              languageCode: langCode,
            );
        if (!mounted) return;
        Navigator.of(context).pop();
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.statementGeneratedMsg)),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _inlineFeedbackMsg = AppException.resolveError(error, l10n);
          _inlineFeedbackIsError = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _activeExportAction = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<WalletModel> wallets =
        ref.watch(walletsProvider).valueOrNull?.wallets ??
            const <WalletModel>[];

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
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
                  LucideIcons.fileText,
                  size: 19,
                  color: AppColors.accent(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.statementSheetTitleGeneral,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: l10n.close,
                  onPressed:
                      _isExporting ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
            Text(
              l10n.statementSheetSubtitleGeneral,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            StatementPeriodSelector(
              periodType: _periodType,
              selectedMonthPeriod: _selectedPeriod,
              selectedYear: _selectedYear,
              customRange: _customRange,
              isDisabled: _isExporting,
              onSelectType: _selectPeriodType,
              onShiftMonth: _shiftMonth,
              onPickMonthYear: _pickMonthYear,
              onShiftYear: _shiftYear,
              onPickCustomRange: _pickCustomRange,
            ),
            const SizedBox(height: 14),
            Text(
              l10n.statementWalletLabel.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              child: Row(
                children: <Widget>[
                  TactileFilterChip(
                    key: const ValueKey<String>('statement_wallet_all'),
                    label: l10n.allWallets,
                    icon: LucideIcons.layers,
                    selected: _selectedWalletId == null,
                    onTap: () => _selectWallet(null),
                  ),
                  for (final WalletModel w in wallets) ...<Widget>[
                    const SizedBox(width: 6),
                    TactileFilterChip(
                      key: ValueKey<String>('statement_wallet_${w.id}'),
                      label: LocalizationHelper.localizeWalletName(w.name, l10n),
                      icon: LucideIcons.wallet,
                      selected: _selectedWalletId == w.id,
                      onTap: () => _selectWallet(w.id),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            _FormatOptionCard(
              selected: _format == StatementExportFormat.pdf,
              icon: LucideIcons.fileText,
              title: l10n.statementFormatPdfTitle,
              subtitle: l10n.statementFormatPdfSubtitle,
              onTap: _isExporting
                  ? null
                  : () => setState(() => _format = StatementExportFormat.pdf),
            ),
            const SizedBox(height: 8),
            _FormatOptionCard(
              selected: _format == StatementExportFormat.csv,
              icon: LucideIcons.fileSpreadsheet,
              title: l10n.statementFormatCsvTitleGeneral,
              subtitle: l10n.statementFormatCsvSubtitle,
              onTap: _isExporting
                  ? null
                  : () => setState(() => _format = StatementExportFormat.csv),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 42),
              child: TactileCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                backgroundColor: !_isLoadingPreview && _previewCount == 0
                    ? AppColors.warningBg(context)
                    : AppColors.surfaceSecondary(context),
                borderColor: !_isLoadingPreview && _previewCount == 0
                    ? AppColors.warning(context).withValues(alpha: 0.45)
                    : AppColors.border(context),
                child: Row(
                  children: <Widget>[
                    if (_isLoadingPreview)
                      const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Icon(
                        _previewCount == 0
                            ? LucideIcons.info
                            : LucideIcons.receiptText,
                        size: 15,
                        color: _previewCount == 0
                            ? AppColors.warning(context)
                            : AppColors.accent(context),
                      ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _isLoadingPreview
                            ? l10n.statementLoadingPreview
                            : (_previewCount ?? 0) == 0
                                ? l10n.statementEmptyNotice
                                : l10n.categoryTrxCountLabel(
                                    _previewCount ?? 0,
                                  ),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_inlineFeedbackMsg != null) ...<Widget>[
              const SizedBox(height: 10),
              TactileCard(
                key: const Key('statement_inline_feedback_banner'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                backgroundColor: _inlineFeedbackIsError
                    ? AppColors.negative(context).withValues(alpha: 0.1)
                    : AppColors.surfaceSecondary(context),
                borderColor: _inlineFeedbackIsError
                    ? AppColors.negative(context).withValues(alpha: 0.5)
                    : AppColors.border(context),
                child: Row(
                  children: <Widget>[
                    Icon(
                      _inlineFeedbackIsError
                          ? LucideIcons.circleAlert
                          : LucideIcons.info,
                      size: 16,
                      color: _inlineFeedbackIsError
                          ? AppColors.negative(context)
                          : AppColors.textSecondary(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _inlineFeedbackMsg!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: _inlineFeedbackIsError
                                  ? AppColors.negative(context)
                                  : AppColors.textPrimary(context),
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('statement_save_device_btn'),
              onPressed:
                  _isExporting ? null : () => _export(saveToDevice: true),
              icon: _activeExportAction == 'save'
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.download, size: 16),
              label: Text(l10n.saveToDeviceBtn),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              key: const Key('statement_export_submit_btn'),
              onPressed:
                  _isExporting ? null : () => _export(saveToDevice: false),
              icon: _activeExportAction == 'share'
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.share2, size: 16),
              label: Text(l10n.statementExportActionBtn),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormatOptionCard extends StatelessWidget {
  const _FormatOptionCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = AppColors.accent(context);
    return TactileCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      backgroundColor: selected
          ? accent.withValues(alpha: 0.08)
          : AppColors.surface(context),
      borderColor: selected ? accent : AppColors.border(context),
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Icon(
            icon,
            size: 19,
            color: selected ? accent : AppColors.textSecondary(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? accent
                            : AppColors.textPrimary(context),
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            selected ? LucideIcons.circleCheck : LucideIcons.circle,
            size: 18,
            color: selected ? accent : AppColors.textSecondary(context),
          ),
        ],
      ),
    );
  }
}
