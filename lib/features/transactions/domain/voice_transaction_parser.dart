import '../../wallets/models/category_model.dart';
import '../models/smart_input_result.dart';
import '../models/transaction_model.dart';
import 'smart_category_matcher.dart';

/// Parser murni (tanpa dependensi UI/SQLite) untuk mengubah transkrip suara
/// Bahasa Indonesia & Inggris menjadi data transaksi terstruktur.
///
/// Contoh yang didukung:
/// - "Makan siang nasi padang 35 ribu" -> EXPENSE, Rp35.000, Makan & Minum
/// - "Gaji bulan ini 5 juta" -> INCOME, Rp5.000.000, Gaji / Upah
/// - "Pinjamkan Budi 100 ribu kemarin" -> RECEIVABLE_OUT, Rp100.000, Budi, kemarin
/// - "Beli bensin pertamax dua puluh lima ribu" -> EXPENSE, Rp25.000, Transport
class VoiceTransactionParser {
  const VoiceTransactionParser._();

  static const Map<String, int> _idUnits = <String, int>{
    'nol': 0, 'satu': 1, 'dua': 2, 'tiga': 3, 'empat': 4, 'lima': 5,
    'enam': 6, 'tujuh': 7, 'delapan': 8, 'sembilan': 9,
    'sepuluh': 10, 'sebelas': 11,
  };

  static const List<String> _receivableKeywords = <String>[
    'pinjamkan', 'pinjemin', 'dipinjam', 'piutang', 'kasih pinjam',
    'minjemin', 'talangi', 'talangin', 'lent', 'loaned',
  ];

  static const List<String> _payableKeywords = <String>[
    'hutang', 'utang', 'ngutang', 'pinjam dari', 'pinjem dari',
    'pinjam ke', 'pinjem ke', 'borrowed', 'owe',
  ];

  static const List<String> _incomeKeywords = <String>[
    'pemasukan', 'terima', 'dapat', 'dapet', 'gaji', 'gajian', 'upah',
    'bonus', 'omzet', 'hasil usaha', 'penjualan', 'dibayar', 'masuk',
    'cashback', 'reimburse', 'income', 'salary', 'received', 'earned',
  ];

  static SmartInputResult parse(
    String rawTranscript, {
    List<CategoryModel> categories = const <CategoryModel>[],
    List<ContactOptionModel> contacts = const <ContactOptionModel>[],
    DateTime? now,
  }) {
    final String cleanedInput = rawTranscript.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleanedInput.isEmpty) {
      return const SmartInputResult();
    }

    final DateTime reference = now ?? DateTime.now();
    final String trxType = _detectTransactionType(cleanedInput);
    final ({DateTime? date, String remaining}) dateResult =
        _extractDate(cleanedInput, reference);
    final ({int? amount, String remaining}) amountResult =
        _extractAmount(dateResult.remaining);

    final int? categoryId = SmartCategoryMatcher.matchCategoryId(
      rawText: cleanedInput,
      trxType: trxType,
      categories: categories,
    );

    final ContactOptionModel? matchedContact =
        (trxType == 'RECEIVABLE_OUT' || trxType == 'DEBT_IN')
            ? SmartCategoryMatcher.matchContact(
                rawText: cleanedInput,
                contacts: contacts,
              )
            : null;

    final String cleanNote = _buildCleanNote(amountResult.remaining);

