import '../../wallets/models/category_model.dart';
import '../models/smart_input_result.dart';
import 'smart_category_matcher.dart';

/// Parser murni (tanpa dependensi UI/plugin) untuk mengekstrak nominal total,
/// nama toko/merchant, tanggal, dan kategori dari teks OCR struk belanja.
class ReceiptOcrParser {
  const ReceiptOcrParser._();

  static const Map<String, int> _monthLookup = <String, int>{
    'jan': 1,
    'januari': 1,
    'january': 1,
    'feb': 2,
    'februari': 2,
    'february': 2,
    'mar': 3,
    'maret': 3,
    'march': 3,
    'apr': 4,
    'april': 4,
    'mei': 5,
    'may': 5,
    'jun': 6,
    'juni': 6,
    'june': 6,
    'jul': 7,
    'juli': 7,
    'july': 7,
    'agu': 8,
    'agt': 8,
    'agustus': 8,
    'aug': 8,
    'august': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'okt': 10,
    'oktober': 10,
    'oct': 10,
    'october': 10,
    'nov': 11,
    'november': 11,
    'des': 12,
    'desember': 12,
    'dec': 12,
    'december': 12,
  };

  static final RegExp _ignoredTotalKeywords = RegExp(
    r'\b(?:sub\s*-?\s*total|subtotal|kembali(?:an)?|change|diskon|discount|hemat|potongan|promo|voucher|ppn|tax|pajak|service|qty|item|items|pcs|point|poin|member)\b',
    caseSensitive: false,
  );

  static final RegExp _highPriorityTotalKeywords = RegExp(
    r'\b(?:grand\s*total|total\s*bayar|total\s*belanja|total\s*tagihan|total\s*harga|jumlah\s*bayar|total\s*pembayaran|net\s*total|amount\s*due|total\s*due|total)\b',
    caseSensitive: false,
  );

  static final RegExp _paymentLineKeywords = RegExp(
    r'\b(?:qris|debit|kredit|credit|gopay|ovo|dana|shopeepay|transfer|tunai|cash|bayar|nominal|paid)\b',
    caseSensitive: false,
  );

  static SmartInputResult parse(
    String rawOcrText, {
    List<CategoryModel> categories = const <CategoryModel>[],
    String? tempImagePath,
    bool savePhoto = false,
  }) {
    final List<String> lines = rawOcrText
        .split(RegExp(r'\r?\n'))
        .map((String l) => l.trim().replaceAll(RegExp(r'\s+'), ' '))
        .where((String l) => l.isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      return SmartInputResult(
        trxType: 'EXPENSE',
        rawText: rawOcrText.trim(),
        tempImagePath: tempImagePath,
        savePhoto: savePhoto,
      );
    }

    final int? totalAmount = _extractTotalAmount(lines);
    final String? merchantName = _extractMerchantName(lines);
    final DateTime? parsedDate = _extractReceiptDate(lines);
    final int? categoryId = SmartCategoryMatcher.matchCategoryId(
      rawText: '${merchantName ?? ''} $rawOcrText',
      trxType: 'EXPENSE',
      categories: categories,
    );

    return SmartInputResult(
      trxType: 'EXPENSE',
      amount: totalAmount,
      note: merchantName,
      matchedCategoryId: categoryId,
      trxDate: parsedDate,
      rawText: rawOcrText.trim(),
      tempImagePath: tempImagePath,
      savePhoto: savePhoto,
    );
  }

