import 'dart:collection';

/// Entri log diagnostik error non-PII (hanya tipe error, sumber, waktu, dan
/// frame teratas stack trace — tanpa pesan/nominal/nama kontak pengguna).
class DiagnosticErrorEntry {
  const DiagnosticErrorEntry({
    required this.timestamp,
    required this.source,
    required this.errorType,
    this.topStackFrame,
  });

  final DateTime timestamp;
  final String source;
  final String errorType;
  final String? topStackFrame;
}

/// Ring-buffer lokal in-memory berukuran terbatas untuk mencatat error
/// tak terduga pada mode rilis agar kendala produksi tetap dapat didiagnosis
/// tanpa menyimpan PII atau membebani memori.
class ErrorDiagnosticLog {
  ErrorDiagnosticLog({this.maxEntries = 50});

  static final ErrorDiagnosticLog instance = ErrorDiagnosticLog();

  final int maxEntries;
  final ListQueue<DiagnosticErrorEntry> _entries =
      ListQueue<DiagnosticErrorEntry>();

  List<DiagnosticErrorEntry> get entries =>
      List<DiagnosticErrorEntry>.unmodifiable(_entries);

  void record({
    required String source,
    required Object error,
    StackTrace? stackTrace,
    DateTime? timestamp,
  }) {
    if (_entries.length >= maxEntries) {
      _entries.removeFirst();
    }
    _entries.addLast(
      DiagnosticErrorEntry(
        timestamp: timestamp ?? DateTime.now(),
        source: source,
        errorType: error.runtimeType.toString(),
        topStackFrame: _extractTopFrame(stackTrace),
      ),
    );
  }

  void clear() => _entries.clear();

  static String? _extractTopFrame(StackTrace? stackTrace) {
    if (stackTrace == null) {
      return null;
    }
    for (final String rawLine in stackTrace.toString().split('\n')) {
      final String trimmed = rawLine.trim();
      if (trimmed.isNotEmpty) {
        return trimmed.length > 160 ? trimmed.substring(0, 160) : trimmed;
      }
    }
    return null;
  }
}
