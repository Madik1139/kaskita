import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../utils/localization_helper.dart';

/// Tombol tunggal `+` di kanan bawah bergaya *Tactile Financial Ledger*:
/// - Ketuk singkat langsung membuka Form Catat Transaksi (< 5 detik).
/// - Tekan tahan membuka menu Speed Dial vertikal (Catat Manual, Scan Struk, Catat Suara).
class QuickRecordSpeedDial extends StatefulWidget {
  const QuickRecordSpeedDial({
    required this.isOpen,
    required this.onToggle,
    required this.onClose,
    required this.onManualTap,
    required this.onScanTap,
    required this.onVoiceTap,
    super.key,
  });

  final bool isOpen;
  final VoidCallback onToggle;
  final VoidCallback onClose;
  final VoidCallback onManualTap;
  final VoidCallback onScanTap;
  final VoidCallback onVoiceTap;

  @override
  State<QuickRecordSpeedDial> createState() => _QuickRecordSpeedDialState();
}

class _QuickRecordSpeedDialState extends State<QuickRecordSpeedDial>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scrimOpacity;
  late final Animation<double> _iconTurns;
  late final Animation<double> _manualAnim;
  late final Animation<double> _scanAnim;
  late final Animation<double> _voiceAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 170),
      value: widget.isOpen ? 1.0 : 0.0,
    );
    _scrimOpacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    _iconTurns = Tween<double>(begin: 0.0, end: 0.125).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );
    _manualAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.72, curve: Curves.easeOutCubic),
      reverseCurve: Curves.easeInCubic,
    );
    _scanAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.12, 0.86, curve: Curves.easeOutCubic),
      reverseCurve: Curves.easeInCubic,
    );
    _voiceAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.24, 1.0, curve: Curves.easeOutCubic),
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void didUpdateWidget(covariant QuickRecordSpeedDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isOpen != widget.isOpen) {
      final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
      if (reduceMotion) {
        _controller.value = widget.isOpen ? 1.0 : 0.0;
      } else if (widget.isOpen) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _triggerAction(VoidCallback action) {
    widget.onClose();
    action();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool isDark = AppColors.isDark(context);

    return CallbackShortcuts(
      bindings: widget.isOpen
          ? <ShortcutActivator, VoidCallback>{
              const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
            }
          : const <ShortcutActivator, VoidCallback>{},
      child: AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final bool showMenu = !_controller.isDismissed;
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (showMenu)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !widget.isOpen,
                  child: FadeTransition(
                    opacity: _scrimOpacity,
                    child: Semantics(
                      button: true,
                      label: l10n.speedDialCloseTooltip,
                      child: GestureDetector(
                        key: const Key('speed_dial_scrim'),
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.onClose,
                        child: ColoredBox(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.45 : 0.26,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 16,
              bottom: 16,
              child: SafeArea(
                top: false,
                left: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    if (showMenu)
                      IgnorePointer(
                        ignoring: !widget.isOpen,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            _SpeedDialActionItem(
                              key: const Key('speed_dial_voice_btn'),
                              animation: _voiceAnim,
                              icon: LucideIcons.mic,
                              label: l10n.speedDialVoiceLabel,
                              onTap: () => _triggerAction(widget.onVoiceTap),
                            ),
                            const SizedBox(height: 10),
                            _SpeedDialActionItem(
                              key: const Key('speed_dial_scan_btn'),
                              animation: _scanAnim,
                              icon: LucideIcons.scanLine,
                              label: l10n.speedDialScanLabel,
                              onTap: () => _triggerAction(widget.onScanTap),
                            ),
                            const SizedBox(height: 10),
                            _SpeedDialActionItem(
                              key: const Key('speed_dial_manual_btn'),
                              animation: _manualAnim,
                              icon: LucideIcons.penLine,
                              label: l10n.speedDialManualLabel,
                              onTap: () => _triggerAction(widget.onManualTap),
                            ),
                            const SizedBox(height: 14),
                          ],
                        ),
                      ),
                    Semantics(
                      button: true,
                      expanded: widget.isOpen,
                      label: widget.isOpen
                          ? l10n.speedDialCloseTooltip
                          : l10n.quickRecord,
                      onLongPressHint: l10n.speedDialScanLabel,
                      child: Material(
                        key: const Key('primary_quick_record_fab'),
                        color: AppColors.accent(context),
                        elevation: 1,
                        shadowColor: Colors.black.withValues(alpha: 0.14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isDark
                                ? AppColors.darkBackground
                                    .withValues(alpha: 0.25)
                                : Colors.black.withValues(alpha: 0.08),
                            width: 1,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: widget.isOpen
                              ? widget.onClose
                              : widget.onManualTap,
                          onLongPress: () {
                            HapticFeedback.mediumImpact();
                            widget.onToggle();
                          },
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: Center(
                              child: RotationTransition(
                                turns: _iconTurns,
                                child: Icon(
                                  LucideIcons.plus,
                                  size: 24,
                                  color: isDark
                                      ? AppColors.darkBackground
                                      : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
      ),
    );
  }
}

class _SpeedDialActionItem extends StatelessWidget {
  const _SpeedDialActionItem({
    required this.animation,
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final Animation<double> animation;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = AppColors.accent(context);
    final Animation<Offset> slide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(animation);

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: slide,
        child: Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: Material(
            color: AppColors.surface(context),
            elevation: 1,
            shadowColor: Colors.black.withValues(alpha: 0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: AppColors.inputBorder(context), width: 1),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        label,
                        style:
                            Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary(context),
                                ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          icon,
                          size: 17,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