  static int? _extractTotalAmount(List<String> lines) {
    int? bestHighPriority;
    int? bestPaymentLine;
    int? largestFallback;

    for (int i = 0; i < lines.length; i++) {
      final String line = lines[i];
      final bool hasIgnored = _ignoredTotalKeywords.hasMatch(line);

      // Priority 1: Baris GRAND TOTAL / TOTAL BAYAR / TOTAL
      if (!hasIgnored && _highPriorityTotalKeywords.hasMatch(line)) {
        final List<int> amountsOnLine = _extractAmountsFromLine(line);
        if (amountsOnLine.isNotEmpty) {
          final int candidate = amountsOnLine.last;
          if (bestHighPriority == null || candidate >= bestHighPriority) {
            bestHighPriority = candidate;
          }
          continue;
        }
        // Terkadang label "TOTAL" ada di satu baris dan angkanya di baris tepat di bawahnya
        if (i + 1 < lines.length && !_ignoredTotalKeywords.hasMatch(lines[i + 1])) {
          final List<int> nextAmounts = _extractAmountsFromLine(lines[i + 1]);
          if (nextAmounts.isNotEmpty) {
            final int candidate = nextAmounts.last;
            if (bestHighPriority == null || candidate >= bestHighPriority) {
              bestHighPriority = candidate;
            }
          }
        }
      }

      // Priority 2: Baris metode pembayaran (QRIS, Debit, Tunai, Nominal)
      if (!hasIgnored && _paymentLineKeywords.hasMatch(line)) {
        final List<int> payAmounts = _extractAmountsFromLine(line);
        if (payAmounts.isNotEmpty) {
          final int candidate = payAmounts.last;
          if (bestPaymentLine == null || candidate > bestPaymentLine) {
            bestPaymentLine = candidate;
          }
        }
      }

      // Priority 3: Nominal terbesar yang valid (bukan baris kembalian/diskon/telepon)
      if (!hasIgnored && !_looksLikeMetadataLine(line)) {
        for (final int val in _extractAmountsFromLine(line)) {
          if (largestFallback == null || val > largestFallback) {
            largestFallback = val;
          }
        }
      }
    }

    return bestHighPriority ?? bestPaymentLine ?? largestFallback;
  }

  static List<int> _extractAmountsFromLine(String line) {
    final List<int> results = <int>[];
    // Hapus format tanggal/waktu agar angka tahun/jam tidak dianggap nominal
    final String sanitized = line
        .replaceAll(RegExp(r'\b\d{1,2}[/\-.]\d{1,2}[/\-.]\d{2,4}\b'), ' ')
        .replaceAll(RegExp(r'\b\d{1,2}:\d{2}(?::\d{2})?\b'), ' ');

    // Pola 1: Nominal dengan pemisah ribuan (contoh: Rp 45.000, 125,000, 45.000,00)
    final RegExp groupedPattern = RegExp(
      r'(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+)(?:[.,]\d{2}|,-)?\b',
      caseSensitive: false,
    );
    for (final RegExpMatch match in groupedPattern.allMatches(sanitized)) {
      final String digits =
          (match.group(1) ?? '').replaceAll(RegExp(r'[.,]'), '');
      final int? val = int.tryParse(digits);
      if (val != null && val >= 500 && val <= 500000000) {
        results.add(val);
      }
    }

    // Pola 2: Nominal eksplisit berawalan Rp tanpa pemisah (contoh: Rp25000)
    if (results.isEmpty) {
      final RegExp rpPlain = RegExp(
        r'\brp\.?\s*(\d{3,9})(?:[.,]\d{2}|,-)?\b',
        caseSensitive: false,
      );
      for (final RegExpMatch match in rpPlain.allMatches(sanitized)) {
        final int? val = int.tryParse(match.group(1) ?? '');
        if (val != null && val >= 500 && val <= 500000000) {
          results.add(val);
        }
      }
    }

    // Pola 3: Angka polos 4-8 digit pada baris yang memang berlabel total/bayar
    if (results.isEmpty &&
        (_highPriorityTotalKeywords.hasMatch(line) ||
            _paymentLineKeywords.hasMatch(line))) {
      final RegExp plainDigits = RegExp(r'\b(\d{4,8})\b');
      for (final RegExpMatch match in plainDigits.allMatches(sanitized)) {
        final int? val = int.tryParse(match.group(1) ?? '');
        if (val != null && val >= 500 && val <= 500000000) {
          results.add(val);
        }
      }
    }

    return results;
  }

