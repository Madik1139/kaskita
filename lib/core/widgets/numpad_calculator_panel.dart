import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/calculator_engine.dart';
import '../utils/currency_formatter.dart';
import '../utils/localization_helper.dart';
import 'numpad_key_button.dart';

/// Panel Mode Kalkulator terintegrasi untuk `CustomNumpad`.
/// Menggunakan grid 5 kolom x 4 baris dengan tinggi yang identik dengan Mode Numpad
/// agar tidak terjadi pergeseran tata letak (layout shift) pada modal maupun form penuh.
class NumpadCalculatorPanel extends StatelessWidget {
  const NumpadCalculatorPanel({
    required this.state,
    required this.onInputDigits,
    required this.onInputDecimal,
    required this.onInputOperator,
    required this.onBackspace,
    required this.onClear,
    required this.onEvaluate,
    required this.onApplyAndClose,
    required this.onCloseToNumpad,
    super.key,
  });

  final CalculatorState state;
  final ValueChanged<String> onInputDigits;
  final VoidCallback onInputDecimal;
  final ValueChanged<CalculatorOperator> onInputOperator;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onEvaluate;
  final VoidCallback onApplyAndClose;
  final VoidCallback onCloseToNumpad;

  String _resolveError(CalculatorError error, AppLocalizations l10n) {
    return switch (error) {
      CalculatorError.divisionByZero => l10n.calculatorErrDivideByZero,
      CalculatorError.negativeResult => l10n.calculatorErrNegative,
      CalculatorError.exceedsMax => l10n.calculatorErrExceedsMax,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool showLivePreview = state.hasOperator ||
        state.formattedExpression.contains(',');

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // Bar Atas: Ekspresi + Pratinjau Hasil Live + Tombol Kembali ke Numpad
        Row(
          children: <Widget>[
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSecondary(context),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: state.error != null
                        ? AppColors.negative(context)
                        : AppColors.border(context),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        child: Text(
                          state.formattedExpression,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary(context),
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                        ),
                      ),
                    ),
                    if (state.error != null) ...<Widget>[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Semantics(
                          container: true,
                          liveRegion: true,
                          child: Text(
                            _resolveError(state.error!, l10n),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.negative(context),
                                    ),
                          ),
                        ),
                      ),
                    ] else if (showLivePreview &&
                        state.previewAmount != null) ...<Widget>[
                      const SizedBox(width: 8),
                      Semantics(
                        container: true,
                        liveRegion: true,
                        child: Text(
                          '= ${CurrencyFormatter.format(state.previewAmount!)}',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accent(context),
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            _BackToNumpadChip(
              label: l10n.numpadModeLabel,
              onTap: onCloseToNumpad,
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Baris 1: 7 | 8 | 9 | ÷ | ⌫
        Row(
          children: <Widget>[
            Expanded(
              child: NumpadKeyButton(
                label: '7',
                onTap: () => onInputDigits('7'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: '8',
                onTap: () => onInputDigits('8'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: '9',
                onTap: () => onInputDigits('9'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: CalculatorOperator.divide.symbol,
                tooltip: l10n.calcDivideTooltip,
                isAccentTint: true,
                fontSize: 19,
                onTap: () => onInputOperator(CalculatorOperator.divide),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                icon: LucideIcons.delete,
                tooltip: l10n.backspaceTooltip,
                isSecondary: true,
                onTap: onBackspace,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Baris 2: 4 | 5 | 6 | × | C
        Row(
          children: <Widget>[
            Expanded(
              child: NumpadKeyButton(
                label: '4',
                onTap: () => onInputDigits('4'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: '5',
                onTap: () => onInputDigits('5'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: '6',
                onTap: () => onInputDigits('6'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: CalculatorOperator.multiply.symbol,
                tooltip: l10n.calcMultiplyTooltip,
                isAccentTint: true,
                fontSize: 19,
                onTap: () => onInputOperator(CalculatorOperator.multiply),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: 'C',
                isDanger: true,
                tooltip: l10n.calculatorClearTooltip,
                onTap: onClear,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Baris 3 & 4: (1,2,3,−) & (0,000,,,+) | (= / Pakai)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
            Expanded(
              flex: 4,
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: NumpadKeyButton(
                          label: '1',
                          onTap: () => onInputDigits('1'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: NumpadKeyButton(
                          label: '2',
                          onTap: () => onInputDigits('2'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: NumpadKeyButton(
                          label: '3',
                          onTap: () => onInputDigits('3'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: NumpadKeyButton(
                          label: CalculatorOperator.subtract.symbol,
                          tooltip: l10n.calcSubtractTooltip,
                          isAccentTint: true,
                          fontSize: 19,
                          onTap: () =>
                              onInputOperator(CalculatorOperator.subtract),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: NumpadKeyButton(
                          label: '0',
                          onTap: () => onInputDigits('0'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: NumpadKeyButton(
                          label: '000',
                          isSecondary: true,
                          fontSize: 14.5,
                          onTap: () => onInputDigits('000'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: NumpadKeyButton(
                          label: ',',
                          tooltip: l10n.calcDecimalTooltip,
                          isSecondary: true,
                          fontSize: 19,
                          onTap: onInputDecimal,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: NumpadKeyButton(
                          label: CalculatorOperator.add.symbol,
                          tooltip: l10n.calcAddTooltip,
                          isAccentTint: true,
                          fontSize: 19,
                          onTap: () => onInputOperator(CalculatorOperator.add),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: state.hasOperator
                  ? NumpadPrimaryActionButton(
                      key: const ValueKey<String>('calc_equals_btn'),
                      symbol: '=',
                      semanticLabel: l10n.calcEqualsTooltip,
                      onTap: state.canApply ? onEvaluate : null,
                    )
                  : NumpadPrimaryActionButton(
                      key: const ValueKey<String>('calc_apply_btn'),
                      icon: LucideIcons.check,
                      label: l10n.calculatorApplyBtn,
                      onTap: state.canApply ? onApplyAndClose : null,
                    ),
            ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BackToNumpadChip extends StatelessWidget {
  const _BackToNumpadChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.surfaceSecondary(context),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          key: const ValueKey<String>('calc_close_to_numpad_btn'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: AppColors.inputBorder(context),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  LucideIcons.grid2x2,
                  size: 14,
                  color: AppColors.textPrimary(context),
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(context),
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
