import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/settings_models.dart';
import '../../providers/ai_config_provider.dart';

/// Modal Bottom Sheet untuk memasukkan, memverifikasi, melihat status,
/// memilih model, atau menghapus Gemini API Key (BYOK).
class AiApiKeySetupSheet extends ConsumerStatefulWidget {
  const AiApiKeySetupSheet({
    required this.config,
    super.key,
  });

  final AiConfigModel config;

  static Future<void> show(
    BuildContext context, {
    required AiConfigModel config,
  }) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AiApiKeySetupSheet(config: config),
    );
  }

  @override
  ConsumerState<AiApiKeySetupSheet> createState() => _AiApiKeySetupSheetState();
}

class _AiApiKeySetupSheetState extends ConsumerState<AiApiKeySetupSheet> {
  final TextEditingController _keyController = TextEditingController();
  late String _selectedModel;
  bool _obscureKey = true;
  bool _isBusy = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _selectedModel = widget.config.model;
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _saveAndVerify() async {
    final AppLocalizations l10n = context.l10n;
    final AiConfigModel currentConfig =
        ref.read(aiConfigProvider).valueOrNull ?? widget.config;
    final String rawKey = _keyController.text.trim();
    if (rawKey.isEmpty) {
      if (currentConfig.hasApiKey) {
        setState(() {
          _isBusy = true;
          _errorText = null;
        });
        try {
          if (_selectedModel != currentConfig.model) {
            await ref.read(aiConfigProvider.notifier).setModel(_selectedModel);
            if (mounted) {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.aiKeySavedMsg)),
              );
            }
            return;
          }
          final String? existingKey =
              await ref.read(aiConfigServiceProvider).getApiKey();
          if (existingKey == null || existingKey.trim().isEmpty) {
            if (mounted) {
              setState(() => _errorText = l10n.errAiApiKeyInvalid);
            }
            return;
          }
          await ref.read(aiConfigProvider.notifier).verifyAndSaveApiKey(
                apiKey: existingKey,
                model: _selectedModel,
              );
          if (mounted) {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.aiKeySavedMsg)),
            );
          }
        } catch (error) {
          if (mounted) {
            setState(() {
              _errorText = AppException.resolveError(error, l10n);
            });
          }
        } finally {
          if (mounted) {
            setState(() => _isBusy = false);
          }
        }
        return;
      }
      setState(() => _errorText = l10n.errAiApiKeyInvalid);
      return;
    }

    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      await ref.read(aiConfigProvider.notifier).verifyAndSaveApiKey(
            apiKey: rawKey,
            model: _selectedModel,
          );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.aiKeySavedMsg)),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorText = AppException.resolveError(error, l10n);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _deleteKey() async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await AppMotion.showSmoothDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.aiDeleteKeyBtn),
        content: Text(l10n.aiDeleteKeyConfirmSubtitle),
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
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      await ref.read(aiConfigProvider.notifier).clearApiKey();
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.aiKeyDeletedMsg)),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorText = AppException.resolveError(error, l10n));
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AiConfigModel currentConfig =
        ref.watch(aiConfigProvider).valueOrNull ?? widget.config;
    final bool hasApiKey = currentConfig.hasApiKey;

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
                Expanded(
                  child: Text(
                    l10n.aiSetupSheetTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: l10n.close,
                  onPressed: _isBusy ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TactileCard(
              key: const Key('ai_setup_status_banner'),
              padding: const EdgeInsets.all(10),
              backgroundColor: hasApiKey
                  ? AppColors.positiveBg(context)
                  : AppColors.warningBg(context),
              borderColor: (hasApiKey
                      ? AppColors.positive(context)
                      : AppColors.warning(context))
                  .withValues(alpha: 0.45),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      hasApiKey
                          ? LucideIcons.circleCheck
                          : LucideIcons.circleAlert,
                      size: 17,
                      color: hasApiKey
                          ? AppColors.positive(context)
                          : AppColors.warning(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          hasApiKey
                              ? l10n.aiKeySavedBannerTitle
                              : l10n.aiKeyMissingBannerTitle,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary(context),
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hasApiKey
                              ? l10n.aiKeySavedBannerSubtitle(
                                  currentConfig.maskedApiKey,
                                )
                              : l10n.aiKeyMissingBannerSubtitle,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textPrimary(context),
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('ai_api_key_input'),
              controller: _keyController,
              obscureText: _obscureKey,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: hasApiKey
                    ? l10n.aiApiKeyReplaceLabel
                    : l10n.aiApiKeyInputLabel,
                hintText: hasApiKey
                    ? currentConfig.maskedApiKey
                    : l10n.aiApiKeyInputHint,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(LucideIcons.keyRound, size: 18),
                suffixIcon: IconButton(
                  tooltip: l10n.aiApiKeyInputLabel,
                  onPressed: () => setState(() => _obscureKey = !_obscureKey),
                  icon: Icon(
                    _obscureKey ? LucideIcons.eye : LucideIcons.eyeOff,
                    size: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _isBusy
                    ? null
                    : () async {
                        try {
                          await ref
                              .read(aiConfigServiceProvider)
                              .openGoogleAiStudio();
                        } catch (error) {
                          if (mounted) {
                            setState(
                              () => _errorText =
                                  AppException.resolveError(error, l10n),
                            );
                          }
                        }
                      },
                icon: const Icon(LucideIcons.externalLink, size: 15),
                label: Text(l10n.aiGetFreeKeyBtn),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.aiModelLabel.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: AppConstants.supportedGeminiModels.map((String model) {
                return ChoiceChip(
                  label: Text(model),
                  selected: _selectedModel == model,
                  onSelected: _isBusy
                      ? null
                      : (_) => setState(() => _selectedModel = model),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TactileCard(
              backgroundColor: AppColors.surfaceSecondary(context),
              padding: const EdgeInsets.all(10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    LucideIcons.shieldCheck,
                    size: 17,
                    color: AppColors.accent(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.aiPrivacyNote,
                      style: Theme.of(context).textTheme.bodySmall,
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
                child: Text(
                  _errorText!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.negative(context),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                if (hasApiKey) ...<Widget>[
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.negative(context),
                    ),
                    onPressed: _isBusy ? null : _deleteKey,
                    icon: const Icon(LucideIcons.trash2, size: 16),
                    label: Text(l10n.aiDeleteKeyBtn),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('ai_save_key_btn'),
                    onPressed: _isBusy ? null : _saveAndVerify,
                    icon: _isBusy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.check, size: 16),
                    label: Text(
                      l10n.aiTestAndSaveBtn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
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
