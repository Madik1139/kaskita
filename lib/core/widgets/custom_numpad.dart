import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../utils/calculator_engine.dart';
import '../utils/localization_helper.dart';
import 'numpad_calculator_panel.dart';
import 'numpad_key_button.dart';

/// Komponen Keypad Angka Terintegrasi (`4x4`) beserta Quick Nominal Chips
/// (`+10rb`, `+20rb`, `+50rb`, `+100rb`, `Reset`) dan toggle Mode Kalkulator
/// untuk target input cepat < 5 detik sekaligus hitung nominal langsung.
class CustomNumpad extends StatefulWidget {
  const CustomNumpad({
    required this.amount,
    required this.onAmountChanged,
    required this.onSubmit,
    super.key,
    this.submitLabel,
    this.maxAmount = 999999999999,
    this.showQuickChips = true,
    this.enableCalculator = true,
    this.allowNegative = false,
  });

  final int amount;
  final ValueChanged<int> onAmountChanged;
  final VoidCallback? onSubmit;
  final String? submitLabel;
  final int maxAmount;
  final bool showQuickChips;
  final bool enableCalculator;
  final bool allowNegative;

  @override
  State<CustomNumpad> createState() => _CustomNumpadState();
}

class _CustomNumpadState extends State<CustomNumpad> {
  bool _isCalculatorMode = false;
  bool _calcPreserveNegative = false;
  late CalculatorState _calcState;
  int? _lastEmittedAmount;

  @override
  void initState() {
    super.initState();
    _calcState = CalculatorState.initial(
      initialAmount: widget.amount.abs(),
      maxAmount: widget.maxAmount,
    );
  }

  @override
  void didUpdateWidget(covariant CustomNumpad oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool externalAmountChanged =
        widget.amount != oldWidget.amount && widget.amount != _lastEmittedAmount;
    if (externalAmountChanged || widget.maxAmount != oldWidget.maxAmount) {
      _calcState = CalculatorState.initial(
        initialAmount: widget.amount.abs(),
        maxAmount: widget.maxAmount,
      );
      _lastEmittedAmount = null;
    }
    if (!widget.enableCalculator && _isCalculatorMode) {
      _isCalculatorMode = false;
    }
  }

  void _emitAmount(int nextValue) {
    _lastEmittedAmount = nextValue;
    widget.onAmountChanged(nextValue);
  }

  void _appendDigits(String digits) {
    final bool isNegative = widget.amount < 0;
    final int absAmount = widget.amount.abs();
    final String currentStr = absAmount == 0 ? '' : absAmount.toString();
    final String nextStr = '$currentStr$digits';
    final int? parsed = int.tryParse(nextStr);
    if (parsed != null && parsed <= widget.maxAmount) {
      _emitAmount(isNegative && parsed > 0 ? -parsed : parsed);
    }
  }

  void _backspace() {
    final bool isNegative = widget.amount < 0;
    final int absAmount = widget.amount.abs();
    if (absAmount <= 9) {
      _emitAmount(0);
      return;
    }
    final String currentStr = absAmount.toString();
    final String nextStr = currentStr.substring(0, currentStr.length - 1);
    final int parsed = int.tryParse(nextStr) ?? 0;
    _emitAmount(isNegative && parsed > 0 ? -parsed : parsed);
  }

  void _addQuickAmount(int delta) {
    final int next = widget.amount + delta;
    if (next.abs() <= widget.maxAmount) {
      _emitAmount(next);
    }
  }

  void _toggleSign() {
    if (!widget.allowNegative || widget.amount == 0) {
      return;
    }
    _emitAmount(-widget.amount);
  }

  void _openCalculator() {
    setState(() {
      _isCalculatorMode = true;
      _calcPreserveNegative = widget.allowNegative && widget.amount < 0;
      _calcState = CalculatorState.initial(
        initialAmount: widget.amount.abs(),
        maxAmount: widget.maxAmount,
      );
    });
  }

  void _updateCalcState(CalculatorState nextState) {
    setState(() => _calcState = nextState);
  }

  void _evaluateCalculator() {
    final CalculatorState evaluated = CalculatorEngine.evaluate(_calcState);
    setState(() => _calcState = evaluated);
    if (evaluated.canApply && evaluated.previewAmount != null) {
      final int value = evaluated.previewAmount!;
      _emitAmount(_calcPreserveNegative && value > 0 ? -value : value);
    }
  }

