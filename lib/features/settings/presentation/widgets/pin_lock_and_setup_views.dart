import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../l10n/app_localizations.dart';
import '../../providers/settings_provider.dart';
import 'pin_keypad_widgets.dart';

/// Layar Pengunci Aplikasi (PIN 6 Digit + Biometrik).
class PinLockOverlay extends ConsumerStatefulWidget {
  const PinLockOverlay({super.key});

  @override
  ConsumerState<PinLockOverlay> createState() => _PinLockOverlayState();
}

class _PinLockOverlayState extends ConsumerState<PinLockOverlay> {
  String _pin = '';
  String? _errorText;
  bool _canUseBiometrics = false;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
  }

  Future<void> _checkBiometricAvailability() async {
    final bool available =
        await ref.read(appSecurityServiceProvider).canCheckBiometrics();
    if (mounted) {
      setState(() => _canUseBiometrics = available);
    }
  }

  Future<void> _onDigitTap(String digit) async {
    if (_isProcessing || _pin.length >= 6) {
      return;
    }
    setState(() {
      _pin += digit;
      _errorText = null;
    });
    if (_pin.length == 6) {
      setState(() => _isProcessing = true);
      try {
        await ref.read(settingsProvider.notifier).unlockWithPin(_pin);
        if (mounted && ref.read(isAppLockedProvider)) {
          setState(() => _pin = '');
        }
      } catch (error) {
        if (mounted) {
          setState(() {
            _pin = '';
            _errorText = AppException.resolveError(error, context.l10n);
          });
        }
      } finally {
        if (mounted) {
          setState(() => _isProcessing = false);
        }
      }
    }
  }

  void _onBackspace() {
    if (_isProcessing || _pin.isEmpty) {
      return;
    }
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorText = null;
    });
  }

  Future<void> _triggerBiometric() async {
    final AppLocalizations l10n = context.l10n;
    try {
      final bool ok = await ref
          .read(settingsProvider.notifier)
          .unlockWithBiometrics(l10n.lockScreenSubtitle);
      if (!ok && mounted) {
        setState(() => _errorText = l10n.biometricFailedMsg);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorText = AppException.resolveError(error, l10n));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.background(context),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.accent(context).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.accent(context)),
                    ),
                    child: Icon(
                      LucideIcons.lock,
                      size: 24,
                      color: AppColors.accent(context),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.lockScreenTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.lockScreenSubtitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 22),
                  PinDigitDots(length: _pin.length),
                  const SizedBox(height: 12),
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 20),
                      child: _errorText != null
                          ? Text(
                              _errorText!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.negative(context),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TactilePinKeypad(
                    onDigitTap: _onDigitTap,
                    onBackspaceTap: _onBackspace,
                    onBiometricTap: _canUseBiometrics ? _triggerBiometric : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom Sheet Pengaturan / Pengubahan PIN 6 Digit (2 Langkah: Buat + Konfirmasi).
class PinSetupSheet extends ConsumerStatefulWidget {
  const PinSetupSheet({super.key});

  static Future<bool?> show(BuildContext context) {
    return AppMotion.showSmoothBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const PinSetupSheet(),
    );
  }

  @override
  ConsumerState<PinSetupSheet> createState() => _PinSetupSheetState();
}

class _PinSetupSheetState extends ConsumerState<PinSetupSheet> {
  String _pin = '';
  String? _firstPin;
  String? _errorText;
  bool _isProcessing = false;

  Future<void> _onDigitTap(String digit) async {
    if (_isProcessing || _pin.length >= 6) {
      return;
    }
    setState(() {
      _pin += digit;
      _errorText = null;
    });
    if (_pin.length == 6) {
      final AppLocalizations l10n = context.l10n;
      if (_firstPin == null) {
        setState(() {
          _firstPin = _pin;
          _pin = '';
        });
        return;
      }
      if (_pin != _firstPin) {
        setState(() {
          _firstPin = null;
          _pin = '';
          _errorText = l10n.pinMismatchError;
        });
        return;
      }
      setState(() => _isProcessing = true);
      try {
        await ref.read(settingsProvider.notifier).enablePinLock(_pin);
        if (mounted) {
          Navigator.of(context).pop(true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.pinSetSuccessMsg)),
          );
        }
      } catch (error) {
        if (mounted) {
          setState(() {
            _firstPin = null;
            _pin = '';
            _errorText = AppException.resolveError(error, l10n);
          });
        }
      } finally {
        if (mounted) {
          setState(() => _isProcessing = false);
        }
      }
    }
  }

  void _onBackspace() {
    if (_isProcessing || _pin.isEmpty) {
      return;
    }
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorText = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool isConfirmStep = _firstPin != null;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        l10n.setupPinTitle,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: isConfirmStep ? '2/2' : '1/2',
                      variant: isConfirmStep
                          ? BadgeVariant.positive
                          : BadgeVariant.neutral,
                      compact: true,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed:
                    _isProcessing ? null : () => Navigator.of(context).pop(false),
                icon: const Icon(LucideIcons.x, size: 18),
              ),
            ],
          ),
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              isConfirmStep ? l10n.confirmPinSubtitle : l10n.enterPinSubtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (isConfirmStep)
            TextButton(
              onPressed: _isProcessing
                  ? null
                  : () => setState(() {
                        _firstPin = null;
                        _pin = '';
                        _errorText = null;
                      }),
              child: Text(l10n.reset),
            ),
          const SizedBox(height: 14),
          PinDigitDots(length: _pin.length),
          const SizedBox(height: 10),
          Semantics(
            container: true,
            liveRegion: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 20),
              child: _errorText != null
                  ? Text(
                      _errorText!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.negative(context),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          const SizedBox(height: 12),
          TactilePinKeypad(
            onDigitTap: _onDigitTap,
            onBackspaceTap: _onBackspace,
          ),
        ],
      ),
      ),
    );
  }
}

