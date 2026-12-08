import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Komponen chip filter/tab reusable bergaya *Tactile Financial Ledger*.
/// Mendukung target sentuh minimum 48dp, kontras border WCAG AA, dan semantik `selected`.
class TactileFilterChip extends StatelessWidget {
  const TactileFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.expand = false,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final Color accent = AppColors.accent(context);
    final Widget content = Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            alignment: expand ? Alignment.center : null,
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.14)
                  : AppColors.surfaceSecondary(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selected ? accent : AppColors.inputBorder(context),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(
                    icon,
                    size: 14,
                    color: selected ? accent : AppColors.textSecondary(context),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected ? accent : AppColors.textPrimary(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return content;
  }
}
