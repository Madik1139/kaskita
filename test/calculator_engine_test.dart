import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/utils/calculator_engine.dart';

void main() {
  group('CalculatorEngine - Pure Math & Expression Logic', () {
    test('operasi dasar tambah, kurang, kali, bagi dan operasi berantai', () {
      CalculatorState state = CalculatorState.initial();
      state = CalculatorEngine.inputDigits(state, '25');
      state = CalculatorEngine.inputDigits(state, '000');
      state = CalculatorEngine.inputOperator(state, CalculatorOperator.add);
      state = CalculatorEngine.inputDigits(state, '15');
      state = CalculatorEngine.inputDigits(state, '000');

      expect(state.formattedExpression, '25.000 + 15.000');
      expect(state.previewAmount, 40000);
      expect(state.hasOperator, isTrue);
      expect(state.error, isNull);

      state = CalculatorEngine.evaluate(state);
      expect(state.formattedExpression, '40.000');
      expect(state.previewAmount, 40000);
      expect(state.hasOperator, isFalse);

      // Lanjut operasi pengurangan
      state = CalculatorEngine.inputOperator(
        state,
        CalculatorOperator.subtract,
      );
      state = CalculatorEngine.inputDigits(state, '12500');
      expect(state.previewAmount, 27500);
      state = CalculatorEngine.evaluate(state);
      expect(state.previewAmount, 27500);
    });

    test('mengikuti urutan presedensi matematika (× dan ÷ sebelum + dan −)', () {
      CalculatorState state = CalculatorState.initial(initialAmount: 10000);
      state = CalculatorEngine.inputOperator(state, CalculatorOperator.add);
      state = CalculatorEngine.inputDigits(state, '5000');
      state = CalculatorEngine.inputOperator(
        state,
        CalculatorOperator.multiply,
      );
      state = CalculatorEngine.inputDigits(state, '2');

      expect(state.formattedExpression, '10.000 + 5.000 × 2');
      expect(state.previewAmount, 20000);

      CalculatorState divState = CalculatorState.initial(initialAmount: 50000);
      divState = CalculatorEngine.inputOperator(
        divState,
        CalculatorOperator.subtract,
      );
      divState = CalculatorEngine.inputDigits(divState, '20000');
      divState = CalculatorEngine.inputOperator(
        divState,
        CalculatorOperator.divide,
      );
      divState = CalculatorEngine.inputDigits(divState, '2');

      expect(divState.formattedExpression, '50.000 − 20.000 ÷ 2');
      expect(divState.previewAmount, 40000);
    });

    test('mengganti operator secara berurutan tanpa duplikasi', () {
      CalculatorState state = CalculatorState.initial(initialAmount: 10000);
      state = CalculatorEngine.inputOperator(state, CalculatorOperator.add);
      state = CalculatorEngine.inputOperator(
        state,
        CalculatorOperator.multiply,
      );
      state = CalculatorEngine.inputDigits(state, '3');

      expect(state.formattedExpression, '10.000 × 3');
      expect(state.previewAmount, 30000);
    });

    test('mendukung desimal dan pembulatan ke Rupiah bulat terdekat', () {
      // 15.000 × 1,5 = 22.500
      CalculatorState state = CalculatorState.initial(initialAmount: 15000);
      state = CalculatorEngine.inputOperator(
        state,
        CalculatorOperator.multiply,
      );
      state = CalculatorEngine.inputDigits(state, '1');
      state = CalculatorEngine.inputDecimal(state);
      state = CalculatorEngine.inputDigits(state, '5');

      expect(state.formattedExpression, '15.000 × 1,5');
      expect(state.previewAmount, 22500);

      // 10.000 ÷ 3 = 3.333,33 -> 3.333
      CalculatorState div = CalculatorState.initial(initialAmount: 10000);
      div = CalculatorEngine.inputOperator(div, CalculatorOperator.divide);
      div = CalculatorEngine.inputDigits(div, '3');
      expect(div.previewAmount, 3333);

      // 100.000 × 1,11 = 111.000
      CalculatorState tax = CalculatorState.initial(initialAmount: 100000);
      tax = CalculatorEngine.inputOperator(tax, CalculatorOperator.multiply);
      tax = CalculatorEngine.inputDigits(tax, '1');
      tax = CalculatorEngine.inputDecimal(tax);
      tax = CalculatorEngine.inputDigits(tax, '11');
      expect(tax.previewAmount, 111000);
    });

    test('menangani pembagian nol dan pulih saat lanjut mengetik desimal 0,5', () {
      CalculatorState state = CalculatorState.initial(initialAmount: 10000);
      state = CalculatorEngine.inputOperator(state, CalculatorOperator.divide);
      state = CalculatorEngine.inputDigits(state, '0');

      expect(state.error, CalculatorError.divisionByZero);
      expect(state.previewAmount, isNull);
      expect(state.canApply, isFalse);

      // Tekan '=' saat error mempertahankan ekspresi
      final CalculatorState unchanged = CalculatorEngine.evaluate(state);
      expect(unchanged.formattedExpression, '10.000 ÷ 0');
      expect(unchanged.error, CalculatorError.divisionByZero);

      // Lanjut ketik ',5' -> 10.000 ÷ 0,5 = 20.000
      state = CalculatorEngine.inputDecimal(state);
      state = CalculatorEngine.inputDigits(state, '5');
      expect(state.error, isNull);
      expect(state.previewAmount, 20000);
    });

    test('menangani hasil negatif dan batas maxAmount dengan aman', () {
      CalculatorState neg = CalculatorState.initial(initialAmount: 10000);
      neg = CalculatorEngine.inputOperator(neg, CalculatorOperator.subtract);
      neg = CalculatorEngine.inputDigits(neg, '25000');
      expect(neg.error, CalculatorError.negativeResult);
      expect(neg.canApply, isFalse);

      CalculatorState overflow = CalculatorState.initial(
        initialAmount: 900000,
        maxAmount: 1000000,
      );
      overflow = CalculatorEngine.inputOperator(
        overflow,
        CalculatorOperator.multiply,
      );
      overflow = CalculatorEngine.inputDigits(overflow, '2');
      expect(overflow.error, CalculatorError.exceedsMax);
      expect(overflow.canApply, isFalse);
    });

    test('backspace, clear, dan evaluasi dengan trailing operator', () {
      CalculatorState state = CalculatorState.initial(initialAmount: 50000);
      state = CalculatorEngine.inputOperator(state, CalculatorOperator.add);
      expect(state.formattedExpression, '50.000 +');
      expect(state.previewAmount, 50000);

      // Evaluasi dengan trailing operator tetap menghasilkan 50.000
      final CalculatorState evalTrailing = CalculatorEngine.evaluate(state);
      expect(evalTrailing.formattedExpression, '50.000');
      expect(evalTrailing.previewAmount, 50000);

      // Backspace menghapus operator lalu digit terakhir
      state = CalculatorEngine.backspace(state);
      expect(state.formattedExpression, '50.000');
      state = CalculatorEngine.backspace(state);
      expect(state.formattedExpression, '5.000');

      // Clear mereset ke 0
      state = CalculatorEngine.clear(state);
      expect(state.formattedExpression, '0');
      expect(state.previewAmount, 0);
    });
  });
}