/// Bottom Sheet Verifikasi PIN Saat Ini sebelum menonaktifkan atau mengubah PIN.
class PinVerifySheet extends ConsumerStatefulWidget {
  const PinVerifySheet({super.key});

  static Future<bool?> show(BuildContext context) {
    return AppMotion.showSmoothBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const PinVerifySheet(),
    );
  }

  @override
  ConsumerState<PinVerifySheet> createState() => _PinVerifySheetState();
}

class _PinVerifySheetState extends ConsumerState<PinVerifySheet> {
  String _pin = '';
  String? _errorText;
  bool _isProcessing = false;

  Future<void> _onDigitTap(String digit) async {
    if (_isProcessing || _pin.length >= 6) {
      return;
    }
    setState(() {
      _pin += digit;
      _errorText = null;
    });
    if (_pin.length == 6) {
      final AppLocalizations l10n = context.l10n;
      setState(() => _isProcessing = true);
      try {
        final bool ok =
            await ref.read(settingsProvider.notifier).verifyCurrentPin(_pin);
        if (!mounted) return;
        if (ok) {
          Navigator.of(context).pop(true);
        } else {
          setState(() {
            _pin = '';
            _errorText = l10n.errPinInvalid;
          });
        }
      } catch (error) {
        if (mounted) {
          setState(() {
            _pin = '';
            _errorText = AppException.resolveError(error, l10n);
          });
        }
      } finally {
        if (mounted) {
          setState(() => _isProcessing = false);
        }
      }
    }
  }

  void _onBackspace() {
    if (_isProcessing || _pin.isEmpty) {
      return;
    }
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorText = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.verifyCurrentPinTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed:
                    _isProcessing ? null : () => Navigator.of(context).pop(false),
                icon: const Icon(LucideIcons.x, size: 18),
              ),
            ],
          ),
          Text(
            l10n.verifyCurrentPinSubtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          PinDigitDots(length: _pin.length),
          const SizedBox(height: 10),
          Semantics(
            container: true,
            liveRegion: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 20),
              child: _errorText != null
                  ? Text(
                      _errorText!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.negative(context),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          const SizedBox(height: 12),
          TactilePinKeypad(
            onDigitTap: _onDigitTap,
            onBackspaceTap: _onBackspace,
          ),
        ],
      ),
      ),
    );
  }
}

