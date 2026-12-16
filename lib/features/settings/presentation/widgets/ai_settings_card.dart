import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/settings_models.dart';
import '../../providers/ai_config_provider.dart';
import 'ai_api_key_setup_sheet.dart';

export 'ai_api_key_setup_sheet.dart';

/// Kartu pengaturan Asisten AI (Gemini BYOK) pada Tab Pengaturan.
class AiSettingsCard extends ConsumerWidget {
  const AiSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<AiConfigModel> aiAsync = ref.watch(aiConfigProvider);

    return aiAsync.when(
      loading: () => const TactileCard(
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      error: (Object err, StackTrace _) => TactileCard(
        child: Row(
          children: <Widget>[
            Expanded(child: Text(AppException.resolveError(err, l10n))),
            TextButton(
              onPressed: () => ref.read(aiConfigProvider.notifier).refresh(),
              child: Text(l10n.tryAgainBtn),
            ),
          ],
        ),
      ),
      data: (AiConfigModel config) => TactileCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: <Widget>[
            SwitchListTile(
              key: const Key('ai_byok_toggle_switch'),
              secondary: Icon(
                LucideIcons.sparkles,
                size: 20,
                color: config.isActive
                    ? AppColors.accent(context)
                    : AppColors.textSecondary(context),
              ),
              title: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.aiAssistantToggleTitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  StatusBadge(
                    label: config.isActive
                        ? l10n.aiStatusBadgeActive
                        : l10n.aiStatusBadgeOffline,
                    variant: config.isActive
                        ? BadgeVariant.positive
                        : BadgeVariant.neutral,
                    compact: true,
                  ),
                ],
              ),
              subtitle: Text(
                l10n.aiAssistantToggleSubtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              value: config.isActive,
              onChanged: (bool nextVal) async {
                if (nextVal && !config.hasApiKey) {
                  await AiApiKeySetupSheet.show(context, config: config);
                  return;
                }
                try {
                  await ref.read(aiConfigProvider.notifier).setEnabled(nextVal);
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(AppException.resolveError(error, l10n)),
                      ),
                    );
                  }
                }
              },
            ),
            const Divider(),
            ListTile(
              key: const Key('ai_byok_setup_tile'),
              dense: true,
              leading: Icon(
                LucideIcons.keyRound,
                size: 18,
                color: config.hasApiKey
                    ? AppColors.positive(context)
                    : AppColors.warning(context),
              ),
              title: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.aiApiKeyTitle,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 6),
                  StatusBadge(
                    key: const Key('ai_key_status_badge'),
                    label: config.hasApiKey
                        ? l10n.aiKeyStatusSavedBadge
                        : l10n.aiKeyStatusMissingBadge,
                    variant: config.hasApiKey
                        ? BadgeVariant.positive
                        : BadgeVariant.warning,
                    compact: true,
                  ),
                ],
              ),
              subtitle: Text(
                config.hasApiKey
                    ? '${config.maskedApiKey} • ${config.model}'
                    : l10n.aiApiKeyNotConfigured,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              trailing: const Icon(LucideIcons.chevronRight, size: 16),
              onTap: () => AiApiKeySetupSheet.show(context, config: config),
            ),
          ],
        ),
      ),
    );
  }
}
