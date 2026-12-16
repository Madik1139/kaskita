import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/monthly_statement_model.dart';
import '../models/report_models.dart';

/// Pembangun dokumen PDF e-Statement Bulanan bergaya *Tactile Financial Ledger*
/// (kertas hangat, garis tepi 1px tegas, tanpa gradien neon, ramah cetak).
class MonthlyStatementPdfBuilder {
  const MonthlyStatementPdfBuilder._();

  static const PdfColor _brandTeal = PdfColor.fromInt(0xFF0F5247);
  static const PdfColor _paperBg = PdfColor.fromInt(0xFFF7F6F2);
  static const PdfColor _surfaceSubtle = PdfColor.fromInt(0xFFEFECE6);
  static const PdfColor _borderColor = PdfColor.fromInt(0xFFD6D3CC);
  static const PdfColor _inkPrimary = PdfColor.fromInt(0xFF141518);
  static const PdfColor _inkSecondary = PdfColor.fromInt(0xFF5C5F66);
  static const PdfColor _positive = PdfColor.fromInt(0xFF0B7057);
  static const PdfColor _negative = PdfColor.fromInt(0xFFBF2A40);
  static const PdfColor _mutation = PdfColor.fromInt(0xFF1D4ED8);

  static Future<pw.ThemeData> _loadTheme() async {
    try {
      final ByteData regularData =
          await rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf');
      final ByteData boldData =
          await rootBundle.load('assets/fonts/PlusJakartaSans-Bold.ttf');
      final pw.Font baseFont = pw.Font.ttf(regularData);
      final pw.Font boldFont = pw.Font.ttf(boldData);
      return pw.ThemeData.withFont(
        base: baseFont,
        bold: boldFont,
      );
    } catch (_) {
      return pw.ThemeData.withFont(
        base: pw.Font.helvetica(),
        bold: pw.Font.helveticaBold(),
      );
    }
  }