  static String? _extractMerchantName(List<String> lines) {
    final int scanLimit = lines.length < 6 ? lines.length : 6;
    for (int i = 0; i < scanLimit; i++) {
      final String line = lines[i];
      if (line.length < 3 || line.length > 48) {
        continue;
      }
      if (_looksLikeMetadataLine(line)) {
        continue;
      }
      // Harus mengandung huruf yang dominan (bukan kode struk/angka)
      final int letters = RegExp(r'[A-Za-z]').allMatches(line).length;
      if (letters < 3) {
        continue;
      }
      if (_highPriorityTotalKeywords.hasMatch(line) ||
          _ignoredTotalKeywords.hasMatch(line)) {
        continue;
      }
      return _formatMerchantTitle(line);
    }
    return null;
  }

  static bool _looksLikeMetadataLine(String line) {
    final String lower = line.toLowerCase();
    return RegExp(
          r'^(?:jl\.?|jalan|telp\.?|tlp\.?|phone|hp|wa|npwp|no\.|nota|struk|receipt|invoice|kasir|cashier|tgl\.?|tanggal|date|terima kasih|thank you|selamat datang|welcome|pt\.?|cv\.?|cabang|branch)(?:\s|$|:)',
          caseSensitive: false,
        ).hasMatch(lower) ||
        RegExp(r'\b\d{10,}\b').hasMatch(line) ||
        RegExp(r'^[\d\s/\-.:=*#]+$').hasMatch(line);
  }

  static String _formatMerchantTitle(String raw) {
    final String cleaned =
        raw.replaceAll(RegExp(r'^[^A-Za-z0-9]+|[^A-Za-z0-9]+$'), '').trim();
    if (cleaned.isEmpty) {
      return raw;
    }
    final bool isAllCaps = cleaned == cleaned.toUpperCase() && cleaned.length > 4;
    if (!isAllCaps) {
      return cleaned;
    }
    return cleaned
        .split(' ')
        .map((String w) => w.isEmpty
            ? w
            : (w.length <= 2
                ? w
                : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}'))
        .join(' ');
  }

  static DateTime? _extractReceiptDate(List<String> lines) {
    final String fullText = lines.join('\n');

    // 1. YYYY-MM-DD
    final RegExp iso = RegExp(r'\b(20\d{2})[/\-.](\d{1,2})[/\-.](\d{1,2})\b');
    final RegExpMatch? isoMatch = iso.firstMatch(fullText);
    if (isoMatch != null) {
      final DateTime? dt = _safeDate(
        int.tryParse(isoMatch.group(1) ?? ''),
        int.tryParse(isoMatch.group(2) ?? ''),
        int.tryParse(isoMatch.group(3) ?? ''),
      );
      if (dt != null) return dt;
    }

    // 2. DD/MM/YYYY atau DD-MM-YYYY atau DD.MM.YY
    final RegExp dmy = RegExp(r'\b(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})\b');
    final RegExpMatch? dmyMatch = dmy.firstMatch(fullText);
    if (dmyMatch != null) {
      final int? d = int.tryParse(dmyMatch.group(1) ?? '');
      final int? m = int.tryParse(dmyMatch.group(2) ?? '');
      int? y = int.tryParse(dmyMatch.group(3) ?? '');
      if (y != null && y < 100) {
        y += 2000;
      }
      final DateTime? dt = _safeDate(y, m, d);
      if (dt != null) return dt;
    }

    // 3. DD MMM YYYY (misal "08 Des 2026" atau "08 Dec 2026")
    final RegExp namedMonth = RegExp(
      r'\b(\d{1,2})\s+([A-Za-z]{3,9})\s+(20\d{2})\b',
    );
    final RegExpMatch? namedMatch = namedMonth.firstMatch(fullText);
    if (namedMatch != null) {
      final int? d = int.tryParse(namedMatch.group(1) ?? '');
      final int? m = _monthLookup[(namedMatch.group(2) ?? '').toLowerCase()];
      final int? y = int.tryParse(namedMatch.group(3) ?? '');
      final DateTime? dt = _safeDate(y, m, d);
      if (dt != null) return dt;
    }

    return null;
  }

  static DateTime? _safeDate(int? year, int? month, int? day) {
    if (year == null || month == null || day == null) {
      return null;
    }
    if (year < 2020 || year > 2035 || month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    final DateTime candidate = DateTime(year, month, day);
    if (candidate.year != year ||
        candidate.month != month ||
        candidate.day != day) {
      return null;
    }
    return candidate;
  }
}
