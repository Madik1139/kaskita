import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/custom_numpad.dart';
import '../../../../core/widgets/tabular_currency_text.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../providers/wallet_provider.dart';

/// Modal Bottom Sheet Onboarding Saldo Awal Dompet Tunai (opsional saat pertama kali buka).
class OnboardingBalanceSheet extends ConsumerStatefulWidget {
  const OnboardingBalanceSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => const OnboardingBalanceSheet(),
    );
  }

  @override
  ConsumerState<OnboardingBalanceSheet> createState() =>
      _OnboardingBalanceSheetState();
}

class _OnboardingBalanceSheetState
    extends ConsumerState<OnboardingBalanceSheet> {
  int _amount = 0;
  bool _isSaving = false;
  String? _errorText;

  Future<void> _submitBalance(int value) async {
    if (_isSaving) {
      return;
    }
    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    try {
      await ref.read(walletsProvider.notifier).completeOnboarding(value);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorText = AppException.resolveError(error, context.l10n);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return PopScope(
      canPop: false,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
              children: <Widget>[
                Icon(
                  LucideIcons.wallet,
                  size: 20,
                  color: AppColors.accent(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.onboardingTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: _isSaving ? null : () => _submitBalance(0),
                  child: Text(l10n.skip),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              l10n.onboardingSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TactileCard(
              backgroundColor: AppColors.surfaceSecondary(context),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    '${l10n.initialBalanceLabel} (${l10n.defaultWalletCash.toUpperCase()})',
                    textAlign: TextAlign.right,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: TabularCurrencyText(
                      amount: _amount,
                      fontSize: 30,
                      semanticType: CurrencySemanticType.positive,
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
                child: TactileCard(
                  backgroundColor: AppColors.negativeBg(context),
                  borderColor: AppColors.negative(context),
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    _errorText!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.negative(context),
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            CustomNumpad(
              amount: _amount,
              onAmountChanged: (int nextValue) => setState(() {
                _amount = nextValue;
                _errorText = null;
              }),
              submitLabel: l10n.save,
              onSubmit: _isSaving ? null : () => _submitBalance(_amount),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
