import 'dart:isolate';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/monthly_statement_model.dart';
import 'monthly_statement_pdf_sections.dart';

/// Pembangun dokumen PDF e-Statement (Bulanan, Tahunan, & Rentang Kustom)
/// bergaya *Tactile Financial Ledger*.
/// Pembuatan dokumen dijalankan di background isolate agar UI tidak pernah freeze.
class MonthlyStatementPdfBuilder {
  const MonthlyStatementPdfBuilder._();

  static Uint8List? _cachedRegularFontBytes;
  static Uint8List? _cachedBoldFontBytes;

  static Future<({Uint8List? regular, Uint8List? bold})>
      _loadFontBytesCached() async {
    if (_cachedRegularFontBytes != null && _cachedBoldFontBytes != null) {
      return (
        regular: _cachedRegularFontBytes,
        bold: _cachedBoldFontBytes,
      );
    }
    try {
      final ByteData regularData =
          await rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf');
      final ByteData boldData =
          await rootBundle.load('assets/fonts/PlusJakartaSans-Bold.ttf');
      _cachedRegularFontBytes = regularData.buffer.asUint8List(
        regularData.offsetInBytes,
        regularData.lengthInBytes,
      );
      _cachedBoldFontBytes = boldData.buffer.asUint8List(
        boldData.offsetInBytes,
        boldData.lengthInBytes,
      );
      return (
        regular: _cachedRegularFontBytes,
        bold: _cachedBoldFontBytes,
      );
    } catch (_) {
      return (regular: null, bold: null);
    }
  }

  /// Menghasilkan byte dokumen `.pdf` A4 siap cetak / dibagikan tanpa memblokir UI.
  static Future<Uint8List> build(
    MonthlyStatementData data, {
    required String languageCode,
  }) async {
    final ({Uint8List? regular, Uint8List? bold}) fonts =
        await _loadFontBytesCached();
    return Isolate.run(
      () => _buildDocumentBytes(
        data: data,
        languageCode: languageCode,
        regularFontBytes: fonts.regular,
        boldFontBytes: fonts.bold,
      ),
    );
  }

