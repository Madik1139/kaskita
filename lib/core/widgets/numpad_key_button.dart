import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Tombol keypad taktil standar (`1px solid` border, `tabularFigures`)
/// yang digunakan bersama oleh Mode Numpad dan Mode Kalkulator.
class NumpadKeyButton extends StatelessWidget {
  const NumpadKeyButton({
    required this.onTap,
    this.label,
    this.icon,
    this.tooltip,
    this.isSecondary = false,
    this.isAccentTint = false,
    this.isDanger = false,
    this.fontSize = 17,
    super.key,
  });

  final String? label;
  final IconData? icon;
  final String? tooltip;
  final bool isSecondary;
  final bool isAccentTint;
  final bool isDanger;
  final double fontSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final Color borderColor;

    if (isDanger) {
      bg = AppColors.negativeBg(context);
      fg = AppColors.negative(context);
      borderColor = AppColors.inputBorder(context);
    } else if (isAccentTint) {
      bg = AppColors.accent(context).withValues(alpha: 0.12);
      fg = AppColors.accent(context);
      borderColor = AppColors.accent(context);
    } else if (isSecondary) {
      bg = AppColors.surfaceSecondary(context);
      fg = AppColors.textPrimary(context);
      borderColor = AppColors.inputBorder(context);
    } else {
      bg = AppColors.surface(context);
      fg = AppColors.textPrimary(context);
      borderColor = AppColors.inputBorder(context);
    }

    final Widget button = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Center(
              child: icon != null
                  ? Icon(icon, size: 19, color: fg)
                  : Text(
                      label ?? '',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: fontSize,
                            fontWeight: FontWeight.w700,
                            color: fg,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                    ),
            ),
          ),
        ),
      ),
    );

    final Widget semanticButton = Semantics(
      button: true,
      label: tooltip ?? label,
      excludeSemantics: (tooltip != null && tooltip!.isNotEmpty) ||
          (label != null && label!.isNotEmpty),
      child: button,
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: semanticButton,
      );
    }
    return semanticButton;
  }
}

/// Tombol aksi utama vertikal 2 baris (`height: 98`) untuk Simpan / Lanjut / `=` / Pakai.
class NumpadPrimaryActionButton extends StatelessWidget {
  const NumpadPrimaryActionButton({
    required this.onTap,
    this.icon,
    this.label,
    this.symbol,
    this.semanticLabel,
    super.key,
  });

  final VoidCallback? onTap;
  final IconData? icon;
  final String? label;
  final String? symbol;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    final Color bg = enabled
        ? AppColors.accent(context)
        : AppColors.surfaceSecondary(context);
    final Color fg = enabled
        ? (AppColors.isDark(context) ? AppColors.darkBackground : Colors.white)
        : AppColors.textSecondary(context);

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label ?? symbol,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 102),
        child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onTap!();
                },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (symbol != null)
                    Text(
                      symbol!,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontSize: 24,
                            height: 1.0,
                            fontWeight: FontWeight.w700,
                            color: fg,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                    )
                  else if (icon != null)
                    Icon(icon, size: 20, color: fg),
                  if (label != null && label!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      label!,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 12.5,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// Chip cepat nominal (`+10rb`, `+50rb`, `Reset`, dll.) pada baris atas `CustomNumpad`.
class NumpadQuickChip extends StatelessWidget {
  const NumpadQuickChip({
    required this.label,
    required this.onTap,
    this.isDanger = false,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final Color fg = isDanger
        ? AppColors.negative(context)
        : AppColors.textPrimary(context);
    final Color bg = isDanger
        ? AppColors.negativeBg(context)
        : AppColors.surfaceSecondary(context);

    return Semantics(
      button: true,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(6),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.inputBorder(context), width: 1),
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: fg,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol toggle untuk membuka Mode Kalkulator dari panel `CustomNumpad`.
class NumpadCalculatorToggleChip extends StatelessWidget {
  const NumpadCalculatorToggleChip({
    required this.tooltip,
    required this.onTap,
    super.key,
  });

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = AppColors.accent(context);

    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: Material(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            key: const ValueKey<String>('numpad_open_calculator_btn'),
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            borderRadius: BorderRadius.circular(6),
            child: Container(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: accent,
                  width: 1,
                ),
              ),
              child: Icon(
                LucideIcons.calculator,
                size: 16,
                color: accent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
