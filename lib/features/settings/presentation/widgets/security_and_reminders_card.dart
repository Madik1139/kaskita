import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../models/settings_models.dart';
import '../../providers/settings_provider.dart';
import 'pin_lock_and_setup_views.dart';

/// Kartu Keamanan Aplikasi (PIN & Biometrik), Pengingat Jatuh Tempo,
/// serta Pengingat Catat Harian 2 jadwal (Siang & Malam).
class SecurityAndRemindersCard extends ConsumerWidget {
  const SecurityAndRemindersCard({
    required this.config,
    required this.isBusy,
    required this.langCode,
    required this.runWithFeedback,
    super.key,
  });

  final AppSecurityConfigModel config;
  final bool isBusy;
  final String langCode;
  final Future<void> Function(
    String actionKey,
    Future<void> Function() action,
  ) runWithFeedback;

  String _formatAutoLockGraceLabel(AppLocalizations l10n, int seconds) {
    if (seconds <= 0) {
      return l10n.autoLockGraceImmediate;
    }
    if (seconds < 60) {
      return l10n.autoLockGraceSeconds(seconds);
    }
    return l10n.autoLockGraceMinutes(seconds ~/ 60);
  }

  String _formatHhMm(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  Future<void> _pickAutoLockGraceSeconds(
    BuildContext context,
    WidgetRef ref,
    int currentSeconds,
  ) async {
    final AppLocalizations l10n = context.l10n;
    final int? selected = await AppMotion.showSmoothDialog<int>(
      context: context,
      builder: (BuildContext ctx) => SimpleDialog(
        title: Text(l10n.autoLockGraceTitle),
        children: AppConstants.supportedAppLockGraceSeconds.map((int sec) {
          final bool isSelected = sec == currentSeconds;
          return ListTile(
            dense: true,
            leading: Icon(
              isSelected ? LucideIcons.circleCheck : LucideIcons.circle,
              size: 18,
              color: isSelected
                  ? AppColors.accent(ctx)
                  : AppColors.textSecondary(ctx),
            ),
            title: Text(
              _formatAutoLockGraceLabel(l10n, sec),
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            onTap: () => Navigator.of(ctx).pop(sec),
          );
        }).toList(),
      ),
    );
    if (selected == null || selected == currentSeconds || !context.mounted) {
      return;
    }
    await runWithFeedback('auto_lock_grace', () async {
      await ref
          .read(settingsProvider.notifier)
          .saveAutoLockGraceSeconds(selected);
    });
  }

  Future<void> _pickSlotTime(
    BuildContext context,
    WidgetRef ref, {
    required bool isMidday,
    required int currentHour,
    required int currentMinute,
  }) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: currentHour, minute: currentMinute),
    );
    if (picked == null || !context.mounted) {
      return;
    }
    final String formatted = _formatHhMm(picked.hour, picked.minute);
    final String slotLabel = isMidday
        ? context.l10n.dailyReminderMiddayTitle
        : context.l10n.dailyReminderEveningTitle;
    await runWithFeedback(
      isMidday ? 'daily_reminder_midday_time' : 'daily_reminder_evening_time',
      () async {
        if (isMidday) {
          await ref
              .read(settingsProvider.notifier)
              .setDailyReminderMiddayTime(picked.hour, picked.minute, langCode);
        } else {
          await ref
              .read(settingsProvider.notifier)
              .setDailyReminderTime(picked.hour, picked.minute, langCode);
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.l10n.dailyReminderSlotScheduledMsg(
                  slotLabel,
                  formatted,
                ),
              ),
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    return TactileCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          SwitchListTile(
            secondary: Icon(
              LucideIcons.shieldCheck,
              size: 20,
              color: AppColors.accent(context),
            ),
            title: Text(
              l10n.appLockToggleTitle,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              l10n.appLockToggleSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            value: config.appLockEnabled,
            onChanged: (bool val) async {
              if (val) {
                await PinSetupSheet.show(context);
                return;
              }
              if (await PinVerifySheet.show(context) != true ||
                  !context.mounted) {
                return;
              }
              await runWithFeedback('disable_pin', () async {
                await ref.read(settingsProvider.notifier).disablePinLock();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.pinDisabledMsg)),
                  );
                }
              });
            },
          ),
          if (config.appLockEnabled) ...<Widget>[
            const Divider(),
            ListTile(
              dense: true,
              leading: const Icon(LucideIcons.keyRound, size: 18),
              title: Text(l10n.changePinAction),
              trailing: const Icon(LucideIcons.chevronRight, size: 16),
              onTap: () async {
                if (await PinVerifySheet.show(context) == true &&
                    context.mounted) {
                  await PinSetupSheet.show(context);
                }
              },
            ),
            const Divider(),
            ListTile(
              dense: true,
              leading: const Icon(LucideIcons.timer, size: 18),
              title: Text(l10n.autoLockGraceTitle),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    _formatAutoLockGraceLabel(
                      l10n,
                      config.autoLockGraceSeconds,
                    ),
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 4),
                  const Icon(LucideIcons.chevronRight, size: 16),
                ],
              ),
              onTap: isBusy
                  ? null
                  : () => _pickAutoLockGraceSeconds(
                        context,
                        ref,
                        config.autoLockGraceSeconds,
                      ),
            ),
          ],
          const Divider(),
          SwitchListTile(
            secondary: Icon(
              LucideIcons.bellRing,
              size: 20,
              color: AppColors.warning(context),
            ),
            title: Text(
              l10n.dueReminderToggleTitle,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              l10n.dueReminderToggleSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            value: config.dueRemindersEnabled,
            onChanged: (bool val) => runWithFeedback('reminders', () async {
              final int count = await ref
                  .read(settingsProvider.notifier)
                  .setAndSyncReminders(val, langCode);
              if (val && context.mounted) {
                final bool granted = ref
                    .read(notificationReminderServiceProvider)
                    .isPermissionGranted;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      granted
                          ? l10n.remindersScheduledMsg(count)
                          : l10n.notificationPermissionDeniedMsg,
                    ),
                  ),
                );
              }
            }),
          ),
          const Divider(),
          SwitchListTile(
            secondary: Icon(
              LucideIcons.clock,
              size: 20,
              color: AppColors.accent(context),
            ),
            title: Text(
              l10n.dailyReminderToggleTitle,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              l10n.dailyReminderToggleSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            value: config.dailyReminderEnabled,
            onChanged: (bool val) =>
                runWithFeedback('daily_reminder', () async {
              final bool granted = await ref
                  .read(settingsProvider.notifier)
                  .setDailyReminder(val, langCode);
              if (val && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      granted
                          ? l10n.dailyReminderEnabledMsg
                          : l10n.notificationPermissionDeniedMsg,
                    ),
                  ),
                );
              }
            }),
          ),
          if (config.dailyReminderEnabled) ...<Widget>[
            const Divider(),
            _DailyReminderSlotRow(
              icon: LucideIcons.sun,
              iconColor: AppColors.warning(context),
              label: l10n.dailyReminderMiddayTitle,
              timeLabel: _formatHhMm(
                config.dailyReminderMiddayHour,
                config.dailyReminderMiddayMinute,
              ),
              enabled: config.dailyReminderMiddayEnabled,
              isBusy: isBusy,
              onToggle: (bool val) =>
                  runWithFeedback('daily_reminder_midday_toggle', () async {
                final bool granted = await ref
                    .read(settingsProvider.notifier)
                    .setDailyReminderMiddayEnabled(val, langCode);
                if (val && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        granted
                            ? l10n.dailyReminderSlotScheduledMsg(
                                l10n.dailyReminderMiddayTitle,
                                _formatHhMm(
                                  config.dailyReminderMiddayHour,
                                  config.dailyReminderMiddayMinute,
                                ),
                              )
                            : l10n.notificationPermissionDeniedMsg,
                      ),
                    ),
                  );
                }
              }),
              onPickTime: () => _pickSlotTime(
                context,
                ref,
                isMidday: true,
                currentHour: config.dailyReminderMiddayHour,
                currentMinute: config.dailyReminderMiddayMinute,
              ),
            ),
            const Divider(),
            _DailyReminderSlotRow(
              icon: LucideIcons.moon,
              iconColor: AppColors.accent(context),
              label: l10n.dailyReminderEveningTitle,
              timeLabel: _formatHhMm(
                config.dailyReminderHour,
                config.dailyReminderMinute,
              ),
              enabled: config.dailyReminderEveningEnabled,
              isBusy: isBusy,
              onToggle: (bool val) =>
                  runWithFeedback('daily_reminder_evening_toggle', () async {
                final bool granted = await ref
                    .read(settingsProvider.notifier)
                    .setDailyReminderEveningEnabled(val, langCode);
                if (val && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        granted
                            ? l10n.dailyReminderSlotScheduledMsg(
                                l10n.dailyReminderEveningTitle,
                                _formatHhMm(
                                  config.dailyReminderHour,
                                  config.dailyReminderMinute,
                                ),
                              )
                            : l10n.notificationPermissionDeniedMsg,
                      ),
                    ),
                  );
                }
              }),
              onPickTime: () => _pickSlotTime(
                context,
                ref,
                isMidday: false,
                currentHour: config.dailyReminderHour,
                currentMinute: config.dailyReminderMinute,
              ),
            ),
          ],
          const Divider(),
          SwitchListTile(
            key: const Key('quick_shortcut_notification_switch'),
            secondary: Icon(
              LucideIcons.zap,
              size: 20,
              color: AppColors.accent(context),
            ),
            title: Text(
              l10n.quickShortcutToggleTitle,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              l10n.quickShortcutToggleSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            value: config.quickShortcutEnabled,
            onChanged: isBusy
                ? null
                : (bool val) =>
                    runWithFeedback('quick_shortcut_toggle', () async {
                      final bool ok = await ref
                          .read(settingsProvider.notifier)
                          .setQuickShortcutEnabled(val, langCode);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              val
                                  ? (ok
                                      ? l10n.quickShortcutEnabledMsg
                                      : l10n.notificationPermissionDeniedMsg)
                                  : l10n.quickShortcutDisabledMsg,
                            ),
                          ),
                        );
                      }
                    }),
          ),
        ],
      ),
    );
  }
}

