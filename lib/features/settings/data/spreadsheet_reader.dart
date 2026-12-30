import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:csv/csv.dart';
import 'package:xml/xml.dart';

/// Pembaca spreadsheet ringan tanpa dependensi berat untuk `.xlsx` (OOXML),
/// `.csv`, `.tsv`, serta ekspor `.xls` (TSV / tabel HTML) dari Money Manager.
class SpreadsheetReader {
  const SpreadsheetReader._();

  /// Membaca byte file dan mengembalikan matriks baris `[row][col]`.
  static List<List<String>> readBytes(Uint8List bytes, {String fileName = ''}) {
    if (bytes.isEmpty) {
      return const <List<String>>[];
    }
    final String lowerName = fileName.toLowerCase();
    final bool isZipMagic = bytes.length >= 4 &&
        bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        bytes[2] == 0x03 &&
        bytes[3] == 0x04;

    if (isZipMagic || lowerName.endsWith('.xlsx')) {
      return _readXlsx(bytes);
    }

    final String text = _decodeText(bytes);
    final String trimmed = text.trimLeft();
    if (trimmed.startsWith('<') &&
        (trimmed.toLowerCase().contains('<table') ||
            trimmed.toLowerCase().contains('<tr'))) {
      return _readHtmlTable(text);
    }
    return _readDelimitedText(text);
  }

  static String _decodeText(Uint8List bytes) {
    // Strip UTF-8 BOM if present
    if (bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF) {
      return utf8.decode(bytes.sublist(3), allowMalformed: true);
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  static List<List<String>> _readXlsx(Uint8List bytes) {
    final Archive archive = ZipDecoder().decodeBytes(bytes);
    final List<String> sharedStrings = <String>[];

    final ArchiveFile? sharedFile = archive.findFile('xl/sharedStrings.xml');
    if (sharedFile != null) {
      final String xmlStr = utf8.decode(
        sharedFile.content,
        allowMalformed: true,
      );
      final XmlDocument doc = XmlDocument.parse(xmlStr);
      for (final XmlElement si in doc.findAllElements('si')) {
        final StringBuffer sb = StringBuffer();
        for (final XmlElement t in si.findAllElements('t')) {
          sb.write(t.innerText);
        }
        sharedStrings.add(sb.toString());
      }
    }

    ArchiveFile? sheetFile = archive.findFile('xl/worksheets/sheet1.xml');
    sheetFile ??= archive.files.where((ArchiveFile f) {
      return f.isFile &&
          f.name.startsWith('xl/worksheets/sheet') &&
          f.name.endsWith('.xml');
    }).firstOrNull;
    if (sheetFile == null) {
      return const <List<String>>[];
    }

    final String sheetXml = utf8.decode(
      sheetFile.content,
      allowMalformed: true,
    );
    final XmlDocument sheetDoc = XmlDocument.parse(sheetXml);
    final List<List<String>> rows = <List<String>>[];

    for (final XmlElement rowEl in sheetDoc.findAllElements('row')) {
      final Map<int, String> cellMap = <int, String>{};
      int maxCol = -1;
      int fallbackCol = 0;

      for (final XmlElement cell in rowEl.findElements('c')) {
        final String? ref = cell.getAttribute('r');
        final int colIdx =
            ref != null ? _columnIndexFromRef(ref) : fallbackCol;
        fallbackCol = colIdx + 1;
        if (colIdx > maxCol) maxCol = colIdx;

        final String cellType = cell.getAttribute('t') ?? '';
        String value = '';
        if (cellType == 'inlineStr') {
          final StringBuffer sb = StringBuffer();
          for (final XmlElement t in cell.findAllElements('t')) {
            sb.write(t.innerText);
          }
          value = sb.toString();
        } else {
          final XmlElement? vEl = cell.getElement('v');
          final String raw = vEl?.innerText ?? '';
          if (cellType == 's') {
            final int? idx = int.tryParse(raw);
            if (idx != null && idx >= 0 && idx < sharedStrings.length) {
              value = sharedStrings[idx];
            }
          } else {
            value = raw;
          }
        }
        cellMap[colIdx] = value.trim();
      }

      if (maxCol >= 0) {
        final List<String> row = List<String>.generate(
          maxCol + 1,
          (int i) => cellMap[i] ?? '',
        );
        if (row.any((String s) => s.isNotEmpty)) {
          rows.add(row);
        }
      }
    }
    return rows;
  }

  static int _columnIndexFromRef(String ref) {
    int col = 0;
    for (int i = 0; i < ref.length; i++) {
      final int code = ref.codeUnitAt(i);
      if (code >= 65 && code <= 90) {
        col = col * 26 + (code - 64);
      } else if (code >= 97 && code <= 122) {
        col = col * 26 + (code - 96);
      } else {
        break;
      }
    }
    return col > 0 ? col - 1 : 0;
  }

  static List<List<String>> _readHtmlTable(String html) {
    final List<List<String>> rows = <List<String>>[];
    final RegExp trRegex = RegExp(
      r'<tr[^>]*>(.*?)</tr>',
      caseSensitive: false,
      dotAll: true,
    );
    final RegExp tdRegex = RegExp(
      r'<t[hd][^>]*>(.*?)</t[hd]>',
      caseSensitive: false,
      dotAll: true,
    );
    final RegExp tagStrip = RegExp(r'<[^>]*>');

    for (final RegExpMatch trMatch in trRegex.allMatches(html)) {
      final String trContent = trMatch.group(1) ?? '';
      final List<String> cells = <String>[];
      for (final RegExpMatch tdMatch in tdRegex.allMatches(trContent)) {
        final String raw = (tdMatch.group(1) ?? '')
            .replaceAll(tagStrip, '')
            .replaceAll('&amp;', '&')
            .replaceAll('&lt;', '<')
            .replaceAll('&gt;', '>')
            .replaceAll('&quot;', '"')
            .replaceAll('&nbsp;', ' ')
            .trim();
        cells.add(raw);
      }
      if (cells.any((String c) => c.isNotEmpty)) {
        rows.add(cells);
      }
    }
    return rows;
  }

  static List<List<String>> _readDelimitedText(String text) {
    final String normalized = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final List<String> nonEmptyLines = normalized
        .split('\n')
        .where((String l) => l.trim().isNotEmpty)
        .toList();
    if (nonEmptyLines.isEmpty) {
      return const <List<String>>[];
    }
    final String firstLine = nonEmptyLines.first;
    final int tabCount = '\t'.allMatches(firstLine).length;
    final int semiCount = ';'.allMatches(firstLine).length;
    final int commaCount = ','.allMatches(firstLine).length;

    final String delimiter;
    if (tabCount >= semiCount && tabCount >= commaCount && tabCount > 0) {
      delimiter = '\t';
    } else if (semiCount > commaCount && semiCount > 0) {
      delimiter = ';';
    } else {
      delimiter = ',';
    }

    final List<List<dynamic>> parsed = CsvDecoder(
      fieldDelimiter: delimiter,
    ).convert(normalized);

    return parsed
        .map(
          (List<dynamic> row) =>
              row.map((dynamic cell) => cell.toString().trim()).toList(),
        )
        .where((List<String> row) => row.any((String c) => c.isNotEmpty))
        .toList();
  }
}
