import 'currency_formatter.dart';

/// Operator aritmatika standar yang didukung oleh mode kalkulator KasKita.
enum CalculatorOperator {
  add('+'),
  subtract('−'),
  multiply('×'),
  divide('÷');

  const CalculatorOperator(this.symbol);

  final String symbol;
}

/// Jenis kesalahan validasi ekspresi kalkulator (dipetakan ke l10n di lapisan UI).
enum CalculatorError {
  divisionByZero,
  negativeResult,
  exceedsMax,
}

/// Token ekspresi kalkulator: angka atau operator.
sealed class CalculatorToken {
  const CalculatorToken();
}

class NumberToken extends CalculatorToken {
  const NumberToken(this.raw);

  /// Representasi angka mentah dengan titik `.` sebagai pemisah desimal internal.
  final String raw;
}

class OperatorToken extends CalculatorToken {
  const OperatorToken(this.operator);

  final CalculatorOperator operator;
}

/// State immutable dari mesin kalkulator murni.
class CalculatorState {
  CalculatorState._({
    required List<CalculatorToken> tokens,
    required this.maxAmount,
    required this.previewAmount,
    required this.error,
  }) : tokens = List<CalculatorToken>.unmodifiable(tokens);

  /// Membuat state awal kalkulator, opsional diawali dengan [initialAmount].
  factory CalculatorState.initial({
    int initialAmount = 0,
    int maxAmount = 999999999999,
  }) {
    final int safeAmount = initialAmount.clamp(0, maxAmount);
    return CalculatorState._fromTokens(
      <CalculatorToken>[NumberToken(safeAmount.toString())],
      maxAmount: maxAmount,
    );
  }

  factory CalculatorState._fromTokens(
    List<CalculatorToken> tokens, {
    required int maxAmount,
  }) {
    final List<CalculatorToken> normalized = tokens.isEmpty
        ? <CalculatorToken>[const NumberToken('0')]
        : tokens;
    final _EvaluationResult eval = CalculatorEngine._evaluateTokens(
      normalized,
      maxAmount: maxAmount,
    );
    return CalculatorState._(
      tokens: normalized,
      maxAmount: maxAmount,
      previewAmount: eval.amount,
      error: eval.error,
    );
  }

  final List<CalculatorToken> tokens;
  final int maxAmount;

  /// Hasil evaluasi live (dibulatkan ke Rupiah bulat) jika valid; `null` saat error.
  final int? previewAmount;

  /// Error evaluasi jika ekspresi tidak valid (mis. dibagi 0, negatif, atau melebihi batas).
  final CalculatorError? error;

  /// Bernilai `true` bila ekspresi memuat minimal satu operator aritmatika.
  bool get hasOperator =>
      tokens.any((CalculatorToken t) => t is OperatorToken);

  /// Bernilai `true` bila hasil pratinjau valid dan dapat diterapkan ke nominal.
  bool get canApply => error == null && previewAmount != null;

  /// Ekspresi terformat dengan pemisah ribuan Indonesia (contoh: `25.000 × 3 + 15.000`).
  String get formattedExpression {
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < tokens.length; i++) {
      final CalculatorToken token = tokens[i];
      if (i > 0) {
        buffer.write(' ');
      }
      switch (token) {
        case NumberToken(:final String raw):
          buffer.write(CalculatorEngine.formatRawNumber(raw));
        case OperatorToken(:final CalculatorOperator operator):
          buffer.write(operator.symbol);
      }
    }
    return buffer.toString();
  }
}

/// Mesin logika murni untuk kalkulator nominal Rupiah (tanpa dependensi Flutter UI).
class CalculatorEngine {
  CalculatorEngine._();

  static const int _maxIntegerDigits = 13;
  static const int _maxDecimalDigits = 4;

