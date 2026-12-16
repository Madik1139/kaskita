import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/models/settings_models.dart';
import '../../../settings/providers/ai_config_provider.dart';
import '../../../wallets/models/category_model.dart';
import '../../../wallets/models/wallet_model.dart';
import '../../domain/voice_transaction_parser.dart';
import '../../models/smart_input_result.dart';
import '../../models/transaction_model.dart';
import '../../providers/smart_input_provider.dart';

/// Modal Bottom Sheet untuk mencatat transaksi lewat suara (Speech-to-Text)
/// lengkap dengan pratinjau hasil deteksi otomatis sebelum diterapkan ke form.
class VoiceInputSheet extends ConsumerStatefulWidget {
  const VoiceInputSheet({
    required this.wallets,
    required this.categories,
    required this.contacts,
    super.key,
  });

  final List<WalletModel> wallets;
  final List<CategoryModel> categories;
  final List<ContactOptionModel> contacts;

  static Future<SmartInputResult?> show(
    BuildContext context, {
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required List<ContactOptionModel> contacts,
  }) {
    return AppMotion.showSmoothBottomSheet<SmartInputResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => VoiceInputSheet(
        wallets: wallets,
        categories: categories,
        contacts: contacts,
      ),
    );
  }

  @override
  ConsumerState<VoiceInputSheet> createState() => _VoiceInputSheetState();
}

