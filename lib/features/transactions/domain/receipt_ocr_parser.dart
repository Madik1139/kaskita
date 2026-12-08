import '../../wallets/models/category_model.dart';
import '../models/smart_input_result.dart';
import 'smart_category_matcher.dart';

/// Fragmen baris teks hasil OCR beserta koordinat kotak pembatasnya
/// untuk merekonstruksi urutan baris visual pada struk multi-kolom.
class OcrLineBox {
  const OcrLineBox({
    required this.text,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get centerY => (top + bottom) / 2;

  double get height {
    final double h = (bottom - top).abs();
    return h < 1 ? 1 : h;
  }
}

/// Parser murni (tanpa dependensi UI/plugin) untuk mengekstrak nominal total,
/// nama toko/merchant, tanggal, dan kategori dari teks OCR struk belanja.
class ReceiptOcrParser {
  const ReceiptOcrParser._();

  /// Merekonstruksi teks OCR berbasis posisi koordinat (`boundingBox`) sehingga
  /// label kolom kiri (misal `TOTAL BELANJA :`) dan angka kolom kanan (`26,400`)
  /// yang sejajar horizontal kembali berada pada baris yang sama.
  static String reconstructVisualLines(List<OcrLineBox> rawBoxes) {
    final List<OcrLineBox> boxes = rawBoxes
        .where((OcrLineBox b) => b.text.trim().isNotEmpty)
        .toList()
      ..sort((OcrLineBox a, OcrLineBox b) {
        final int yCmp = a.centerY.compareTo(b.centerY);
        return yCmp != 0 ? yCmp : a.left.compareTo(b.left);
      });

    if (boxes.isEmpty) {
      return '';
    }

    final List<List<OcrLineBox>> rows = <List<OcrLineBox>>[];
    for (final OcrLineBox box in boxes) {
      int bestRowIdx = -1;
      double bestDeltaY = double.infinity;

      final int startIdx = rows.length > 4 ? rows.length - 4 : 0;
      for (int i = rows.length - 1; i >= startIdx; i--) {
        final List<OcrLineBox> row = rows[i];
        final bool overlapsHorizontally = row.any(
          (OcrLineBox other) =>
              box.left < other.right - 2 && box.right > other.left + 2,
        );
        if (overlapsHorizontally) {
          continue;
        }
        final double rowCenterY = row.fold<double>(
              0,
              (double sum, OcrLineBox b) => sum + b.centerY,
            ) /
            row.length;
        final double rowHeight = row.fold<double>(
              0,
              (double sum, OcrLineBox b) => sum + b.height,
            ) /
            row.length;
        final double refHeight =
            box.height > rowHeight ? box.height : rowHeight;
        final double deltaY = (box.centerY - rowCenterY).abs();
        if (deltaY <= refHeight * 0.72 && deltaY < bestDeltaY) {
          bestDeltaY = deltaY;
          bestRowIdx = i;
        }
      }

      if (bestRowIdx >= 0) {
        rows[bestRowIdx].add(box);
      } else {
        rows.add(<OcrLineBox>[box]);
      }
    }

    rows.sort((List<OcrLineBox> a, List<OcrLineBox> b) {
      final double ay =
          a.fold<double>(0, (double s, OcrLineBox x) => s + x.centerY) /
              a.length;
      final double by =
          b.fold<double>(0, (double s, OcrLineBox x) => s + x.centerY) /
              b.length;
      return ay.compareTo(by);
    });

    return rows.map((List<OcrLineBox> row) {
      row.sort((OcrLineBox a, OcrLineBox b) => a.left.compareTo(b.left));
      return row.map((OcrLineBox b) => b.text.trim()).join(' ');
    }).join('\n');
  }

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
    r'\b(?:sub\s*-?\s*total|subtotal|kembali(?:an)?|change|diskon|discount|hemat|potongan|promo|voucher|harga\s*jual|dpp|ppn|tax|pajak|service|rounding|pembulatan|qty|item|items|pcs|point|poin|member)\b',
    caseSensitive: false,
  );

  static final RegExp _specificTotalKeywords = RegExp(
    r'\b(?:grand\s*total|total\s*bayar|total\s*belanja|total\s*tagihan|jumlah\s*bayar|total\s*pembayaran|net\s*total|amount\s*due|total\s*due)\b',
    caseSensitive: false,
  );

  static final RegExp _highPriorityTotalKeywords = RegExp(
    r'\b(?:grand\s*total|total\s*bayar|total\s*belanja|total\s*tagihan|total\s*harga|jumlah\s*bayar|total\s*pembayaran|net\s*total|amount\s*due|total\s*due|total)\b',
    caseSensitive: false,
  );

  static final RegExp _exactPaymentLineKeywords = RegExp(
    r'\b(?:non\s*tunai|qris|debit|kredit|credit|gopay|ovo|dana|shopeepay|transfer|purchase|e-?wallet|virtual\s*account|edc|nominal|paid|dibayar)\b',
    caseSensitive: false,
  );

  static final RegExp _cashPaymentLineKeywords = RegExp(
    r'\b(?:tunai|cash|bayar)\b',
    caseSensitive: false,
  );

  static const List<MapEntry<String, String>> _knownMerchantPatterns =
      <MapEntry<String, String>>[
    MapEntry<String, String>(r'\b(?:indomaret|indomarco)\b', 'Indomaret'),
    MapEntry<String, String>(
      r'\b(?:alfamart|sumber\s+alfaria)\b',
      'Alfamart',
    ),
    MapEntry<String, String>(r'\b(?:alfamidi|midi\s+utama)\b', 'Alfamidi'),
    MapEntry<String, String>(r'\b(?:superindo|super\s+indo)\b', 'Superindo'),
    MapEntry<String, String>(r'\blawson\b', 'Lawson'),
    MapEntry<String, String>(r'\bfamily\s*mart\b', 'FamilyMart'),
    MapEntry<String, String>(r'\bcircle\s*k\b', 'Circle K'),
  ];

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
    int? bestSpecificTotal;
    int? bestGenericTotal;
    int? bestExactPayment;
    int? bestCashPayment;
    int? largestFallback;

    for (int i = 0; i < lines.length; i++) {
      final String line = lines[i];
      final bool hasIgnored = _ignoredTotalKeywords.hasMatch(line);

      // Priority 1: Baris GRAND TOTAL / TOTAL BELANJA / TOTAL BAYAR / TOTAL
      if (!hasIgnored && _highPriorityTotalKeywords.hasMatch(line)) {
        final bool isSpecific = _specificTotalKeywords.hasMatch(line);
        int? candidate;
        final List<int> amountsOnLine = _extractAmountsFromLine(line);
        if (amountsOnLine.isNotEmpty) {
          candidate = amountsOnLine.last;
        } else if (i + 1 < lines.length &&
            !_ignoredTotalKeywords.hasMatch(lines[i + 1]) &&
            !_highPriorityTotalKeywords.hasMatch(lines[i + 1]) &&
            !_exactPaymentLineKeywords.hasMatch(lines[i + 1]) &&
            !_cashPaymentLineKeywords.hasMatch(lines[i + 1])) {
          // Terkadang label "TOTAL" ada di satu baris dan angkanya di baris tepat di bawahnya
          final List<int> nextAmounts = _extractAmountsFromLine(lines[i + 1]);
          if (nextAmounts.isNotEmpty) {
            candidate = nextAmounts.last;
          }
        }
        if (candidate != null) {
          if (isSpecific) {
            bestSpecificTotal = candidate;
          } else if (bestGenericTotal == null ||
              candidate >= bestGenericTotal) {
            bestGenericTotal = candidate;
          }
          continue;
        }
      }

      // Priority 2a: Baris pembayaran pas non-tunai (NON TUNAI, QRIS, Debit, PURCHASE)
      if (!hasIgnored && _exactPaymentLineKeywords.hasMatch(line)) {
        final List<int> payAmounts = _extractAmountsFromLine(line);
        if (payAmounts.isNotEmpty) {
          bestExactPayment = payAmounts.last;
          continue;
        }
      }

      // Priority 2b: Baris pembayaran tunai / cash (bisa lebih besar dari total bila ada kembalian)
      if (!hasIgnored && _cashPaymentLineKeywords.hasMatch(line)) {
        final List<int> cashAmounts = _extractAmountsFromLine(line);
        if (cashAmounts.isNotEmpty) {
          final int candidate = cashAmounts.last;
          if (bestCashPayment == null || candidate > bestCashPayment) {
            bestCashPayment = candidate;
          }
        }
      }

      // Priority 3: Nominal terbesar yang valid (bukan baris kembalian/diskon/harga jual/dpp)
      if (!hasIgnored && !_looksLikeMetadataLine(line)) {
        for (final int val in _extractAmountsFromLine(line)) {
          if (largestFallback == null || val > largestFallback) {
            largestFallback = val;
          }
        }
      }
    }

    return bestSpecificTotal ??
        bestGenericTotal ??
        bestExactPayment ??
        bestCashPayment ??
        largestFallback;
  }