  /// Menambahkan digit angka (`0`-`9`, `00`, `000`) ke state kalkulator.
  static CalculatorState inputDigits(CalculatorState state, String digits) {
    if (digits.isEmpty) {
      return state;
    }
    final bool allZeros = digits.split('').every((String c) => c == '0');
    final List<CalculatorToken> next = List<CalculatorToken>.from(state.tokens);
    final CalculatorToken last = next.last;

    switch (last) {
      case OperatorToken():
        next.add(NumberToken(allZeros ? '0' : _stripLeadingZeros(digits)));
      case NumberToken(:final String raw):
        if (raw.contains('.')) {
          final List<String> parts = raw.split('.');
          final String decPart = parts.length > 1 ? parts[1] : '';
          final int remainingSlots = _maxDecimalDigits - decPart.length;
          if (remainingSlots <= 0) {
            return state;
          }
          final String toAppend = digits.length > remainingSlots
              ? digits.substring(0, remainingSlots)
              : digits;
          next[next.length - 1] = NumberToken('$raw$toAppend');
        } else if (raw == '0') {
          if (allZeros) {
            return state;
          }
          next[next.length - 1] = NumberToken(_stripLeadingZeros(digits));
        } else {
          final String candidate = '$raw$digits';
          if (candidate.length > _maxIntegerDigits) {
            return state;
          }
          next[next.length - 1] = NumberToken(candidate);
        }
    }

    return CalculatorState._fromTokens(next, maxAmount: state.maxAmount);
  }

  /// Menambahkan pemisah desimal pada operand aktif (maksimal 1 per operand).
  static CalculatorState inputDecimal(CalculatorState state) {
    final List<CalculatorToken> next = List<CalculatorToken>.from(state.tokens);
    final CalculatorToken last = next.last;

    switch (last) {
      case OperatorToken():
        next.add(const NumberToken('0.'));
      case NumberToken(:final String raw):
        if (raw.contains('.')) {
          return state;
        }
        next[next.length - 1] = NumberToken('$raw.');
    }

    return CalculatorState._fromTokens(next, maxAmount: state.maxAmount);
  }

  /// Menambahkan operator aritmatika atau mengganti operator terakhir jika berturut-turut.
  static CalculatorState inputOperator(
    CalculatorState state,
    CalculatorOperator operator,
  ) {
    final List<CalculatorToken> next = List<CalculatorToken>.from(state.tokens);
    final CalculatorToken last = next.last;

    switch (last) {
      case OperatorToken():
        next[next.length - 1] = OperatorToken(operator);
      case NumberToken(:final String raw):
        next[next.length - 1] = NumberToken(_trimTrailingDecimalPoint(raw));
        next.add(OperatorToken(operator));
    }

    return CalculatorState._fromTokens(next, maxAmount: state.maxAmount);
  }

  /// Menghapus satu karakter digit atau operator terakhir.
  static CalculatorState backspace(CalculatorState state) {
    final List<CalculatorToken> next = List<CalculatorToken>.from(state.tokens);
    if (next.isEmpty) {
      return CalculatorState.initial(maxAmount: state.maxAmount);
    }

    final CalculatorToken last = next.last;
    switch (last) {
      case OperatorToken():
        next.removeLast();
      case NumberToken(:final String raw):
        if (raw.length > 1) {
          next[next.length - 1] = NumberToken(raw.substring(0, raw.length - 1));
        } else if (next.length == 1) {
          next[0] = const NumberToken('0');
        } else {
          next.removeLast();
        }
    }

    return CalculatorState._fromTokens(next, maxAmount: state.maxAmount);
  }

  /// Membersihkan seluruh ekspresi kembali ke `0`.
  static CalculatorState clear(CalculatorState state) {
    return CalculatorState.initial(maxAmount: state.maxAmount);
  }

  /// Mengevaluasi ekspresi penuh (`=`) dan mengganti ekspresi dengan hasil akhirnya.
  /// Jika terjadi error (mis. dibagi 0 atau negatif), token ekspresi dipertahankan
  /// agar pengguna dapat memperbaikinya tanpa mengetik ulang dari awal.
  static CalculatorState evaluate(CalculatorState state) {
    if (!state.canApply || state.previewAmount == null) {
      return state;
    }
    return CalculatorState._fromTokens(
      <CalculatorToken>[NumberToken(state.previewAmount.toString())],
      maxAmount: state.maxAmount,
    );
  }

