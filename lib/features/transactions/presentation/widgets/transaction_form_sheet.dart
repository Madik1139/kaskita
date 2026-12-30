import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../debts/models/debt_models.dart';
import '../../../debts/presentation/contact_detail_screen.dart';
import '../../../debts/presentation/widgets/contact_and_cap_sheets.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../../wallets/presentation/widgets/wallet_transfer_sheet.dart';
import '../../../wallets/providers/category_provider.dart';
import '../../../wallets/providers/wallet_provider.dart';
import '../../models/smart_input_result.dart';
import '../../models/tag_model.dart';
import '../../models/transaction_model.dart';
import '../../models/transaction_template_model.dart';
import '../../providers/tag_provider.dart';
import '../../providers/template_provider.dart';
import '../../providers/transaction_provider.dart';
import 'transaction_bottom_panels.dart';
import 'transaction_form_actions.dart';
import 'transaction_form_body.dart';
import 'transaction_form_header.dart';
import 'transaction_smart_input_helper.dart';
import 'transaction_templates_sheet.dart';

/// Halaman Penuh Input Transaksi Satu Pintu & Detail/Ubah Transaksi:
/// - Panel bawah kontekstual (Numpad <-> Grid Dompet <-> Grid Kategori)
/// - Input cepat via Suara (Speech-to-Text) & Scan Struk (OCR on-device)
class TransactionFormSheet extends ConsumerStatefulWidget {
  const TransactionFormSheet({
    this.editingItem,
    this.initialQuickInput,
    this.initialSharedImagePath,
    this.initialDate,
    this.initialTrxType,
    this.initialContactId,
    this.initialContactName,
    this.initialTemplate,
    super.key,
  });

  final TransactionItemModel? editingItem;
  final TransactionQuickInputAction? initialQuickInput;
  final String? initialSharedImagePath;
  final DateTime? initialDate;
  final String? initialTrxType;
  final int? initialContactId;
  final String? initialContactName;
  final TransactionTemplateModel? initialTemplate;

  static Future<void> show(
    BuildContext context, {
    TransactionItemModel? editingItem,
    TransactionQuickInputAction? initialQuickInput,
    String? initialSharedImagePath,
    DateTime? initialDate,
    String? initialTrxType,
    int? initialContactId,
    String? initialContactName,
    TransactionTemplateModel? initialTemplate,
  }) =>
      AppMotion.pushFullScreenForm<void>(
        context,
        builder: (_) => TransactionFormSheet(
          editingItem: editingItem,
          initialQuickInput: initialQuickInput,
          initialSharedImagePath: initialSharedImagePath,
          initialDate: initialDate,
          initialTrxType: initialTrxType,
          initialContactId: initialContactId,
          initialContactName: initialContactName,
          initialTemplate: initialTemplate,
        ),
      );

  @override
  ConsumerState<TransactionFormSheet> createState() =>
      _TransactionFormSheetState();
}

class _TransactionFormSheetState extends ConsumerState<TransactionFormSheet> {
  late final TextEditingController _noteController;
  final FocusNode _noteFocusNode = FocusNode();
  final GlobalKey _noteFieldKey = GlobalKey();
  final GlobalKey _splitSectionKey = GlobalKey();
  late final TextEditingController _descriptionController;
  final FocusNode _descriptionFocusNode = FocusNode();
  late final TextEditingController _contactNameController;
  late String _trxType;
  int? _walletId;
  int? _categoryId;
  int? _contactId;
  late DateTime _trxDate;
  late bool _hasExplicitTime;
  DateTime? _dueDate;
  late int _totalWalletAmount;
  late bool _isSplitTalangan;
  late List<SplitShareItemModel> _splitShares;
  int? _activeSplitIndex;
  bool _splitAutoEqualWithMe = false;
  bool _splitAutoFriendsOnly = false;
  String? _pendingReceiptTempPath;
  bool _removeExistingReceipt = false;
  bool _makeRecurring = false;
  late Set<int> _selectedTagIds;
  bool _isSubmitting = false;
  TransactionInputPanel _activePanel = TransactionInputPanel.numpad;

  bool get _editingFriendShare => _activeSplitIndex != null;
  int get _totalFriendShare => _splitShares.fold<int>(
        0,
        (int sum, SplitShareItemModel s) => sum + s.amount,
      );

