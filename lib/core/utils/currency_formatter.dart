import 'package:intl/intl.dart';

/// Utilitas pemformatan mata uang Rupiah untuk KasKita.
class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _numberOnlyFormat = NumberFormat.decimalPattern('id_ID');

  /// Format angka bulat ke format standar: `Rp 150.000` atau `-Rp 150.000`.
  static String format(int amount, {bool showPlusSign = false}) {
    final int absAmount = amount.abs();
    final String formatted = _idrFormat.format(absAmount);
    if (amount < 0) {
      return '-$formatted';
    }
    if (showPlusSign && amount > 0) {
      return '+$formatted';
    }
    return formatted;
  }

  /// Format angka tanpa simbol `Rp` (misal: `150.000`).
  static String formatDigitsOnly(int amount) {
    return _numberOnlyFormat.format(amount);
  }

  /// Format ringkas untuk sel kalender atau sumbu grafik (misal: `50rb`, `1,2jt` / `50K`, `1.2M`).
  static String formatCompact(
    int amount, {
    bool showSign = false,
    String localeCode = 'id',
  }) {
    final bool isEn = localeCode.toLowerCase().startsWith('en');
    final int abs = amount.abs();
    final String sign = amount < 0
        ? '-'
        : (showSign && amount > 0)
            ? '+'
            : '';

    if (abs >= 999500000) {
      final double val = abs / 1000000000;
      final String raw = val.toStringAsFixed(val >= 10 ? 0 : 1);
      final String numStr =
          raw.endsWith('.0') ? raw.substring(0, raw.length - 2) : raw;
      return '$sign${isEn ? numStr : numStr.replaceAll('.', ',')}${isEn ? 'B' : 'M'}';
    }
    if (abs >= 999500) {
      final double val = abs / 1000000;
      final String raw = val.toStringAsFixed(val >= 10 ? 0 : 1);
      final String numStr =
          raw.endsWith('.0') ? raw.substring(0, raw.length - 2) : raw;
      return '$sign${isEn ? numStr : numStr.replaceAll('.', ',')}${isEn ? 'M' : 'jt'}';
    }
    if (abs >= 1000) {
      final int val = (abs / 1000).round();
      return '$sign$val${isEn ? 'K' : 'rb'}';
    }
    return '$sign$abs';
  }
}