  /// Menghasilkan byte dokumen `.pdf` A4 siap cetak / dibagikan.
  static Future<Uint8List> build(
    MonthlyStatementData data, {
    required String languageCode,
  }) async {
    final bool isEn = languageCode.toLowerCase().startsWith('en');
    final pw.ThemeData theme = await _loadTheme();
    final pw.Document doc = pw.Document(
      title: isEn
          ? 'KasKita Monthly e-Statement'
          : 'KasKita e-Statement Bulanan',
      author: AppConstants.appName,
      theme: theme,
    );

    final String periodTitle = DateFormatter.fullMonthYear(
      DateTime(data.year, data.month, 1),
      localeCode: isEn ? 'en' : 'id',
    );
    final String printedAt = DateFormatter.mediumDateTime(
      data.generatedAt,
      localeCode: isEn ? 'en' : 'id',
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 32),
        header: (pw.Context ctx) => ctx.pageNumber == 1
            ? pw.SizedBox.shrink()
            : pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 10),
                padding: const pw.EdgeInsets.only(bottom: 6),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: _borderColor, width: 0.75),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: <pw.Widget>[
                    pw.Text(
                      'KASKITA • ${isEn ? 'MONTHLY E-STATEMENT' : 'E-STATEMENT BULANAN'}',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                        color: _brandTeal,
                      ),
                    ),
                    pw.Text(
                      '$periodTitle • ${data.walletName}',
                      style: const pw.TextStyle(
                        fontSize: 8.5,
                        color: _inkSecondary,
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
              top: pw.BorderSide(color: _borderColor, width: 0.75),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: <pw.Widget>[
              pw.Text(
                isEn
                    ? 'Generated offline by KasKita • $printedAt'
                    : 'Dibuat otomatis secara offline oleh KasKita • $printedAt',
                style: const pw.TextStyle(fontSize: 8, color: _inkSecondary),
              ),
              pw.Text(
                isEn
                    ? 'Page ${ctx.pageNumber} of ${ctx.pagesCount}'
                    : 'Hal ${ctx.pageNumber} dari ${ctx.pagesCount}',
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  color: _inkSecondary,
                ),
              ),
            ],
          ),
        ),
        build: (pw.Context ctx) => <pw.Widget>[
          _buildTopBanner(
            data: data,
            periodTitle: periodTitle,
            printedAt: printedAt,
            isEn: isEn,
          ),
          pw.SizedBox(height: 12),
          _buildSummarySection(data: data, isEn: isEn),
          if (data.categoryBreakdown.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 14),
            _buildCategorySection(data.categoryBreakdown, isEn: isEn),
          ],
          pw.SizedBox(height: 14),
          _buildEntriesSection(data, isEn: isEn),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildTopBanner({
    required MonthlyStatementData data,
    required String periodTitle,
    required String printedAt,
    required bool isEn,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: _paperBg,
        border: pw.Border.all(color: _borderColor, width: 1),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(
                'KASKITA',
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: _brandTeal,
                  letterSpacing: 1.0,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                isEn
                    ? 'MONTHLY ACCOUNT E-STATEMENT'
                    : 'E-STATEMENT / REKENING KORAN BULANAN',
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _inkSecondary,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              pw.Text(
                periodTitle,
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: _inkPrimary,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                '${isEn ? 'Wallet' : 'Dompet'}: ${data.walletName}',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: _brandTeal,
                ),
              ),
              pw.SizedBox(height: 1),
              pw.Text(
                '${isEn ? 'Printed' : 'Dicetak'}: $printedAt',
                style: const pw.TextStyle(fontSize: 8, color: _inkSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSummarySection({
    required MonthlyStatementData data,
    required bool isEn,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        pw.Row(
          children: <pw.Widget>[
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'OPENING BALANCE' : 'SALDO AWAL',
                value: CurrencyFormatter.format(data.openingBalance),
                valueColor: _inkPrimary,
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'TOTAL CASH IN' : 'TOTAL MASUK KAS',
                value: CurrencyFormatter.format(data.totalCashIn),
                valueColor: _positive,
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'TOTAL CASH OUT' : 'TOTAL KELUAR KAS',
                value: CurrencyFormatter.format(data.totalCashOut),
                valueColor: _negative,
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'CLOSING BALANCE' : 'SALDO AKHIR',
                value: CurrencyFormatter.format(data.closingBalance),
                valueColor: _brandTeal,
                shaded: true,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Row(
          children: <pw.Widget>[
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'PURE INCOME' : 'PEMASUKAN MURNI',
                value: CurrencyFormatter.format(data.totalIncome),
                valueColor: _positive,
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'PURE EXPENSE' : 'KONSUMSI MURNI',
                value: CurrencyFormatter.format(data.totalPureExpense),
                valueColor: _negative,
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'NET DIFFERENCE' : 'SELISIH BERSIH',
                value: CurrencyFormatter.format(
                  data.netDifference,
                  showPlusSign: data.netDifference > 0,
                ),
                valueColor: data.netDifference >= 0 ? _positive : _negative,
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'RECEIVABLES / SPLIT' : 'PIUTANG / TALANGAN',
                value: CurrencyFormatter.format(data.totalReceivableLent),
                valueColor: _mutation,
              ),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _metricBox({
    required String label,
    required String value,
    required PdfColor valueColor,
    bool shaded = false,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: pw.BoxDecoration(
        color: shaded ? _paperBg : PdfColors.white,
        border: pw.Border.all(color: _borderColor, width: 0.75),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 6.5,
              fontWeight: pw.FontWeight.bold,
              color: _inkSecondary,
              letterSpacing: 0.3,
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildCategorySection(
    List<CategoryBreakdownItem> categories, {
    required bool isEn,
  }) {
    final List<CategoryBreakdownItem> topItems = categories.take(8).toList();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        pw.Text(
          isEn
              ? 'PURE EXPENSE BY CATEGORY'
              : 'RINGKASAN KONSUMSI PER KATEGORI',
          style: pw.TextStyle(
            fontSize: 8.5,
            fontWeight: pw.FontWeight.bold,
            color: _inkPrimary,
            letterSpacing: 0.4,
          ),
        ),
        pw.SizedBox(height: 5),
        pw.Table(
          border: pw.TableBorder.all(color: _borderColor, width: 0.5),
          columnWidths: const <int, pw.TableColumnWidth>{
            0: pw.FlexColumnWidth(3),
            1: pw.FlexColumnWidth(1.1),
            2: pw.FlexColumnWidth(1.6),
            3: pw.FlexColumnWidth(1),
          },
          children: <pw.TableRow>[
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: _surfaceSubtle),
              children: <pw.Widget>[
                _cellHeader(isEn ? 'Category' : 'Kategori'),
                _cellHeader(
                  isEn ? 'Records' : 'Catatan',
                  align: pw.TextAlign.right,
                ),
                _cellHeader(
                  isEn ? 'Amount' : 'Nominal',
                  align: pw.TextAlign.right,
                ),
                _cellHeader('%', align: pw.TextAlign.right),
              ],
            ),
            ...topItems.map(
              (CategoryBreakdownItem c) => pw.TableRow(
                children: <pw.Widget>[
                  _cellText(c.categoryName),
                  _cellText(
                    '${c.transactionCount}',
                    align: pw.TextAlign.right,
                  ),
                  _cellText(
                    CurrencyFormatter.format(c.totalAmount),
                    align: pw.TextAlign.right,
                    bold: true,
                  ),
                  _cellText(
                    '${c.percentage.toStringAsFixed(1)}%',
                    align: pw.TextAlign.right,
                    color: _inkSecondary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildEntriesSection(
    MonthlyStatementData data, {
    required bool isEn,
  }) {
    if (data.entries.isEmpty) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(16),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _borderColor, width: 0.75),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        ),
        child: pw.Center(
          child: pw.Text(
            isEn
                ? 'No transactions recorded during this period.'
                : 'Tidak ada transaksi tercatat pada periode ini.',
            style: const pw.TextStyle(fontSize: 9.5, color: _inkSecondary),
          ),
        ),
      );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        pw.Text(
          isEn
              ? 'TRANSACTION LEDGER (${data.entries.length} RECORDS)'
              : 'MUTASI TRANSAKSI (${data.entries.length} CATATAN)',
          style: pw.TextStyle(
            fontSize: 8.5,
            fontWeight: pw.FontWeight.bold,
            color: _inkPrimary,
            letterSpacing: 0.4,
          ),
        ),
        pw.SizedBox(height: 5),
        pw.Table(
          border: pw.TableBorder.all(color: _borderColor, width: 0.5),
          columnWidths: const <int, pw.TableColumnWidth>{
            0: pw.FlexColumnWidth(1.35),
            1: pw.FlexColumnWidth(3.35),
            2: pw.FlexColumnWidth(1.4),
            3: pw.FlexColumnWidth(1.4),
            4: pw.FlexColumnWidth(1.5),
          },
          children: <pw.TableRow>[
            pw.TableRow(
              repeat: true,
              decoration: const pw.BoxDecoration(color: _surfaceSubtle),
              children: <pw.Widget>[
                _cellHeader(isEn ? 'Date' : 'Tanggal'),
                _cellHeader(isEn ? 'Description' : 'Keterangan & Kategori'),
                _cellHeader(
                  isEn ? 'Cash In' : 'Masuk',
                  align: pw.TextAlign.right,
                ),
                _cellHeader(
                  isEn ? 'Cash Out' : 'Keluar',
                  align: pw.TextAlign.right,
                ),
                _cellHeader(
                  isEn ? 'Balance' : 'Saldo',
                  align: pw.TextAlign.right,
                ),
              ],
            ),
            ...data.entries.map((StatementEntryItem e) {
              final DateTime? parsed = DateTime.tryParse(e.trxDate);
              final String dateLabel = parsed != null
                  ? DateFormatter.mediumDate(
                      parsed,
                      localeCode: isEn ? 'en' : 'id',
                    )
                  : e.trxDate;
              return pw.TableRow(
                children: <pw.Widget>[
                  _cellText(dateLabel, color: _inkSecondary),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4.5,
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: <pw.Widget>[
                        pw.Text(
                          e.note,
                          style: pw.TextStyle(
                            fontSize: 8.2,
                            fontWeight: pw.FontWeight.bold,
                            color: _inkPrimary,
                          ),
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(
                          '${e.categoryLabel} • ${e.walletLabel}',
                          style: const pw.TextStyle(
                            fontSize: 7.2,
                            color: _inkSecondary,
                          ),
                        ),
                        if (e.splitDetailLabel.isNotEmpty) ...<pw.Widget>[
                          pw.SizedBox(height: 1),
                          pw.Text(
                            e.splitDetailLabel,
                            style: const pw.TextStyle(
                              fontSize: 7,
                              color: _mutation,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _cellText(
                    e.cashIn > 0 ? CurrencyFormatter.format(e.cashIn) : '-',
                    align: pw.TextAlign.right,
                    color: e.cashIn > 0 ? _positive : _inkSecondary,
                    bold: e.cashIn > 0,
                  ),
                  _cellText(
                    e.cashOut > 0 ? CurrencyFormatter.format(e.cashOut) : '-',
                    align: pw.TextAlign.right,
                    color: e.cashOut > 0
                        ? (e.trxType == 'EXPENSE' ? _negative : _mutation)
                        : _inkSecondary,
                    bold: e.cashOut > 0,
                  ),
                  _cellText(
                    CurrencyFormatter.format(e.runningBalance),
                    align: pw.TextAlign.right,
                    bold: true,
                  ),
                ],
              );
            }),
          ],
        ),
      ],
    );
  }

  static pw.Widget _cellHeader(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 7.8,
          fontWeight: pw.FontWeight.bold,
          color: _inkPrimary,
        ),
      ),
    );
  }

  static pw.Widget _cellText(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    PdfColor color = _inkPrimary,
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4.5),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
      ),
    );
  }
}