  static Future<Uint8List> _buildDocumentBytes({
    required MonthlyStatementData data,
    required String languageCode,
    required Uint8List? regularFontBytes,
    required Uint8List? boldFontBytes,
  }) async {
    final bool isEn = languageCode.toLowerCase().startsWith('en');
    final String locale = isEn ? 'en' : 'id';

    final pw.ThemeData theme =
        (regularFontBytes != null && boldFontBytes != null)
            ? pw.ThemeData.withFont(
                base: pw.Font.ttf(ByteData.sublistView(regularFontBytes)),
                bold: pw.Font.ttf(ByteData.sublistView(boldFontBytes)),
              )
            : pw.ThemeData.withFont(
                base: pw.Font.helvetica(),
                bold: pw.Font.helveticaBold(),
              );

    final String docTitle = _resolveDocTitle(data.periodType, isEn: isEn);
    final String headerSubtitle =
        _resolveBannerSubtitle(data.periodType, isEn: isEn);
    final String runningHeaderTag =
        _resolveRunningHeaderTag(data.periodType, isEn: isEn);
    final String periodTitle = _resolvePeriodTitle(data, locale: locale);
    final String printedAt = DateFormatter.mediumDateTime(
      data.generatedAt,
      localeCode: locale,
    );

    final pw.Document doc = pw.Document(
      title: docTitle,
      author: AppConstants.appName,
      theme: theme,
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        maxPages: 200,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 32),
        header: (pw.Context ctx) => ctx.pageNumber == 1
            ? pw.SizedBox.shrink()
            : pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 10),
                padding: const pw.EdgeInsets.only(bottom: 6),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(
                      color: StatementPdfSections.borderColor,
                      width: 0.75,
                    ),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: <pw.Widget>[
                    pw.Text(
                      'KASKITA • $runningHeaderTag',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                        color: StatementPdfSections.brandTeal,
                      ),
                    ),
                    pw.Text(
                      '$periodTitle • ${data.walletName}',
                      style: const pw.TextStyle(
                        fontSize: 8.5,
                        color: StatementPdfSections.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
        footer: (pw.Context ctx) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(
                color: StatementPdfSections.borderColor,
                width: 0.75,
              ),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: <pw.Widget>[
              pw.Text(
                isEn
                    ? 'Generated offline by KasKita • $printedAt'
                    : 'Dibuat otomatis secara offline oleh KasKita • $printedAt',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: StatementPdfSections.inkSecondary,
                ),
              ),
              pw.Text(
                isEn
                    ? 'Page ${ctx.pageNumber} of ${ctx.pagesCount}'
                    : 'Hal ${ctx.pageNumber} dari ${ctx.pagesCount}',
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  color: StatementPdfSections.inkSecondary,
                ),
              ),
            ],
          ),
        ),
        build: (pw.Context ctx) => <pw.Widget>[
          StatementPdfSections.buildTopBanner(
            data: data,
            headerSubtitle: headerSubtitle,
            periodTitle: periodTitle,
            printedAt: printedAt,
            isEn: isEn,
          ),
          pw.SizedBox(height: 12),
          StatementPdfSections.buildSummarySection(data: data, isEn: isEn),
          if (data.monthlyBreakdown.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 14),
            ...StatementPdfSections.buildMonthlyBreakdownSection(
              data,
              isEn: isEn,
            ),
          ],
          if (data.categoryBreakdown.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 14),
            ...StatementPdfSections.buildCategorySection(
              data.categoryBreakdown,
              isEn: isEn,
            ),
          ],
          pw.SizedBox(height: 14),
          ...StatementPdfSections.buildEntriesSection(data, isEn: isEn),
        ],
      ),
    );

    return doc.save();
  }

  static String _resolveDocTitle(
    StatementPeriodType type, {
    required bool isEn,
  }) {
    switch (type) {
      case StatementPeriodType.annual:
        return isEn
            ? 'KasKita Annual e-Statement'
            : 'KasKita e-Statement Tahunan';
      case StatementPeriodType.custom:
        return isEn
            ? 'KasKita Custom e-Statement'
            : 'KasKita e-Statement Periode Kustom';
      case StatementPeriodType.monthly:
        return isEn
            ? 'KasKita Monthly e-Statement'
            : 'KasKita e-Statement Bulanan';
    }
  }

  static String _resolveBannerSubtitle(
    StatementPeriodType type, {
    required bool isEn,
  }) {
    switch (type) {
      case StatementPeriodType.annual:
        return isEn
            ? 'ANNUAL ACCOUNT E-STATEMENT'
            : 'E-STATEMENT / REKAP TAHUNAN';
      case StatementPeriodType.custom:
        return isEn
            ? 'CUSTOM PERIOD E-STATEMENT'
            : 'E-STATEMENT PERIODE KUSTOM';
      case StatementPeriodType.monthly:
        return isEn
            ? 'MONTHLY ACCOUNT E-STATEMENT'
            : 'E-STATEMENT / REKENING KORAN BULANAN';
    }
  }

  static String _resolveRunningHeaderTag(
    StatementPeriodType type, {
    required bool isEn,
  }) {
    switch (type) {
      case StatementPeriodType.annual:
        return isEn ? 'ANNUAL E-STATEMENT' : 'E-STATEMENT TAHUNAN';
      case StatementPeriodType.custom:
        return isEn ? 'CUSTOM E-STATEMENT' : 'E-STATEMENT KUSTOM';
      case StatementPeriodType.monthly:
        return isEn ? 'MONTHLY E-STATEMENT' : 'E-STATEMENT BULANAN';
    }
  }

  static String _resolvePeriodTitle(
    MonthlyStatementData data, {
    required String locale,
  }) {
    switch (data.periodType) {
      case StatementPeriodType.annual:
        return locale == 'en' ? 'Year ${data.year}' : 'Tahun ${data.year}';
      case StatementPeriodType.custom:
        final String start = DateFormatter.mediumDate(
          data.effectiveStartDate,
          localeCode: locale,
        );
        final String end = DateFormatter.mediumDate(
          data.effectiveEndDate,
          localeCode: locale,
        );
        return '$start - $end';
      case StatementPeriodType.monthly:
        return DateFormatter.fullMonthYear(
          DateTime(data.year, data.month, 1),
          localeCode: locale,
        );
    }
  }
}