    return SmartInputResult(
      trxType: trxType,
      amount: amountResult.amount,
      note: cleanNote.isNotEmpty ? cleanNote : null,
      matchedCategoryId: categoryId,
      matchedContactId: matchedContact?.id,
      matchedContactName: matchedContact?.name,
      trxDate: dateResult.date,
      rawText: cleanedInput,
    );
  }

  static String _detectTransactionType(String text) {
    final String lower = text.toLowerCase();
    for (final String kw in _receivableKeywords) {
      if (_containsPhrase(lower, kw)) {
        return 'RECEIVABLE_OUT';
      }
    }
    for (final String kw in _payableKeywords) {
      if (_containsPhrase(lower, kw)) {
        return 'DEBT_IN';
      }
    }
    for (final String kw in _incomeKeywords) {
      if (_containsPhrase(lower, kw)) {
        return 'INCOME';
      }
    }
    return 'EXPENSE';
  }

  static ({DateTime? date, String remaining}) _extractDate(
    String text,
    DateTime reference,
  ) {
    final DateTime today = DateTime(reference.year, reference.month, reference.day);

    final RegExp daysAgoPattern = RegExp(
      r'\b(\d+)\s+(?:hari\s+(?:lalu|yang\s+lalu)|days?\s+ago)\b',
      caseSensitive: false,
    );
    final RegExpMatch? daysAgoMatch = daysAgoPattern.firstMatch(text);
    if (daysAgoMatch != null) {
      final int days = int.tryParse(daysAgoMatch.group(1) ?? '') ?? 0;
      if (days > 0 && days <= 365) {
        return (
          date: today.subtract(Duration(days: days)),
          remaining: text.replaceRange(daysAgoMatch.start, daysAgoMatch.end, ' '),
        );
      }
    }

    final RegExp twoDaysAgoPattern = RegExp(
      r'\b(?:kemarin\s+lusa|dua\s+hari\s+(?:lalu|yang\s+lalu))\b',
      caseSensitive: false,
    );
    final RegExpMatch? twoDaysMatch = twoDaysAgoPattern.firstMatch(text);
    if (twoDaysMatch != null) {
      return (
        date: today.subtract(const Duration(days: 2)),
        remaining: text.replaceRange(twoDaysMatch.start, twoDaysMatch.end, ' '),
      );
    }

    final RegExp yesterdayPattern = RegExp(
      r'\b(?:kemarin|kemaren|yesterday)\b',
      caseSensitive: false,
    );
    final RegExpMatch? yMatch = yesterdayPattern.firstMatch(text);
    if (yMatch != null) {
      return (
        date: today.subtract(const Duration(days: 1)),
        remaining: text.replaceRange(yMatch.start, yMatch.end, ' '),
      );
    }

    final RegExp todayPattern = RegExp(
      r'\b(?:hari\s+ini|tadi|barusan|today)\b',
      caseSensitive: false,
    );
    final RegExpMatch? tMatch = todayPattern.firstMatch(text);
    if (tMatch != null) {
      return (
        date: today,
        remaining: text.replaceRange(tMatch.start, tMatch.end, ' '),
      );
    }

    return (date: null, remaining: text);
  }

  static ({int? amount, String remaining}) _extractAmount(String text) {
    // 1. Angka digit + akhiran juta/ribu/rb/k (+ opsional pecahan misal "35 ribu 500")
    final RegExp numericWithUnit = RegExp(
      r'(?:rp\.?\s*)?(\d+(?:[.,]\d+)?)\s*(juta|jt|million|m|ribu|rb|k)\b(?:\s+(\d{1,3}))?(?:\s*rupiah)?',
      caseSensitive: false,
    );
    final RegExpMatch? unitMatch = numericWithUnit.firstMatch(text);
    if (unitMatch != null) {
      final String numStr = unitMatch.group(1) ?? '';
      final String unit = (unitMatch.group(2) ?? '').toLowerCase();
      final String? tailStr = unitMatch.group(3);
      final double? parsed = double.tryParse(numStr.replaceAll(',', '.'));
      if (parsed != null && parsed > 0) {
        final int multiplier =
            (unit == 'juta' || unit == 'jt' || unit == 'million' || unit == 'm')
                ? 1000000
                : 1000;
        int total = (parsed * multiplier).round();
        if (tailStr != null) {
          final int tailVal = int.tryParse(tailStr) ?? 0;
          if (multiplier == 1000000) {
            total += tailVal * 1000;
          } else {
            total += tailVal;
          }
        }
        if (total > 0) {
          return (
            amount: total,
            remaining: text.replaceRange(unitMatch.start, unitMatch.end, ' '),
          );
        }
      }
    }

    // 3. Angka numerik Rupiah langsung (misal "Rp 45.000", "45.000", "35000")
    final RegExp plainNumeric = RegExp(
      r'(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{3,9})(?:\s*(?:rupiah|idr))?\b',
      caseSensitive: false,
    );
    final RegExpMatch? plainMatch = plainNumeric.firstMatch(text);
    if (plainMatch != null) {
      final String digitsOnly =
          (plainMatch.group(1) ?? '').replaceAll(RegExp(r'[.,]'), '');
      final int? value = int.tryParse(digitsOnly);
      if (value != null && value >= 100 && value <= 999999999) {
        return (
          amount: value,
          remaining: text.replaceRange(plainMatch.start, plainMatch.end, ' '),
        );
      }
    }

    // 4. Angka terbilang Bahasa Indonesia (misal "dua puluh lima ribu", "seratus lima puluh ribu")
    final ({int? amount, String remaining}) spokenResult =
        _extractIndonesianSpokenAmount(text);
    if (spokenResult.amount != null) {
      return spokenResult;
    }

    return (amount: null, remaining: text);
  }

  static ({int? amount, String remaining}) _extractIndonesianSpokenAmount(
    String text,
  ) {
    final List<RegExpMatch> tokenMatches =
        RegExp(r'\S+').allMatches(text).toList();
    if (tokenMatches.isEmpty) {
      return (amount: null, remaining: text);
    }

    int bestStart = -1;
    int bestEnd = -1;
    int bestValue = 0;

    int i = 0;
    while (i < tokenMatches.length) {
      if (!_isIndonesianNumberToken(_cleanToken(tokenMatches[i].group(0)!))) {
        i++;
        continue;
      }
      int j = i;
      final List<String> slice = <String>[];
      while (j < tokenMatches.length) {
        final String tok = _cleanToken(tokenMatches[j].group(0)!);
        if (_isIndonesianNumberToken(tok)) {
          slice.add(tok);
          j++;
        } else {
          break;
        }
      }
      final int? val = _parseIndonesianNumberTokens(slice);
      if (val != null && val >= 500 && val > bestValue) {
        bestValue = val;
        bestStart = tokenMatches[i].start;
        bestEnd = tokenMatches[j - 1].end;
      }
      i = j;
    }

    if (bestStart >= 0 && bestValue > 0) {
      String remaining = text.replaceRange(bestStart, bestEnd, ' ');
      remaining = remaining.replaceAll(
        RegExp(r'\b(?:rp\.?|rupiah)\b', caseSensitive: false),
        ' ',
      );
      return (amount: bestValue, remaining: remaining);
    }

    return (amount: null, remaining: text);
  }

  static String _cleanToken(String raw) =>
      raw.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');

  static bool _isIndonesianNumberToken(String token) {
    if (token.isEmpty) return false;
    return _idUnits.containsKey(token) ||
        token == 'belas' ||
        token == 'puluh' ||
        token == 'seratus' ||
        token == 'ratus' ||
        token == 'seribu' ||
        token == 'ribu' ||
        token == 'sejuta' ||
        token == 'juta' ||
        token == 'setengah';
  }

  static int? _parseIndonesianNumberTokens(List<String> tokens) {
    if (tokens.isEmpty) return null;
    int total = 0;
    int current = 0;
    bool hasHalf = false;
    bool hasScale = false;

    for (final String token in tokens) {
      if (_idUnits.containsKey(token)) {
        current += _idUnits[token]!;
      } else if (token == 'belas') {
        current = (current == 0 ? 1 : current) + 10;
      } else if (token == 'puluh') {
        current = (current == 0 ? 1 : current) * 10;
      } else if (token == 'seratus') {
        current += 100;
        hasScale = true;
      } else if (token == 'ratus') {
        current = (current == 0 ? 1 : current) * 100;
        hasScale = true;
      } else if (token == 'seribu') {
        total += 1000;
        hasScale = true;
      } else if (token == 'ribu') {
        final double base = (current == 0 && !hasHalf ? 1 : current) +
            (hasHalf ? 0.5 : 0.0);
        total += (base * 1000).round();
        current = 0;
        hasHalf = false;
        hasScale = true;
      } else if (token == 'sejuta') {
        total += 1000000;
        hasScale = true;
      } else if (token == 'juta') {
        final double base = (current == 0 && !hasHalf ? 1 : current) +
            (hasHalf ? 0.5 : 0.0);
        total += (base * 1000000).round();
        current = 0;
        hasHalf = false;
        hasScale = true;
      } else if (token == 'setengah') {
        hasHalf = true;
      }
    }

    total += current;
    if (!hasScale && total < 1000) {
      return null;
    }
    return total > 0 ? total : null;
  }

  static String _buildCleanNote(String raw) {
    String note = raw.trim();
    // Hapus kata pembuka perintah dikte yang umum
    note = note.replaceFirst(
      RegExp(
        r'^(?:tolong\s+)?(?:catat(?:kan)?|tambahkan|tambah|input|rekam|record|add)\s+(?:pengeluaran|pemasukan|transaksi|catatan)?\s*',
        caseSensitive: false,
      ),
      '',
    );
    // Hapus sisa kata penghubung nominal di akhir
    note = note.replaceAll(
      RegExp(r'\b(?:sebesar|senilai|harga(?:nya)?|rp\.?|rupiah)\b',
          caseSensitive: false),
      ' ',
    );
    note = note.replaceAll(RegExp(r'\s+'), ' ').trim();
    note = note.replaceAll(RegExp(r'^[,.\-:;\s]+|[,.\-:;\s]+$'), '').trim();
    if (note.isEmpty) {
      return '';
    }
    return note[0].toUpperCase() + note.substring(1);
  }

  static bool _containsPhrase(String haystack, String phrase) {
    final String escaped = RegExp.escape(phrase);
    return RegExp('(?:^|[^a-z0-9])$escaped(?:[^a-z0-9]|\$)').hasMatch(haystack);
  }
}