  void _applyAndCloseCalculator() {
    final CalculatorState evaluated = CalculatorEngine.evaluate(_calcState);
    if (evaluated.canApply && evaluated.previewAmount != null) {
      final int value = evaluated.previewAmount!;
      _emitAmount(_calcPreserveNegative && value > 0 ? -value : value);
    }
    setState(() {
      _calcState = evaluated;
      _isCalculatorMode = false;
      _calcPreserveNegative = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isCalculatorMode && widget.enableCalculator) {
      return NumpadCalculatorPanel(
        state: _calcState,
        onInputDigits: (String digits) =>
            _updateCalcState(CalculatorEngine.inputDigits(_calcState, digits)),
        onInputDecimal: () =>
            _updateCalcState(CalculatorEngine.inputDecimal(_calcState)),
        onInputOperator: (CalculatorOperator op) =>
            _updateCalcState(CalculatorEngine.inputOperator(_calcState, op)),
        onBackspace: () =>
            _updateCalcState(CalculatorEngine.backspace(_calcState)),
        onClear: () => _updateCalcState(CalculatorEngine.clear(_calcState)),
        onEvaluate: _evaluateCalculator,
        onApplyAndClose: _applyAndCloseCalculator,
        onCloseToNumpad: () => setState(() => _isCalculatorMode = false),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (widget.showQuickChips || widget.enableCalculator) ...<Widget>[
          Row(
            children: <Widget>[
              if (widget.showQuickChips)
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        if (widget.allowNegative) ...<Widget>[
                          NumpadQuickChip(
                            label: '+/-',
                            isDanger: widget.amount < 0,
                            onTap: _toggleSign,
                          ),
                          const SizedBox(width: 6),
                        ],
                        NumpadQuickChip(
                          label: context.l10n.quickChip10k,
                          onTap: () => _addQuickAmount(10000),
                        ),
                        const SizedBox(width: 6),
                        NumpadQuickChip(
                          label: context.l10n.quickChip20k,
                          onTap: () => _addQuickAmount(20000),
                        ),
                        const SizedBox(width: 6),
                        NumpadQuickChip(
                          label: context.l10n.quickChip50k,
                          onTap: () => _addQuickAmount(50000),
                        ),
                        const SizedBox(width: 6),
                        NumpadQuickChip(
                          label: context.l10n.quickChip100k,
                          onTap: () => _addQuickAmount(100000),
                        ),
                        const SizedBox(width: 6),
                        NumpadQuickChip(
                          label: context.l10n.reset,
                          isDanger: true,
                          onTap: () => _emitAmount(0),
                        ),
                      ],
                    ),
                  ),
                )
              else
                const Spacer(),
              if (widget.enableCalculator) ...<Widget>[
                if (widget.showQuickChips) const SizedBox(width: 6),
                NumpadCalculatorToggleChip(
                  tooltip: context.l10n.calculatorTooltip,
                  onTap: _openCalculator,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
        ],
        // Grid 4 Kolom x 4 Baris
        Row(
          children: <Widget>[
            Expanded(
              child: NumpadKeyButton(
                label: '7',
                onTap: () => _appendDigits('7'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: '8',
                onTap: () => _appendDigits('8'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: '9',
                onTap: () => _appendDigits('9'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                icon: LucideIcons.delete,
                tooltip: context.l10n.backspaceTooltip,
                isSecondary: true,
                onTap: _backspace,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: NumpadKeyButton(
                label: '4',
                onTap: () => _appendDigits('4'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: '5',
                onTap: () => _appendDigits('5'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: '6',
                onTap: () => _appendDigits('6'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadKeyButton(
                label: '000',
                isSecondary: true,
                onTap: () => _appendDigits('000'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
            Expanded(
              flex: 3,
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: NumpadKeyButton(
                          label: '1',
                          onTap: () => _appendDigits('1'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: NumpadKeyButton(
                          label: '2',
                          onTap: () => _appendDigits('2'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: NumpadKeyButton(
                          label: '3',
                          onTap: () => _appendDigits('3'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Expanded(
                        flex: 2,
                        child: NumpadKeyButton(
                          label: '0',
                          onTap: () => _appendDigits('0'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: NumpadKeyButton(
                          label: '00',
                          onTap: () => _appendDigits('00'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NumpadPrimaryActionButton(
                icon: LucideIcons.check,
                label: widget.submitLabel ?? context.l10n.save,
                onTap: widget.onSubmit,
              ),
            ),
            ],
          ),
        ),
      ],
    );
  }
}
