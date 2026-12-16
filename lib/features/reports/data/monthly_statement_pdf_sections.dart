import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/monthly_statement_model.dart';
import '../models/report_models.dart';

/// Kumpulan pembangun blok visual PDF e-Statement bergaya *Tactile Financial Ledger*.
/// Catatan penting: Setiap bagian tabel mengembalikan `List<pw.Widget>` datar (tanpa
/// membungkus `pw.Table` di dalam `pw.Column`) agar `pw.MultiPage` dapat memecah baris
/// tabel lintas halaman secara otomatis tanpa memicu `TooManyPagesException`.
class StatementPdfSections {
  const StatementPdfSections._();

  static const PdfColor brandTeal = PdfColor.fromInt(0xFF0F5247);
  static const PdfColor paperBg = PdfColor.fromInt(0xFFF7F6F2);
  static const PdfColor surfaceSubtle = PdfColor.fromInt(0xFFEFECE6);
  static const PdfColor borderColor = PdfColor.fromInt(0xFFD6D3CC);
  static const PdfColor inkPrimary = PdfColor.fromInt(0xFF141518);
  static const PdfColor inkSecondary = PdfColor.fromInt(0xFF5C5F66);
  static const PdfColor positive = PdfColor.fromInt(0xFF0B7057);
  static const PdfColor negative = PdfColor.fromInt(0xFFBF2A40);
  static const PdfColor mutation = PdfColor.fromInt(0xFF1D4ED8);