  static List<int> _extractAmountsFromLine(String line) {
    final List<int> results = <int>[];
    // Hapus format tanggal/waktu serta angka negatif/dalam kurung (potongan voucher/diskon)
    final String sanitized = line
        .replaceAll(RegExp(r'\b\d{1,2}[/\-.]\d{1,2}[/\-.]\d{2,4}\b'), ' ')
        .replaceAll(RegExp(r'\b\d{1,2}:\d{2}(?::\d{2})?\b'), ' ')
        .replaceAll(RegExp(r'\(\s*-?\s*\d[\d.,]*\s*\)'), ' ')
        .replaceAll(RegExp(r'(?:^|\s)-\s*\d[\d.,]*\b'), ' ');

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
            _exactPaymentLineKeywords.hasMatch(line) ||
            _cashPaymentLineKeywords.hasMatch(line))) {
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
    final int scanLimit = lines.length < 8 ? lines.length : 8;
    String? fallbackCandidate;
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
      fallbackCandidate ??= _formatMerchantTitle(line);
      // Jika baris header menyebut brand retail dikenal (misal "INDOMARET SUDIRMAN 12"),
      // langsung gunakan baris tersebut.
      for (final MapEntry<String, String> brand in _knownMerchantPatterns) {
        if (RegExp(brand.key, caseSensitive: false).hasMatch(line)) {
          return _formatMerchantTitle(line);
        }
      }
    }

    // Cek apakah keseluruhan struk menyebut brand retail populer (misal saat header
    // berisi alamat kantor pusat seperti "PT INDOMARCO PRISMATAMA / GEDUNG MENARA").
    final String joined = lines.join('\n');
    for (final MapEntry<String, String> brand in _knownMerchantPatterns) {
      if (RegExp(brand.key, caseSensitive: false).hasMatch(joined)) {
        return brand.value;
      }
    }

    return fallbackCandidate;
  }

  static bool _looksLikeMetadataLine(String line) {
    final String lower = line.toLowerCase();
    return RegExp(
          r'^(?:jl\.?|jalan|telp\.?|tlp\.?|phone|hp|wa|npwp|no\.|nota|struk|receipt|invoice|kasir|cashier|tgl\.?|tanggal|date|terima kasih|thank you|selamat datang|welcome|pt\.?|cv\.?|cabang|branch|gedung|menara|tower|boulevard|pantai\s+indah|komplek|komp\.?|ruko|kav\.?|blok|lt\.?|lantai|kec\.?|kecamatan|kel\.?|kelurahan|kab\.?|kabupaten|kota|prov\.?|jakarta|bandung|surabaya|medan|semarang|yogyakarta|depok|tangerang|bekasi|bogor)(?:\s|$|:|,)',
          caseSensitive: false,
        ).hasMatch(lower) ||
        RegExp(r'\bboulevard\b', caseSensitive: false).hasMatch(lower) ||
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
