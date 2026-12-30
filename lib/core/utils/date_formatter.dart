/// Utilitas pemformatan tanggal gaya Money Manager (Realbyte) dengan dukungan
/// dua bahasa: Bahasa Indonesia (`id`) dan Bahasa Inggris (`en`).
class DateFormatter {
  DateFormatter._();

  static const List<String> _shortDaysId = <String>[
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _shortDaysEn = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _shortMonthsId = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _shortMonthsEn = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _fullMonthsId = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _fullMonthsEn = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static bool _isEn(String localeCode) =>
      localeCode.toLowerCase().startsWith('en');

  /// Mengembalikan string ISO `YYYY-MM-DD` untuk penyimpanan SQLite (hanya tanggal).
  static String toIsoDate(DateTime date) {
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Mengembalikan string ISO `YYYY-MM-DD HH:mm` (24 jam) untuk penyimpanan SQLite
  /// agar urutan transaksi harian dan tampilan detail menyimpan jam pencatatan.
  static String toIsoDateTime(DateTime date) {
    return '${toIsoDate(date)} ${time24(date)}';
  }

  /// Memeriksa apakah string tanggal mentah dari database memuat komponen jam
  /// eksplisit (misal `YYYY-MM-DD HH:mm` atau `YYYY-MM-DDTHH:mm`).
  /// Data lama berformat `YYYY-MM-DD` mengembalikan `false` agar tidak menampilkan `00:00`.
  static bool hasExplicitTime(String rawDate) {
    final String trimmed = rawDate.trim();
    if (trimmed.length < 16) {
      return false;
    }
    final String separator = trimmed[10];
    return (separator == ' ' || separator == 'T') && trimmed.indexOf(':', 11) > 10;
  }

  /// Mengembalikan format jam 24 jam (`HH:mm`, misal `18:54`).
  static String time24(DateTime date) {
    final String h = date.hour.toString().padLeft(2, '0');
    final String m = date.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Menggabungkan tanggal dari [date] dengan [hour] dan [minute].
  static DateTime combineDateAndTime(DateTime date, int hour, int minute) {
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  /// Mengembalikan angka tanggal 2 digit (misal `13`) untuk Header Harian Money Manager.
  static String dayNumber(DateTime date) => date.day.toString().padLeft(2, '0');

  /// Mengembalikan nama hari singkat (`Jum` untuk ID, `Fri` untuk EN).
  static String shortDayName(DateTime date, {String localeCode = 'id'}) {
    final List<String> days = _isEn(localeCode) ? _shortDaysEn : _shortDaysId;
    return days[date.weekday - 1];
  }

  /// Mengembalikan format `MM.YYYY` (misal `11.2026`) untuk Header Harian Money Manager.
  static String monthYearDot(DateTime date) =>
      '${date.month.toString().padLeft(2, '0')}.${date.year}';

  /// Mengembalikan format `13 Nov 2026` atau `13 Agu 2026` / `13 Aug 2026`.
  static String mediumDate(DateTime date, {String localeCode = 'id'}) {
    final List<String> months =
        _isEn(localeCode) ? _shortMonthsEn : _shortMonthsId;
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  /// Mengembalikan format `13 Nov 2026, 18:54` (format 24 jam).
  static String mediumDateTime(DateTime date, {String localeCode = 'id'}) {
    return '${mediumDate(date, localeCode: localeCode)}, ${time24(date)}';
  }

  /// Menghitung rentang siklus bulanan `(start, endInclusive)` berdasarkan
  /// tanggal mulai bulanan (`startDay` = `1..28`).
  /// - `startDay == 1`: bulan kalender standar (`1..akhir bulan`).
  /// - `startDay > 1`: misal `25` -> `25 bulan ini .. 24 bulan berikutnya`.
  static (DateTime start, DateTime endInclusive) cycleRangeForMonth(
    int year,
    int month, {
    int startDay = 1,
  }) {
    final int safeDay = startDay.clamp(1, 28);
    if (safeDay <= 1) {
      return (DateTime(year, month, 1), DateTime(year, month + 1, 0));
    }
    final DateTime start = DateTime(year, month, safeDay);
    final DateTime nextStart = DateTime(year, month + 1, safeDay);
    final DateTime endInclusive = nextStart.subtract(const Duration(days: 1));
    return (start, endInclusive);
  }

  /// Format ringkas rentang siklus (misal `25 Des – 24 Jan`).
  static String shortRangeLabel(
    DateTime start,
    DateTime endInclusive, {
    String localeCode = 'id',
  }) {
    final List<String> months =
        _isEn(localeCode) ? _shortMonthsEn : _shortMonthsId;
    final String s = '${start.day} ${months[start.month - 1]}';
    final String e = '${endInclusive.day} ${months[endInclusive.month - 1]}';
    return '$s – $e';
  }

  /// Memformat string tanggal mentah dari database (`YYYY-MM-DD` atau
  /// `YYYY-MM-DD HH:mm`): menampilkan jam hanya jika data memiliki jam eksplisit.
  static String formatRawDateTime(String rawDate, {String localeCode = 'id'}) {
    final DateTime? parsed = DateTime.tryParse(rawDate.trim());
    if (parsed == null) {
      return rawDate;
    }
    return hasExplicitTime(rawDate)
        ? mediumDateTime(parsed, localeCode: localeCode)
        : mediumDate(parsed, localeCode: localeCode);
  }

  /// Mengembalikan format `November 2026` sesuai bahasa aktif.
  static String fullMonthYear(DateTime date, {String localeCode = 'id'}) {
    final List<String> months =
        _isEn(localeCode) ? _fullMonthsEn : _fullMonthsId;
    return '${months[date.month - 1]} ${date.year}';
  }

  /// Mengembalikan format ringkas `Nov 2026` / `Des 2026` / `Dec 2026`
  /// untuk Header AppBar agar tetap lega di layar sempit.
  static String shortMonthYear(DateTime date, {String localeCode = 'id'}) {
    final List<String> months =
        _isEn(localeCode) ? _shortMonthsEn : _shortMonthsId;
    return '${months[date.month - 1]} ${date.year}';
  }

  /// Mengembalikan nama bulan singkat (`Jan`..`Des` / `Dec`) dari indeks 1..12.
  static String shortMonthByIndex(int month, {String localeCode = 'id'}) {
    final List<String> months =
        _isEn(localeCode) ? _shortMonthsEn : _shortMonthsId;
    return months[month - 1];
  }

  /// Mengembalikan nama bulan lengkap (`Januari`..`Desember` / `January`..`December`).
  static String monthName(int month, {String localeCode = 'id'}) {
    final List<String> months =
        _isEn(localeCode) ? _fullMonthsEn : _fullMonthsId;
    return months[month - 1];
  }
}