  @override
  void initState() {
    super.initState();
    final TransactionItemModel? item = widget.editingItem;
    final TransactionTemplateModel? tpl =
        item == null ? widget.initialTemplate : null;
    _noteController = TextEditingController(
      text: item?.note ?? tpl?.note ?? '',
    );
    _descriptionController = TextEditingController(
      text: item?.description ?? tpl?.description ?? '',
    );
    _contactNameController = TextEditingController(
      text: item?.contactName ??
          tpl?.contactName ??
          widget.initialContactName ??
          '',
    );
    _trxType = item?.trxType ?? tpl?.trxType ?? widget.initialTrxType ?? 'EXPENSE';
    _walletId = item?.walletId ?? tpl?.walletId;
    _categoryId = item?.categoryId ?? tpl?.categoryId;
    _contactId = item?.contactId ?? tpl?.contactId ?? widget.initialContactId;
    final DateTime now = DateTime.now();
    if (item != null) {
      _hasExplicitTime = DateFormatter.hasExplicitTime(item.trxDate);
      _trxDate = DateTime.tryParse(item.trxDate) ?? now;
    } else {
      _hasExplicitTime = true;
      _trxDate = widget.initialDate != null
          ? DateFormatter.combineDateAndTime(
              widget.initialDate!,
              now.hour,
              now.minute,
            )
          : now;
    }
    _dueDate =
        item?.dueDate != null ? DateTime.tryParse(item!.dueDate!) : null;
    _totalWalletAmount = item?.totalWalletAmount ?? tpl?.amount ?? 0;
    _selectedTagIds = item != null
        ? item.tags.map((TagModel t) => t.id).toSet()
        : <int>{};
    _isSplitTalangan = item?.isSplitTalangan ?? false;
    if (item != null && item.isSplitTalangan) {
      _splitShares = item.splitShares.isNotEmpty
          ? List<SplitShareItemModel>.from(item.splitShares)
          : <SplitShareItemModel>[
              SplitShareItemModel(
                debtId: item.linkedDebtId,
                contactId: item.contactId,
                contactName: item.contactName ?? '',
                amount: item.totalWalletAmount - item.pureConsumptionAmount,
              ),
            ];
    } else {
      _splitShares = <SplitShareItemModel>[const SplitShareItemModel()];
    }
    if (widget.initialSharedImagePath != null && item == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _triggerSharedReceiptScan(widget.initialSharedImagePath!);
        }
      });
    } else if (widget.initialQuickInput != null && item == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _triggerSmartInput(widget.initialQuickInput!);
      });
    }
  }

  Future<void> _triggerSharedReceiptScan(String imagePath) async {
    List<WalletModel> wallets =
        ref.read(walletsProvider).valueOrNull?.wallets ?? <WalletModel>[];
    List<CategoryModel> categories =
        ref.read(categoriesProvider).valueOrNull ?? <CategoryModel>[];
    List<ContactOptionModel> contacts =
        ref.read(transactionsProvider).valueOrNull?.contacts ??
            <ContactOptionModel>[];
    try {
      final List<Object> loaded = await Future.wait<Object>(<Future<Object>>[
        ref.read(walletsProvider.future),
        ref.read(categoriesProvider.future),
        ref.read(transactionsProvider.future),
      ]);
      wallets = (loaded[0] as WalletsState).wallets;
      categories = loaded[1] as List<CategoryModel>;
      contacts = (loaded[2] as TransactionsPeriodState).contacts;
    } catch (_) {
      // Fallback ke data yang sudah tersedia di cache jika salah satu gagal.
    }
    if (!mounted) return;
    final SmartInputResult? result =
        await TransactionSmartInputHelper.scanFromImagePath(
      context: context,
      imagePath: imagePath,
      wallets: wallets,
      categories: categories,
      contacts: contacts,
    );
    if (result == null || !mounted) return;
    _applySmartInputResult(result, wallets, categories);
  }

  Future<void> _handleReplaceReceiptPhoto() async {
    final bool hasExistingData = widget.editingItem != null ||
        _totalWalletAmount > 0 ||
        _noteController.text.trim().isNotEmpty;
    if (!hasExistingData) {
      await _triggerSmartInput(
        TransactionQuickInputAction.receipt,
        initialSavePhoto: true,
      );
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final String? mode = await AppMotion.showSmoothDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.replaceReceiptPhotoTitle),
        content: Text(l10n.replaceReceiptPhotoSubtitle),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop('scan'),
            child: Text(l10n.replacePhotoAndScanBtn),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop('photo_only'),
            child: Text(l10n.replacePhotoOnlyBtn),
          ),
        ],
      ),
    );
    if (!mounted || mode == null) return;
    if (mode == 'scan') {
      await _triggerSmartInput(
        TransactionQuickInputAction.receipt,
        initialSavePhoto: true,
      );
      return;
    }
    final String? imagePath = await TransactionSmartInputHelper.pickPhotoOnly(
      context: context,
      ref: ref,
    );
    if (!mounted || imagePath == null) return;
    setState(() {
      _pendingReceiptTempPath = imagePath;
      _removeExistingReceipt = false;
    });
  }

  Future<void> _triggerSmartInput(
    TransactionQuickInputAction action, {
    bool initialSavePhoto = false,
  }) async {
    final List<WalletModel> wallets =
        ref.read(walletsProvider).valueOrNull?.wallets ?? <WalletModel>[];
    final List<CategoryModel> categories =
        ref.read(categoriesProvider).valueOrNull ?? <CategoryModel>[];
    final List<ContactOptionModel> contacts =
        ref.read(transactionsProvider).valueOrNull?.contacts ??
            <ContactOptionModel>[];
    final SmartInputResult? result = await TransactionSmartInputHelper.runAction(
      context: context, ref: ref, action: action,
      wallets: wallets, categories: categories, contacts: contacts,
      initialSavePhoto: initialSavePhoto,
    );
    if (result == null || !mounted) return;
    _applySmartInputResult(result, wallets, categories);
  }

  void _applySmartInputResult(
    SmartInputResult result,
    List<WalletModel> wallets,
    List<CategoryModel> categories,
  ) {
    final bool isEditing = widget.editingItem != null;
    setState(() {
      if (!isEditing && result.trxType != null) _trxType = result.trxType!;
      if (result.matchedWalletId != null &&
          wallets.any((WalletModel w) => w.id == result.matchedWalletId)) {
        _walletId = result.matchedWalletId;
      }
      if (result.amount != null && result.amount! > 0) {
        _totalWalletAmount = result.amount!;
        if (_isSplitTalangan) {
          if (_splitAutoEqualWithMe) {
            _applyEqualSplit(includeMe: true);
          } else if (_splitAutoFriendsOnly) {
            _applyEqualSplit(includeMe: false);
          }
        }
      }
      if (result.note != null && result.note!.trim().isNotEmpty) {
        _noteController.text = result.note!.trim();
      }
      if (result.trxDate != null) {
        final DateTime parsedSmartDate = result.trxDate!;
        final bool smartHasTime =
            parsedSmartDate.hour != 0 || parsedSmartDate.minute != 0;
        _trxDate = smartHasTime
            ? parsedSmartDate
            : DateFormatter.combineDateAndTime(
                parsedSmartDate,
                _trxDate.hour,
                _trxDate.minute,
              );
        if (smartHasTime) {
          _hasExplicitTime = true;
        }
      }
      final int? validCat = TransactionSmartInputHelper.resolveValidCategoryId(
        result: result, targetTrxType: _trxType, categories: categories,
      );
      if (validCat != null) {
        _categoryId = validCat;
      }
      if (_trxType == 'EXPENSE' &&
          result.isSplitTalangan &&
          result.friendShareAmount > 0) {
        _isSplitTalangan = true;
        _splitAutoEqualWithMe = false;
        _splitAutoFriendsOnly = false;
        _splitShares = <SplitShareItemModel>[
          SplitShareItemModel(
            contactId: result.matchedContactId,
            contactName: result.matchedContactName ?? '',
            amount: result.friendShareAmount,
          ),
        ];
        if (result.matchedContactId != null) {
          _contactId = result.matchedContactId;
        }
        if (result.matchedContactName != null) {
          _contactNameController.text = result.matchedContactName!;
        }
      } else if ((_trxType == 'RECEIVABLE_OUT' || _trxType == 'DEBT_IN') &&
          (result.matchedContactId != null ||
              (result.matchedContactName?.isNotEmpty ?? false))) {
        _contactId = result.matchedContactId;
        _contactNameController.text = result.matchedContactName ?? '';
      }
      if (result.savePhoto && result.tempImagePath != null) {
        _pendingReceiptTempPath = result.tempImagePath;
        _removeExistingReceipt = false;
      }
      _activePanel = TransactionInputPanel.numpad;
    });
  }

  @override
  void dispose() {
    _noteController.dispose();
    _noteFocusNode.dispose();
    _descriptionController.dispose();
    _descriptionFocusNode.dispose();
    _contactNameController.dispose();
    super.dispose();
  }

  Future<void> _addNewContactForSplit(int index) async {
    FocusScope.of(context).unfocus();
    final ContactSummaryModel? created = await ContactFormSheet.show(context);
    if (created != null && mounted && index < _splitShares.length) {
      setState(() {
        _splitShares[index] = _splitShares[index].copyWith(
          contactId: created.id,
          contactName: created.name,
        );
      });
    }
  }

  void _applyEqualSplit({required bool includeMe}) {
    if (_splitShares.isEmpty) return;
    final int count = _splitShares.length;
    final int divisor = includeMe ? count + 1 : count;
    final int base = _totalWalletAmount ~/ divisor;
    final int remainder = includeMe ? 0 : (_totalWalletAmount % divisor);
    for (int i = 0; i < count; i++) {
      final int shareAmount = base + (i < remainder ? 1 : 0);
      _splitShares[i] = _splitShares[i].copyWith(amount: shareAmount);
    }
  }

  Future<void> _pickDate({required bool isDueDate}) async {
    FocusScope.of(context).unfocus();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isDueDate ? (_dueDate ?? _trxDate.add(const Duration(days: 7))) : _trxDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isDueDate) {
        _dueDate = picked;
      } else {
        _trxDate = DateFormatter.combineDateAndTime(
          picked,
          _trxDate.hour,
          _trxDate.minute,
        );
      }
    });
  }

  Future<void> _pickTrxTime() async {
    FocusScope.of(context).unfocus();
    final TimeOfDay initial = _hasExplicitTime
        ? TimeOfDay.fromDateTime(_trxDate)
        : TimeOfDay.now();
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (BuildContext ctx, Widget? child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _trxDate = DateFormatter.combineDateAndTime(
        _trxDate,
        picked.hour,
        picked.minute,
      );
      _hasExplicitTime = true;
    });
  }

  Future<void> _guardSubmit(Future<bool> Function() run) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      await run();
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _openInputPanel(TransactionInputPanel panel) {
    FocusScope.of(context).unfocus();
    setState(() {
      _activePanel = panel;
      if (panel == TransactionInputPanel.numpad) _activeSplitIndex = null;
    });
  }

  void _handleNumpadSubmit({
    required AppLocalizations l10n,
    required bool hasValidWallet,
    required bool readyToSave,
    required VoidCallback onSave,
  }) {
    if (_editingFriendShare) {
      setState(() => _activeSplitIndex = null);
      return;
    }
    if (_totalWalletAmount <= 0) {
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.errAmountMustBePositive)),
      );
      return;
    }
    if (!readyToSave) {
      _openInputPanel(
        !hasValidWallet
            ? TransactionInputPanel.wallet
            : TransactionInputPanel.category,
      );
      return;
    }
    onSave();
  }

  void _selectMode(String mode) {
    setState(() {
      if (_trxType != mode && (mode == 'EXPENSE' || mode == 'INCOME')) {
        _categoryId = null;
      }
      _trxType = mode;
      _activeSplitIndex = null;
      if (mode == 'RECEIVABLE_OUT' || mode == 'DEBT_IN') {
        _makeRecurring = false;
        if (_activePanel == TransactionInputPanel.category) {
          _activePanel = TransactionInputPanel.numpad;
        }
      }
    });
  }

  void _applyTemplate(
    TransactionTemplateModel tpl,
    List<WalletModel> wallets,
    List<CategoryModel> categories,
  ) {
    setState(() {
      _trxType = tpl.trxType;
      if (tpl.walletId != null &&
          wallets.any((WalletModel w) => w.id == tpl.walletId)) {
        _walletId = tpl.walletId;
      }
      if (tpl.categoryId != null &&
          categories.any(
            (CategoryModel c) => c.id == tpl.categoryId && c.type == tpl.trxType,
          )) {
        _categoryId = tpl.categoryId;
      }
      if (tpl.contactId != null) {
        _contactId = tpl.contactId;
      }
      if (tpl.contactName != null && tpl.contactName!.isNotEmpty) {
        _contactNameController.text = tpl.contactName!;
      }
      _totalWalletAmount = tpl.amount;
      _noteController.text = tpl.note.isNotEmpty ? tpl.note : tpl.title;
      _descriptionController.text = tpl.description;
      _activeSplitIndex = null;
      _isSplitTalangan = false;
      _activePanel = TransactionInputPanel.numpad;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.templateAppliedMsg)),
    );
  }

  void _resetFormForNextEntry() {
    setState(() {
      _totalWalletAmount = 0;
      _noteController.clear();
      _descriptionController.clear();
      _isSplitTalangan = false;
      _splitShares = <SplitShareItemModel>[const SplitShareItemModel()];
      _activeSplitIndex = null;
      _splitAutoEqualWithMe = false;
      _splitAutoFriendsOnly = false;
      _pendingReceiptTempPath = null;
      _removeExistingReceipt = false;
      _makeRecurring = false;
      _selectedTagIds = <int>{};
      _dueDate = null;
      _activePanel = TransactionInputPanel.numpad;
    });
  }

  Future<void> _openTemplatesSheet({
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required int effectiveWalletId,
    required int? effectiveCategoryId,
  }) async {
    FocusScope.of(context).unfocus();
    final CategoryModel? currentCat = categories
        .where((CategoryModel c) => c.id == effectiveCategoryId)
        .firstOrNull;
    final String suggestedTitle = _noteController.text.trim().isNotEmpty
        ? _noteController.text.trim()
        : (currentCat != null
            ? LocalizationHelper.localizeCategoryName(
                currentCat.name,
                context.l10n,
              )
            : '');
    final TransactionTemplateModel? picked =
        await TransactionTemplatesSheet.show(
      context,
      suggestedTitle: suggestedTitle,
      onSaveCurrentAsTemplate: (String title) async {
        await ref.read(transactionTemplatesProvider.notifier).addTemplate(
              title: title,
              trxType: _trxType,
              walletId: effectiveWalletId,
              categoryId: (_trxType == 'EXPENSE' || _trxType == 'INCOME')
                  ? effectiveCategoryId
                  : null,
              contactId: (_trxType == 'RECEIVABLE_OUT' || _trxType == 'DEBT_IN')
                  ? _contactId
                  : null,
              amount: _totalWalletAmount,
              note: _noteController.text.trim().isNotEmpty
                  ? _noteController.text.trim()
                  : title,
              description: _descriptionController.text.trim(),
            );
      },
    );
    if (picked != null && mounted) {
      _applyTemplate(picked, wallets, categories);
    }
  }

  void _scrollSplitSectionIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final BuildContext? ctx = _splitSectionKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: AppMotion.durationOf(ctx, AppMotion.fast),
          curve: AppMotion.enterCurve,
          alignment: 0.25,
        );
      }
    });
  }

  void _toggleSplit(bool val) {
    setState(() {
      _isSplitTalangan = val;
      if (val) {
        if (_splitShares.isEmpty) {
          _splitShares = <SplitShareItemModel>[const SplitShareItemModel()];
        }
        if (_totalFriendShare == 0) {
          _splitAutoEqualWithMe = true;
          _splitAutoFriendsOnly = false;
          _applyEqualSplit(includeMe: true);
        }
      } else {
        _activeSplitIndex = null;
        _splitAutoEqualWithMe = false;
        _splitAutoFriendsOnly = false;
      }
    });
    if (val) {
      _scrollSplitSectionIntoView();
    }
  }

  void _onAmountChanged(int nextValue) {
    setState(() {
      final int? idx = _activeSplitIndex;
      if (idx != null && idx < _splitShares.length) {
        _splitAutoEqualWithMe = false;
        _splitAutoFriendsOnly = false;
        _splitShares[idx] = _splitShares[idx].copyWith(amount: nextValue);
      } else {
        _totalWalletAmount = nextValue;
        if (_isSplitTalangan) {
          if (_splitAutoEqualWithMe) {
            _applyEqualSplit(includeMe: true);
          } else if (_splitAutoFriendsOnly) {
            _applyEqualSplit(includeMe: false);
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<WalletModel> wallets =
        ref.watch(walletsProvider).valueOrNull?.wallets ?? <WalletModel>[];
    final List<CategoryModel> allCategories =
        ref.watch(categoriesProvider).valueOrNull ?? <CategoryModel>[];
    final List<TagModel> availableTags =
        ref.watch(tagsProvider).valueOrNull ?? <TagModel>[];
    final List<ContactOptionModel> contacts =
        ref.watch(transactionsProvider).valueOrNull?.contacts ?? <ContactOptionModel>[];
    final int effectiveWalletId =
        TransactionFormActions.resolveEffectiveWalletId(_walletId, ref, wallets) ?? 1;
    final List<CategoryModel> modeCategories =
        allCategories.where((CategoryModel c) => c.type == _trxType).toList();
    final int? effectiveCategoryId =
        modeCategories.any((CategoryModel c) => c.id == _categoryId)
            ? _categoryId
            : (modeCategories.isNotEmpty ? modeCategories.first.id : null);
    final bool isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bool isEditing = widget.editingItem != null;
    final bool needsCategory = _trxType == 'EXPENSE' || _trxType == 'INCOME';
    final List<String> noteSuggestions = ref
            .watch(
              transactionNoteSuggestionsProvider(
                (
                  trxType: _trxType,
                  categoryId: needsCategory ? effectiveCategoryId : null,
                ),
              ),
            )
            .valueOrNull ??
        const <String>[];
    final bool hasValidWallet = wallets.isNotEmpty;
    final bool readyToSave =
        isEditing || (hasValidWallet && (!needsCategory || effectiveCategoryId != null));
    final int existingReceivable =
        TransactionFormActions.existingReceivableAmount(widget.editingItem);

    Future<void> onSave({bool continueNext = false}) => _guardSubmit(() async {
          final bool ok = await TransactionFormActions.submitTransaction(
            context: context, ref: ref, l10n: l10n, editingItem: widget.editingItem,
            trxType: _trxType, wallets: wallets, categories: allCategories,
            explicitWalletId: _walletId, explicitCategoryId: _categoryId,
            totalWalletAmount: _totalWalletAmount, trxDate: _trxDate,
            includeTime: _hasExplicitTime,
            note: _noteController.text,
            description: _descriptionController.text,
            isSplitTalangan: _isSplitTalangan,
            friendShareAmount: _totalFriendShare,
            splitShares:
                _isSplitTalangan ? _splitShares : const <SplitShareItemModel>[],
            contactId: _contactId,
            newContactName: _contactNameController.text, dueDate: _dueDate,
            pendingReceiptTempPath: _pendingReceiptTempPath,
            removeExistingReceipt: _removeExistingReceipt,
            closeAfterSave: !continueNext,
            makeRecurring: _makeRecurring,
            tagIds: _selectedTagIds.toList(),
          );
          if (ok && continueNext && mounted) {
            _resetFormForNextEntry();
          }
          return ok;
        });

    void onSaveOrNext() => _handleNumpadSubmit(
          l10n: l10n,
          hasValidWallet: hasValidWallet,
          readyToSave: readyToSave,
          onSave: () => onSave(continueNext: false),
        );

    void onSaveAndContinue() => _handleNumpadSubmit(
          l10n: l10n,
          hasValidWallet: hasValidWallet,
          readyToSave: readyToSave,
          onSave: () => onSave(continueNext: true),
        );

    final bool isLocked = widget.editingItem?.hasInstallments ?? false;
    final int? lockedContactId = widget.editingItem?.contactId ??
        widget.editingItem?.splitShares
            .where((SplitShareItemModel s) => s.contactId != null)
            .firstOrNull
            ?.contactId;

    return Scaffold(
      appBar: TransactionFormAppBar(
        isEditing: isEditing,
        isSubmitting: _isSubmitting,
        readyToSave: readyToSave,
        editingFriendShare: _editingFriendShare,
        isLocked: isLocked,
        onSaveOrNext: onSaveOrNext,
        onSaveAndContinue: isEditing ? null : onSaveAndContinue,
        onOpenTemplates: isEditing
            ? null
            : () => _openTemplatesSheet(
                  wallets: wallets,
                  categories: allCategories,
                  effectiveWalletId: effectiveWalletId,
                  effectiveCategoryId: effectiveCategoryId,
                ),
        onDelete: (isEditing && !isLocked)
            ? () => _guardSubmit(() => TransactionFormActions.deleteTransaction(
                  context: context, ref: ref, l10n: l10n, item: widget.editingItem!,
                ))
            : null,
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: TransactionFormBody(
                l10n: l10n, isEditing: isEditing, trxType: _trxType,
                isLocked: isLocked,
                onOpenLinkedContact: (isLocked && lockedContactId != null)
                    ? () {
                        final NavigatorState nav = Navigator.of(context);
                        nav.pop();
                        AppMotion.pushPage<void>(
                          nav.context,
                          builder: (_) => ContactDetailScreen(
                            contactId: lockedContactId,
                          ),
                        );
                      }
                    : null,
                totalWalletAmount: _totalWalletAmount, trxDate: _trxDate,
                hasExplicitTime: _hasExplicitTime,
                makeRecurring: _makeRecurring,
                onToggleMakeRecurring: () =>
                    setState(() => _makeRecurring = !_makeRecurring),
                availableTags: availableTags,
                selectedTagIds: _selectedTagIds,
                onToggleTag: (int tagId) => setState(() {
                  if (_selectedTagIds.contains(tagId)) {
                    _selectedTagIds.remove(tagId);
                  } else {
                    _selectedTagIds.add(tagId);
                  }
                }),
                onCreateTag: (String name) async {
                  final TagModel created =
                      await ref.read(tagsProvider.notifier).createTag(
                            name: name,
                          );
                  if (mounted) {
                    setState(() => _selectedTagIds.add(created.id));
                  }
                },
                activePanel: _activePanel, editingFriendShare: _editingFriendShare,
                wallets: wallets, effectiveWalletId: effectiveWalletId,
                modeCategories: modeCategories, effectiveCategoryId: effectiveCategoryId,
                contacts: contacts, selectedContactId: _contactId,
                contactNameController: _contactNameController, dueDate: _dueDate,
                fallbackWalletName: widget.editingItem?.walletName,
                isSplitTalangan: _isSplitTalangan,
                splitShares: _splitShares,
                activeSplitIndex: _activeSplitIndex,
                splitSectionKey: _splitSectionKey,
                isAutoEqualWithMe: _splitAutoEqualWithMe,
                isAutoFriendsOnly: _splitAutoFriendsOnly,
                existingReceivableAmount: existingReceivable,
                noteFieldKey: _noteFieldKey, noteController: _noteController,
                noteFocusNode: _noteFocusNode, noteSuggestions: noteSuggestions,
                descriptionController: _descriptionController,
                descriptionFocusNode: _descriptionFocusNode,
                existingReceiptFileName: widget.editingItem?.receiptImagePath,
                pendingReceiptTempPath: _pendingReceiptTempPath,
                removeExistingReceipt: _removeExistingReceipt,
                onTapVoiceInput: () =>
                    _triggerSmartInput(TransactionQuickInputAction.voice),
                onTapReceiptScan: () =>
                    _triggerSmartInput(TransactionQuickInputAction.receipt),
                onRemoveReceiptPhoto: () => setState(() {
                  _pendingReceiptTempPath = null;
                  _removeExistingReceipt = true;
                }),
                onReplaceReceiptPhoto: _handleReplaceReceiptPhoto,
                onSelectMode: _selectMode,
                onOpenTransfer: () {
                  final NavigatorState nav = Navigator.of(context);
                  nav.pop();
                  WalletTransferSheet.show(
                    nav.context,
                    wallets: wallets,
                    initialSourceWalletId: effectiveWalletId,
                  );
                },
                onFocusTotalAmount: () => _openInputPanel(TransactionInputPanel.numpad),
                onPickTrxDate: () => _pickDate(isDueDate: false),
                onPickTrxTime: _pickTrxTime,
                onSelectQuickDate: (DateTime d) => setState(
                  () => _trxDate = DateFormatter.combineDateAndTime(
                    d,
                    _trxDate.hour,
                    _trxDate.minute,
                  ),
                ),
                onTapWalletField: () => _openInputPanel(TransactionInputPanel.wallet),
                onTapCategoryField: () => _openInputPanel(TransactionInputPanel.category),
                onSelectContact: (int? id) => setState(() => _contactId = id),
                onPickDueDate: () => _pickDate(isDueDate: true),
                onClearDueDate: () => setState(() => _dueDate = null),
                onApplyAutoNetting: ({required bool nonCashOnly}) => _guardSubmit(
                  () => TransactionFormActions.applyAutoNetting(
                    context: context, ref: ref, l10n: l10n, wallets: wallets,
                    explicitWalletId: _walletId, contactId: _contactId,
                    trxType: _trxType, amount: _totalWalletAmount,
                    trxDate: _trxDate, note: _noteController.text,
                    dueDate: _dueDate, nonCashOnly: nonCashOnly,
                  ),
                ),
                onCloseNoteToNumpad: () {
                  _noteFocusNode.unfocus();
                  _descriptionFocusNode.unfocus();
                  setState(() => _activePanel = TransactionInputPanel.numpad);
                },
                onToggleSplit: _toggleSplit,
                onSelectSplitAmountInput: (int idx) {
                  FocusScope.of(context).unfocus();
                  setState(() {
                    _activeSplitIndex = _activeSplitIndex == idx ? null : idx;
                    _activePanel = TransactionInputPanel.numpad;
                  });
                  if (_activeSplitIndex != null) {
                    _scrollSplitSectionIntoView();
                  }
                },
                onSelectSplitContact: (int idx, int? cId, String cName) {
                  if (idx >= _splitShares.length) return;
                  setState(() {
                    _splitShares[idx] = _splitShares[idx].copyWith(
                      contactId: cId,
                      contactName: cName,
                    );
                  });
                },
                onAddSplitRow: () {
                  setState(() {
                    _splitShares.add(const SplitShareItemModel());
                    if (_splitAutoEqualWithMe) {
                      _applyEqualSplit(includeMe: true);
                    } else if (_splitAutoFriendsOnly) {
                      _applyEqualSplit(includeMe: false);
                    }
                  });
                  _scrollSplitSectionIntoView();
                },
                onRemoveSplitRow: (int idx) {
                  if (_splitShares.length <= 1 || idx >= _splitShares.length) {
                    return;
                  }
                  setState(() {
                    _splitShares.removeAt(idx);
                    if (_activeSplitIndex == idx) {
                      _activeSplitIndex = null;
                    } else if (_activeSplitIndex != null &&
                        _activeSplitIndex! > idx) {
                      _activeSplitIndex = _activeSplitIndex! - 1;
                    }
                    if (_splitAutoEqualWithMe) {
                      _applyEqualSplit(includeMe: true);
                    } else if (_splitAutoFriendsOnly) {
                      _applyEqualSplit(includeMe: false);
                    }
                  });
                },
                onSplitEqualWithMe: () => setState(() {
                  _splitAutoEqualWithMe = true;
                  _splitAutoFriendsOnly = false;
                  _applyEqualSplit(includeMe: true);
                }),
                onSplitEqualFriendsOnly: () => setState(() {
                  _splitAutoEqualWithMe = false;
                  _splitAutoFriendsOnly = true;
                  _applyEqualSplit(includeMe: false);
                }),
                onAddContactForIndex: _addNewContactForSplit,
              ),
            ),
            if (!isKeyboardOpen && !isLocked)
              TransactionBottomPanel(
                activePanel: _activePanel,
                numpadKey: ValueKey<int?>(_activeSplitIndex),
                amount: (_activeSplitIndex != null &&
                        _activeSplitIndex! < _splitShares.length)
                    ? _splitShares[_activeSplitIndex!].amount
                    : _totalWalletAmount,
                onAmountChanged: _onAmountChanged,
                numpadContextBanner: (_activeSplitIndex != null &&
                        _activeSplitIndex! < _splitShares.length)
                    ? l10n.splitEditingContextBanner(
                        _splitShares[_activeSplitIndex!].contactName.isNotEmpty
                            ? _splitShares[_activeSplitIndex!].contactName
                            : '${l10n.selectContactLabel} #${_activeSplitIndex! + 1}',
                        CurrencyFormatter.format(
                          (_totalWalletAmount - _totalFriendShare)
                              .clamp(0, _totalWalletAmount),
                        ),
                      )
                    : null,
                numpadSubmitLabel: _editingFriendShare
                    ? l10n.doneStepBtn
                    : (readyToSave ? l10n.save : l10n.nextStepBtn),
                onSubmit: _isSubmitting ? null : onSaveOrNext,
                wallets: wallets,
                selectedWalletId: effectiveWalletId,
                onSelectWallet: (int id) => setState(() {
                  _walletId = id;
                  _activePanel = TransactionInputPanel.numpad;
                }),
                categories: modeCategories,
                selectedCategoryId: effectiveCategoryId,
                onSelectCategory: (int id) {
                  setState(() {
                    _categoryId = id;
                    _activePanel = TransactionInputPanel.numpad;
                  });
                },
                onClosePickerToNumpad: () =>
                    setState(() => _activePanel = TransactionInputPanel.numpad),
              ),
          ],
        ),
      ),
    );
  }
}