class _DailyReminderSlotRow extends StatelessWidget {
  const _DailyReminderSlotRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.timeLabel,
    required this.enabled,
    required this.isBusy,
    required this.onToggle,
    required this.onPickTime,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String timeLabel;
  final bool enabled;
  final bool isBusy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final BorderRadius pillRadius = BorderRadius.circular(8);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
      child: Row(
        children: <Widget>[
          Icon(
            icon,
            size: 17,
            color: enabled ? iconColor : AppColors.textSecondary(context),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: enabled
                        ? AppColors.textPrimary(context)
                        : AppColors.textSecondary(context),
                  ),
            ),
          ),
          Material(
            color: Colors.transparent,
            borderRadius: pillRadius,
            child: Ink(
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary(context),
                borderRadius: pillRadius,
                border: Border.all(
                  color: enabled
                      ? AppColors.inputBorder(context)
                      : AppColors.border(context),
                ),
              ),
              child: InkWell(
                borderRadius: pillRadius,
                onTap: (isBusy || !enabled) ? null : onPickTime,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        timeLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: enabled
                                  ? AppColors.textPrimary(context)
                                  : AppColors.textSecondary(context),
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        LucideIcons.clock,
                        size: 12,
                        color: AppColors.textSecondary(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Switch(
            value: enabled,
            onChanged: isBusy ? null : onToggle,
          ),
        ],
      ),
    );
  }
}