  static pw.Widget buildTopBanner({
    required MonthlyStatementData data,
    required String headerSubtitle,
    required String periodTitle,
    required String printedAt,
    required bool isEn,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: paperBg,
        border: pw.Border.all(color: borderColor, width: 1),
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
                  color: brandTeal,
                  letterSpacing: 1.0,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                headerSubtitle,
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: inkSecondary,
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
                  color: inkPrimary,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                '${isEn ? 'Wallet' : 'Dompet'}: ${data.walletName}',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: brandTeal,
                ),
              ),
              pw.SizedBox(height: 1),
              pw.Text(
                '${isEn ? 'Printed' : 'Dicetak'}: $printedAt',
                style: const pw.TextStyle(fontSize: 8, color: inkSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget buildSummarySection({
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
                valueColor: inkPrimary,
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'TOTAL CASH IN' : 'TOTAL MASUK KAS',
                value: CurrencyFormatter.format(data.totalCashIn),
                valueColor: positive,
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'TOTAL CASH OUT' : 'TOTAL KELUAR KAS',
                value: CurrencyFormatter.format(data.totalCashOut),
                valueColor: negative,
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'CLOSING BALANCE' : 'SALDO AKHIR',
                value: CurrencyFormatter.format(data.closingBalance),
                valueColor: brandTeal,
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
                valueColor: positive,
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'PURE EXPENSE' : 'KONSUMSI MURNI',
                value: CurrencyFormatter.format(data.totalPureExpense),
                valueColor: negative,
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
                valueColor: data.netDifference >= 0 ? positive : negative,
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Expanded(
              child: _metricBox(
                label: isEn ? 'RECEIVABLES / SPLIT' : 'PIUTANG / TALANGAN',
                value: CurrencyFormatter.format(data.totalReceivableLent),
                valueColor: mutation,
              ),
            ),
          ],
        ),
      ],
    );
  }

  static List<pw.Widget> buildMonthlyBreakdownSection(
    MonthlyStatementData data, {
    required bool isEn,
  }) {
    if (data.monthlyBreakdown.isEmpty) {
      return const <pw.Widget>[];
    }
    return <pw.Widget>[
      _sectionTitle(
        isEn ? 'MONTHLY RECAP (${data.year})' : 'REKAP BULANAN (${data.year})',
      ),
      pw.SizedBox(height: 5),
      pw.Table(
        border: pw.TableBorder.all(color: borderColor, width: 0.5),
        columnWidths: const <int, pw.TableColumnWidth>{
          0: pw.FlexColumnWidth(1.5),
          1: pw.FlexColumnWidth(0.9),
          2: pw.FlexColumnWidth(1.6),
          3: pw.FlexColumnWidth(1.6),
          4: pw.FlexColumnWidth(1.6),
        },
        children: <pw.TableRow>[
          pw.TableRow(
            repeat: true,
            decoration: const pw.BoxDecoration(color: surfaceSubtle),
            children: <pw.Widget>[
              _cellHeader(isEn ? 'Month' : 'Bulan'),
              _cellHeader(
                isEn ? 'Trx' : 'Cat.',
                align: pw.TextAlign.right,
              ),
              _cellHeader(
                isEn ? 'Income' : 'Pemasukan',
                align: pw.TextAlign.right,
              ),
              _cellHeader(
                isEn ? 'Expense' : 'Konsumsi',
                align: pw.TextAlign.right,
              ),
              _cellHeader(
                isEn ? 'Net' : 'Selisih',
                align: pw.TextAlign.right,
              ),
            ],
          ),
          ...data.monthlyBreakdown.map((StatementMonthlySummaryItem m) {
            final String monthLabel = DateFormatter.monthName(
              m.month,
              localeCode: isEn ? 'en' : 'id',
            );
            return pw.TableRow(
              children: <pw.Widget>[
                _cellText(monthLabel, bold: m.transactionCount > 0),
                _cellText(
                  '${m.transactionCount}',
                  align: pw.TextAlign.right,
                  color: inkSecondary,
                ),
                _cellText(
                  m.income > 0 ? CurrencyFormatter.format(m.income) : '-',
                  align: pw.TextAlign.right,
                  color: m.income > 0 ? positive : inkSecondary,
                ),
                _cellText(
                  m.pureExpense > 0
                      ? CurrencyFormatter.format(m.pureExpense)
                      : '-',
                  align: pw.TextAlign.right,
                  color: m.pureExpense > 0 ? negative : inkSecondary,
                ),
                _cellText(
                  m.transactionCount > 0
                      ? CurrencyFormatter.format(
                          m.netDifference,
                          showPlusSign: m.netDifference > 0,
                        )
                      : '-',
                  align: pw.TextAlign.right,
                  color: m.transactionCount == 0
                      ? inkSecondary
                      : (m.netDifference >= 0 ? positive : negative),
                  bold: m.transactionCount > 0,
                ),
              ],
            );
          }),
        ],
      ),
    ];
  }

  static List<pw.Widget> buildCategorySection(
    List<CategoryBreakdownItem> categories, {
    required bool isEn,
  }) {
    if (categories.isEmpty) {
      return const <pw.Widget>[];
    }
    final List<CategoryBreakdownItem> topItems = categories.take(8).toList();
    return <pw.Widget>[
      _sectionTitle(
        isEn
            ? 'PURE EXPENSE BY CATEGORY'
            : 'RINGKASAN KONSUMSI PER KATEGORI',
      ),
      pw.SizedBox(height: 5),
      pw.Table(
        border: pw.TableBorder.all(color: borderColor, width: 0.5),
        columnWidths: const <int, pw.TableColumnWidth>{
          0: pw.FlexColumnWidth(3),
          1: pw.FlexColumnWidth(1.1),
          2: pw.FlexColumnWidth(1.6),
          3: pw.FlexColumnWidth(1),
        },
        children: <pw.TableRow>[
          pw.TableRow(
            repeat: true,
            decoration: const pw.BoxDecoration(color: surfaceSubtle),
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
                _cellText('${c.transactionCount}', align: pw.TextAlign.right),
                _cellText(
                  CurrencyFormatter.format(c.totalAmount),
                  align: pw.TextAlign.right,
                  bold: true,
                ),
                _cellText(
                  '${c.percentage.toStringAsFixed(1)}%',
                  align: pw.TextAlign.right,
                  color: inkSecondary,
                ),
              ],
            ),
          ),
        ],
      ),
    ];
  }

  static List<pw.Widget> buildEntriesSection(
    MonthlyStatementData data, {
    required bool isEn,
  }) {
    if (data.entries.isEmpty) {
      return <pw.Widget>[
        pw.Container(
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: borderColor, width: 0.75),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
          ),
          child: pw.Center(
            child: pw.Text(
              isEn
                  ? 'No transactions recorded during this period.'
                  : 'Tidak ada transaksi tercatat pada periode ini.',
              style: const pw.TextStyle(fontSize: 9.5, color: inkSecondary),
            ),
          ),
        ),
      ];
    }

    return <pw.Widget>[
      _sectionTitle(
        isEn
            ? 'TRANSACTION LEDGER (${data.entries.length} RECORDS)'
            : 'MUTASI TRANSAKSI (${data.entries.length} CATATAN)',
      ),
      pw.SizedBox(height: 5),
      pw.Table(
        border: pw.TableBorder.all(color: borderColor, width: 0.5),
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
            decoration: const pw.BoxDecoration(color: surfaceSubtle),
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
                _cellText(dateLabel, color: inkSecondary),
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
                          color: inkPrimary,
                        ),
                      ),
                      pw.SizedBox(height: 1),
                      pw.Text(
                        '${e.categoryLabel} • ${e.walletLabel}',
                        style: const pw.TextStyle(
                          fontSize: 7.2,
                          color: inkSecondary,
                        ),
                      ),
                      if (e.splitDetailLabel.isNotEmpty) ...<pw.Widget>[
                        pw.SizedBox(height: 1),
                        pw.Text(
                          e.splitDetailLabel,
                          style: const pw.TextStyle(
                            fontSize: 7,
                            color: mutation,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                _cellText(
                  e.cashIn > 0 ? CurrencyFormatter.format(e.cashIn) : '-',
                  align: pw.TextAlign.right,
                  color: e.cashIn > 0 ? positive : inkSecondary,
                  bold: e.cashIn > 0,
                ),
                _cellText(
                  e.cashOut > 0 ? CurrencyFormatter.format(e.cashOut) : '-',
                  align: pw.TextAlign.right,
                  color: e.cashOut > 0
                      ? (e.trxType == 'EXPENSE' ? negative : mutation)
                      : inkSecondary,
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
    ];
  }

  static pw.Widget _sectionTitle(String text) => pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
          color: inkPrimary,
          letterSpacing: 0.4,
        ),
      );

  static pw.Widget _metricBox({
    required String label,
    required String value,
    required PdfColor valueColor,
    bool shaded = false,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: pw.BoxDecoration(
        color: shaded ? paperBg : PdfColors.white,
        border: pw.Border.all(color: borderColor, width: 0.75),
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
              color: inkSecondary,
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
          color: inkPrimary,
        ),
      ),
    );
  }

  static pw.Widget _cellText(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    PdfColor color = inkPrimary,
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