  /// Memformat representasi angka mentah (contoh: `'15000.5'` -> `'15.000,5'`).
  static String formatRawNumber(String raw) {
    if (raw.isEmpty) {
      return '0';
    }
    final List<String> parts = raw.split('.');
    final String intPartStr = parts[0].isEmpty ? '0' : parts[0];
    final int? parsedInt = int.tryParse(intPartStr);
    final String formattedInt = parsedInt != null
        ? CurrencyFormatter.formatDigitsOnly(parsedInt)
        : intPartStr;

    if (parts.length == 1) {
      return formattedInt;
    }
    return '$formattedInt,${parts[1]}';
  }

  /// Evaluasi token ekspresi dengan presedensi standar (`×` & `÷` sebelum `+` & `−`).
  static _EvaluationResult _evaluateTokens(
    List<CalculatorToken> tokens, {
    required int maxAmount,
  }) {
    if (tokens.isEmpty) {
      return const _EvaluationResult(amount: 0);
    }

    // Abaikan operator di paling akhir jika pengguna belum mengetik operand berikutnya.
    final int effectiveLength =
        tokens.last is OperatorToken ? tokens.length - 1 : tokens.length;
    if (effectiveLength <= 0) {
      return const _EvaluationResult(amount: 0);
    }

    final List<double> values = <double>[];
    final List<CalculatorOperator> ops = <CalculatorOperator>[];

    for (int i = 0; i < effectiveLength; i++) {
      final CalculatorToken token = tokens[i];
      switch (token) {
        case NumberToken(:final String raw):
          final double? parsed = double.tryParse(_trimTrailingDecimalPoint(raw));
          if (parsed == null || !parsed.isFinite) {
            return const _EvaluationResult(error: CalculatorError.exceedsMax);
          }
          values.add(parsed);
        case OperatorToken(:final CalculatorOperator operator):
          ops.add(operator);
      }
    }

    if (values.isEmpty) {
      return const _EvaluationResult(amount: 0);
    }

    // Lapis 1: Selesaikan perkalian (×) dan pembagian (÷) dari kiri ke kanan.
    final List<double> reducedValues = <double>[values.first];
    final List<CalculatorOperator> reducedOps = <CalculatorOperator>[];

    for (int i = 0; i < ops.length && i + 1 < values.length; i++) {
      final CalculatorOperator op = ops[i];
      final double rhs = values[i + 1];
      if (op == CalculatorOperator.multiply) {
        reducedValues[reducedValues.length - 1] *= rhs;
      } else if (op == CalculatorOperator.divide) {
        if (rhs == 0) {
          return const _EvaluationResult(error: CalculatorError.divisionByZero);
        }
        reducedValues[reducedValues.length - 1] /= rhs;
      } else {
        reducedOps.add(op);
        reducedValues.add(rhs);
      }
    }

    // Lapis 2: Selesaikan penjumlahan (+) dan pengurangan (−) dari kiri ke kanan.
    double total = reducedValues.first;
    for (int i = 0; i < reducedOps.length && i + 1 < reducedValues.length; i++) {
      final CalculatorOperator op = reducedOps[i];
      final double rhs = reducedValues[i + 1];
      if (op == CalculatorOperator.add) {
        total += rhs;
      } else if (op == CalculatorOperator.subtract) {
        total -= rhs;
      }
    }

    if (!total.isFinite) {
      return const _EvaluationResult(error: CalculatorError.exceedsMax);
    }
    if (total < -1e-9) {
      return const _EvaluationResult(error: CalculatorError.negativeResult);
    }

    final int rounded = total.round();
    if (rounded < 0) {
      return const _EvaluationResult(error: CalculatorError.negativeResult);
    }
    if (rounded > maxAmount) {
      return const _EvaluationResult(error: CalculatorError.exceedsMax);
    }

    return _EvaluationResult(amount: rounded);
  }

  static String _stripLeadingZeros(String digits) {
    final String stripped = digits.replaceFirst(RegExp(r'^0+'), '');
    return stripped.isEmpty ? '0' : stripped;
  }

  static String _trimTrailingDecimalPoint(String raw) {
    return raw.endsWith('.') ? raw.substring(0, raw.length - 1) : raw;
  }
}

class _EvaluationResult {
  const _EvaluationResult({
    this.amount,
    this.error,
  });

  final int? amount;
  final CalculatorError? error;
}