class _VoiceInputSheetState extends ConsumerState<VoiceInputSheet> {
  String _transcript = '';
  SmartInputResult _parsed = const SmartInputResult();
  bool _isListening = false;
  bool _isAnalyzingAi = false;
  bool _isApplying = false;
  Future<void>? _activeAiRefinementFuture;
  String? _aiFallbackNotice;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _startListening();
      }
    });
  }

  @override
  void dispose() {
    ref.read(voiceInputServiceProvider).cancelListening();
    super.dispose();
  }

  Future<void> _startListening() async {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    setState(() {
      _errorMessage = null;
      _isListening = true;
    });
    try {
      await ref.read(voiceInputServiceProvider).startListening(
            languageCode: langCode,
            onResult: (String words, bool isFinal) {
              if (!mounted) return;
              final SmartInputResult nextParsed = VoiceTransactionParser.parse(
                words,
                categories: widget.categories,
                contacts: widget.contacts,
              );
              setState(() {
                _transcript = words;
                _parsed = nextParsed;
                _aiFallbackNotice = null;
                if (isFinal) {
                  _isListening = false;
                }
              });
              if (isFinal && words.trim().isNotEmpty) {
                _refineWithGeminiIfEnabled(words);
              }
            },
            onStatus: (String status) {
              if (!mounted) return;
              if (status == 'done' || status == 'notListening') {
                setState(() => _isListening = false);
              }
            },
            onError: (_) {
              if (!mounted) return;
              setState(() {
                _isListening = false;
                if (_transcript.trim().isEmpty) {
                  _errorMessage = l10n.errVoiceInputUnavailable;
                }
              });
            },
          );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _errorMessage = AppException.resolveError(error, l10n);
      });
    }
  }

  Future<void> _stopListening() async {
    await ref.read(voiceInputServiceProvider).stopListening();
    if (!mounted) return;
    setState(() => _isListening = false);
    if (_activeAiRefinementFuture != null) {
      await _activeAiRefinementFuture;
      return;
    }
    if (_transcript.trim().isNotEmpty && !_parsed.parsedByAi) {
      await _refineWithGeminiIfEnabled(_transcript);
    }
  }

  Future<void> _refineWithGeminiIfEnabled(String transcript) {
    if (_activeAiRefinementFuture != null) {
      return _activeAiRefinementFuture!;
    }
    final Future<void> task = _runGeminiRefinement(transcript);
    _activeAiRefinementFuture = task;
    return task.whenComplete(() {
      if (identical(_activeAiRefinementFuture, task)) {
        _activeAiRefinementFuture = null;
      }
    });
  }

  Future<void> _runGeminiRefinement(String transcript) async {
    AiConfigModel? aiConfig = ref.read(aiConfigProvider).valueOrNull;
    if (aiConfig == null) {
      try {
        aiConfig = await ref.read(aiConfigProvider.future);
      } catch (_) {
        aiConfig = null;
      }
    }
    if (aiConfig == null || !aiConfig.isActive) {
      return;
    }
    final String? apiKey = await ref.read(aiConfigServiceProvider).getApiKey();
    if (apiKey == null || apiKey.isEmpty || !mounted) {
      return;
    }
    final String langCode = context.currentLanguageCode;
    final AppLocalizations l10n = context.l10n;
    setState(() {
      _isAnalyzingAi = true;
      _aiFallbackNotice = null;
    });
    try {
      final SmartInputResult aiResult = await ref
          .read(geminiTransactionAiServiceProvider)
          .parseVoiceTranscript(
            apiKey: apiKey,
            model: aiConfig.model,
            transcript: transcript,
            wallets: widget.wallets,
            categories: widget.categories,
            contacts: widget.contacts,
            referenceDate: DateTime.now(),
            languageCode: langCode,
          );
      if (mounted) {
        setState(() {
          _parsed = aiResult;
          _isAnalyzingAi = false;
        });
      }
    } catch (error) {
      if (mounted) {
        final String notice = (error is AppException &&
                (error.code == AppErrorCode.aiApiKeyInvalid ||
                    error.code == AppErrorCode.aiRateLimited))
            ? error.toLocalizedMessage(l10n)
            : l10n.aiFallbackOfflineNotice;
        setState(() {
          _isAnalyzingAi = false;
          _aiFallbackNotice = notice;
        });
      }
    }
  }

  Future<void> _retry() async {
    await ref.read(voiceInputServiceProvider).cancelListening();
    if (!mounted) return;
    setState(() {
      _transcript = '';
      _parsed = const SmartInputResult();
      _errorMessage = null;
      _aiFallbackNotice = null;
    });
    await _startListening();
  }

  String _modeLabel(AppLocalizations l10n, String? trxType) {
    switch (trxType) {
      case 'INCOME':
        return l10n.modeIncome;
      case 'RECEIVABLE_OUT':
        return l10n.modeReceivable;
      case 'DEBT_IN':
        return l10n.modePayable;
      default:
        return l10n.modeExpense;
    }
  }

  String? _resolveCategoryName(AppLocalizations l10n, int? categoryId) {
    if (categoryId == null) return null;
    for (final CategoryModel cat in widget.categories) {
      if (cat.id == categoryId) {
        return LocalizationHelper.localizeCategoryName(cat.name, l10n);
      }
    }
    return null;
  }

  String? _resolveWalletName(AppLocalizations l10n, int? walletId) {
    if (walletId == null) return null;
    for (final WalletModel w in widget.wallets) {
      if (w.id == walletId) {
        return LocalizationHelper.localizeWalletName(w.name, l10n);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String langCode = context.currentLanguageCode;
    final Color accent = AppColors.accent(context);
    final Color border = AppColors.border(context);
    final bool aiEnabled =
        ref.watch(aiConfigProvider).valueOrNull?.isActive ?? false;
    final bool showAiBadge =
        _parsed.parsedByAi || (aiEnabled && _aiFallbackNotice == null);
    final String? matchedWalletName =
        _resolveWalletName(l10n, _parsed.matchedWalletId);
    final String? matchedCategoryName =
        _resolveCategoryName(l10n, _parsed.matchedCategoryId);
    final bool canApply = _transcript.trim().isNotEmpty && !_isAnalyzingAi;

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
                color: border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        l10n.voiceInputSheetTitle,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: showAiBadge
                          ? l10n.aiStatusBadgeActive
                          : l10n.aiStatusBadgeOffline,
                      variant: showAiBadge
                          ? BadgeVariant.positive
                          : BadgeVariant.neutral,
                      compact: true,
                    ),
                  ],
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
          Center(
            child: Semantics(
              button: true,
              label: _isListening ? l10n.voiceStopBtn : l10n.voiceStartBtn,
              child: InkWell(
                key: const Key('voice_mic_toggle_btn'),
                onTap: _isAnalyzingAi
                    ? null
                    : (_isListening ? _stopListening : _startListening),
                customBorder: const CircleBorder(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isListening
                        ? AppColors.negative(context).withValues(alpha: 0.14)
                        : accent.withValues(alpha: 0.12),
                    border: Border.all(
                      color:
                          _isListening ? AppColors.negative(context) : accent,
                      width: _isListening ? 2.5 : 1.5,
                    ),
                  ),
                  child: Icon(
                    _isListening ? LucideIcons.square : LucideIcons.mic,
                    size: 28,
                    color: _isListening ? AppColors.negative(context) : accent,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _isListening ? l10n.voiceListeningStatus : l10n.voiceIdleStatus,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.voiceExampleHint,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (_errorMessage != null) ...<Widget>[
            const SizedBox(height: 10),
            TactileCard(
              backgroundColor:
                  AppColors.negative(context).withValues(alpha: 0.08),
              borderColor: AppColors.negative(context),
              padding: const EdgeInsets.all(10),
              child: Text(
                _errorMessage!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.negative(context),
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TactileCard(
            backgroundColor: AppColors.surfaceSecondary(context),
            padding: const EdgeInsets.all(12),
            child: Text(
              _transcript.isNotEmpty
                  ? _transcript
                  : l10n.voiceTranscriptPlaceholder,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight:
                        _transcript.isNotEmpty ? FontWeight.w600 : FontWeight.w400,
                    color: _transcript.isNotEmpty
                        ? AppColors.textPrimary(context)
                        : AppColors.textSecondary(context),
                  ),
            ),
          ),
          if (_isAnalyzingAi) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.aiAnalyzingStatus,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                ),
              ],
            ),
          ],
          if (_aiFallbackNotice != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _aiFallbackNotice!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (_transcript.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            TactileCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.voiceParsedPreviewTitle.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      StatusBadge(
                        label: _modeLabel(l10n, _parsed.trxType),
                        variant: _parsed.trxType == 'INCOME'
                            ? BadgeVariant.positive
                            : _parsed.trxType == 'EXPENSE'
                                ? BadgeVariant.negative
                                : BadgeVariant.mutation,
                      ),
                      if (matchedWalletName != null)
                        StatusBadge(label: matchedWalletName),
                      if (matchedCategoryName != null)
                        StatusBadge(label: matchedCategoryName),
                      if (_parsed.isSplitTalangan)
                        StatusBadge(
                          label: l10n.splitExpenseToggleTitle,
                          variant: BadgeVariant.warning,
                        ),
                      if (_parsed.matchedContactName != null)
                        StatusBadge(
                          label: _parsed.matchedContactName!,
                          variant: BadgeVariant.mutation,
                        ),
                      if (_parsed.trxDate != null)
                        StatusBadge(
                          label: DateFormatter.mediumDate(
                            _parsed.trxDate!,
                            localeCode: langCode,
                          ),
                        ),
                    ],
                  ),
                  if (_parsed.amount != null && _parsed.amount! > 0) ...<Widget>[
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: TabularCurrencyText(
                        amount: _parsed.amount!,
                        fontSize: 22,
                        semanticType: _parsed.trxType == 'INCOME'
                            ? CurrencySemanticType.positive
                            : _parsed.trxType == 'EXPENSE'
                                ? CurrencySemanticType.negative
                                : CurrencySemanticType.mutation,
                      ),
                    ),
                  ],
                  if (_parsed.note != null && _parsed.note!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      _parsed.note!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: (_isAnalyzingAi || _isApplying) ? null : _retry,
                  icon: const Icon(LucideIcons.rotateCcw, size: 16),
                  label: Text(l10n.voiceRetryBtn),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  key: const Key('voice_apply_btn'),
                  onPressed: (canApply && !_isAnalyzingAi && !_isApplying)
                      ? () async {
                          setState(() => _isApplying = true);
                          try {
                            await _stopListening();
                            if (context.mounted) {
                              Navigator.of(context).pop(_parsed);
                            }
                          } finally {
                            if (mounted) {
                              setState(() => _isApplying = false);
                            }
                          }
                        }
                      : null,
                  icon: (_isAnalyzingAi || _isApplying)
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(LucideIcons.check, size: 16),
                  label: Text(l10n.applyToFormBtn),
                ),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}
