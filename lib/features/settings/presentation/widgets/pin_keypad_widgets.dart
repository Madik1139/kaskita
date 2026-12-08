import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';

/// Indikator 6 digit PIN & Keypad angka bergaya Tactile Financial Ledger.
class PinDigitDots extends StatelessWidget {
  const PinDigitDots({
    required this.length,
    this.maxDigits = 6,
    super.key,
  });

  final int length;
  final int maxDigits;

  @override
  Widget build(BuildContext context) {
    final Color accent = AppColors.accent(context);
    final AppLocalizations l10n = context.l10n;
    return Semantics(
      label: l10n.pinDigitsEnteredSemantics(length, maxDigits),
      liveRegion: true,
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List<Widget>.generate(maxDigits, (int index) {
          final bool filled = index < length;
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 7),
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: filled ? accent : AppColors.surfaceSecondary(context),
              shape: BoxShape.circle,
              border: Border.all(
                color: filled ? accent : AppColors.inputBorder(context),
                width: 1.5,
              ),
            ),
          );
        }),
      ),
    );
  }
}

class TactilePinKeypad extends StatelessWidget {
  const TactilePinKeypad({
    required this.onDigitTap,
    required this.onBackspaceTap,
    this.onBiometricTap,
    super.key,
  });

  final ValueChanged<String> onDigitTap;
  final VoidCallback onBackspaceTap;
  final VoidCallback? onBiometricTap;

  @override
  Widget build(BuildContext context) {
    const List<List<String>> rows = <List<String>>[
      <String>['1', '2', '3'],
      <String>['4', '5', '6'],
      <String>['7', '8', '9'],
      <String>['BIO', '0', 'DEL'],
    ];

    final AppLocalizations l10n = context.l10n;
    return Focus(
      autofocus: true,
      onKeyEvent: (FocusNode node, KeyEvent event) {
        if (event is! KeyDownEvent) {
          return KeyEventResult.ignored;
        }
        final LogicalKeyboardKey key = event.logicalKey;
        if (key == LogicalKeyboardKey.backspace ||
            key == LogicalKeyboardKey.delete) {
          onBackspaceTap();
          return KeyEventResult.handled;
        }
        final String? digit = _digitFromKey(key);
        if (digit != null) {
          onDigitTap(digit);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: rows.map((List<String> row) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: row.map((String key) {
                if (key == 'BIO') {
                  if (onBiometricTap == null) {
                    return const SizedBox(width: 68, height: 54);
                  }
                  return _PinKeyButton(
                    onTap: onBiometricTap,
                    semanticLabel: l10n.biometricUnlockTooltip,
                    child: Icon(
                      LucideIcons.fingerprintPattern,
                      size: 22,
                      color: AppColors.accent(context),
                    ),
                  );
                }
                if (key == 'DEL') {
                  return _PinKeyButton(
                    onTap: onBackspaceTap,
                    semanticLabel: l10n.backspaceTooltip,
                    child: Icon(
                      LucideIcons.delete,
                      size: 20,
                      color: AppColors.textPrimary(context),
                    ),
                  );
                }
                return _PinKeyButton(
                  onTap: () => onDigitTap(key),
                  semanticLabel: key,
                  child: Text(
                    key,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary(context),
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        }).toList(),
      ),
    );
  }

  static String? _digitFromKey(LogicalKeyboardKey key) {
    if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
      return '0';
    }
    if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      return '1';
    }
    if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) {
      return '2';
    }
    if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) {
      return '3';
    }
    if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4) {
      return '4';
    }
    if (key == LogicalKeyboardKey.digit5 || key == LogicalKeyboardKey.numpad5) {
      return '5';
    }
    if (key == LogicalKeyboardKey.digit6 || key == LogicalKeyboardKey.numpad6) {
      return '6';
    }
    if (key == LogicalKeyboardKey.digit7 || key == LogicalKeyboardKey.numpad7) {
      return '7';
    }
    if (key == LogicalKeyboardKey.digit8 || key == LogicalKeyboardKey.numpad8) {
      return '8';
    }
    if (key == LogicalKeyboardKey.digit9 || key == LogicalKeyboardKey.numpad9) {
      return '9';
    }
    return null;
  }
}

class _PinKeyButton extends StatelessWidget {
  const _PinKeyButton({
    required this.child,
    required this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) {
      return const SizedBox(width: 68, height: 54);
    }
    final BorderRadius radius = BorderRadius.circular(10);
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.surface(context),
            borderRadius: radius,
            border: Border.all(color: AppColors.inputBorder(context)),
          ),
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap!();
            },
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 68, minHeight: 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

