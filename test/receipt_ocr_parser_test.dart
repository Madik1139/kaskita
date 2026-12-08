import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/features/transactions/domain/receipt_ocr_parser.dart';
import 'package:kaskita/features/transactions/models/smart_input_result.dart';
import 'package:kaskita/features/wallets/models/category_model.dart';

void main() {
  const List<CategoryModel> categories = <CategoryModel>[
    CategoryModel(
      id: 1,
      name: 'Makan & Minum',
      type: 'EXPENSE',
      iconName: 'utensils',
      colorHex: '#C83349',
      isDefault: true,
    ),
    CategoryModel(
      id: 2,
      name: 'Transport & BBM',
      type: 'EXPENSE',
      iconName: 'car',
      colorHex: '#D97706',
      isDefault: true,
    ),
    CategoryModel(
      id: 3,
      name: 'Belanja Harian',
      type: 'EXPENSE',
      iconName: 'shopping_bag',
      colorHex: '#0F5247',
      isDefault: true,
    ),
  ];

  group('ReceiptOcrParser', () {
    test('extracts total, merchant, date, and category from Indomaret receipt', () {
      const String ocrText = '''
PT. INDOMARCO PRISMATAMA
INDOMARET SUDIRMAN 12
JL. JEND SUDIRMAN NO 12
NPWP: 01.337.994.6-092.000
08/12/2026 11:24:10
AIR MINERAL 600ML     4.500
ROTI COKLAT          12.000
SABUN MANDI          28.500
SUBTOTAL             45.000
DISKON                2.000
TOTAL BELANJA        43.000
TUNAI                50.000
KEMBALI               7.000
TERIMA KASIH
''';

      final SmartInputResult result = ReceiptOcrParser.parse(
        ocrText,
        categories: categories,
        tempImagePath: '/tmp/receipt.jpg',
      );

      expect(result.trxType, 'EXPENSE');
      expect(result.amount, 43000);
      expect(result.note, 'Indomaret Sudirman 12');
      expect(result.matchedCategoryId, 3);
      expect(result.trxDate, DateTime(2026, 12, 8));
      expect(result.savePhoto, isFalse);
      expect(result.tempImagePath, '/tmp/receipt.jpg');
    });

    test('handles GRAND TOTAL label with amount on next line', () {
      const String ocrText = '''
WARUNG PADANG SEDERHANA
Tgl: 05 Des 2026
Nasi Rendang       35.000
Es Teh Manis        8.000
GRAND TOTAL
Rp 43.000
''';

      final SmartInputResult result = ReceiptOcrParser.parse(
        ocrText,
        categories: categories,
      );

      expect(result.amount, 43000);
      expect(result.note, 'Warung Padang Sederhana');
      expect(result.matchedCategoryId, 1);
      expect(result.trxDate, DateTime(2026, 12, 5));
      expect(result.savePhoto, isFalse);
    });

    test('extracts fuel receipt total from QRIS payment line when total label absent', () {
      const String ocrText = '''
SPBU PERTAMINA 34-12101
2026-12-01 09:15
PERTAMAX 3.5 L
QRIS Rp 45.500
''';

      final SmartInputResult result = ReceiptOcrParser.parse(
        ocrText,
        categories: categories,
      );

      expect(result.amount, 45500);
      expect(result.matchedCategoryId, 2);
      expect(result.trxDate, DateTime(2026, 12, 1));
    });

    test('returns safe defaults on empty OCR text', () {
      final SmartInputResult result = ReceiptOcrParser.parse(
        '   ',
        categories: categories,
      );

      expect(result.trxType, 'EXPENSE');
      expect(result.amount, isNull);
      expect(result.note, isNull);
      expect(result.savePhoto, isFalse);
    });

    test('ignores HARGA JUAL, DPP, VOUCHER, and Gedung Menara on Indomaret receipt', () {
      const String ocrText = '''
PT INDOMARCO PRISMATAMA
GEDUNG MENARA
INDOMARET BOULEVARD
PANTAI INDAH KAPUK
JAKARTA UTARA
BOJONG KONENG ATAS 32
JL. BOJONG KONENG NO. 32 KEL. CIBEUNYING
KEC. CIMENYAN, KAB. BANDUNG, 40191
NABATI RCHSE WFR 100 1 9500 9,500
VOUCHER : (1,600)
RJC CND RCH SMOTH130 1 31800 31,800
VOUCHER : (13,300)
TOTAL BELANJA : 26,400
NON TUNAI : 26,400
ANDA HEMAT : 14,900
: DPP= 34,107 PPN= 4,093
HARGA JUAL : 37,207
QR LIVIN-TRXID:T2A02612081221210101
NO:***************AAAB,PURCHASE:26,400
''';

      final SmartInputResult result = ReceiptOcrParser.parse(
        ocrText,
        categories: categories,
      );

      expect(result.amount, 26400);
      expect(result.note, 'Indomaret');
      expect(result.matchedCategoryId, 3);
    });

    test('reconstructs two-column ML Kit boxes even with slight tilt', () {
      const List<OcrLineBox> boxes = <OcrLineBox>[
        OcrLineBox(text: 'PT INDOMARCO PRISMATAMA', left: 20, top: 10, right: 260, bottom: 30),
        OcrLineBox(text: 'GEDUNG MENARA', left: 20, top: 34, right: 180, bottom: 52),
        OcrLineBox(text: 'TOTAL BELANJA :', left: 110, top: 300, right: 240, bottom: 324),
        OcrLineBox(text: 'NON TUNAI :', left: 130, top: 336, right: 240, bottom: 360),
        OcrLineBox(text: 'ANDA HEMAT :', left: 120, top: 372, right: 240, bottom: 396),
        // Kolom kanan terpisah blok & sedikit miring ke atas 6px
        OcrLineBox(text: '26,400', left: 290, top: 294, right: 360, bottom: 318),
        OcrLineBox(text: '26,400', left: 290, top: 330, right: 360, bottom: 354),
        OcrLineBox(text: '14,900', left: 290, top: 366, right: 360, bottom: 390),
        OcrLineBox(text: 'HARGA JUAL : 37,207', left: 20, top: 430, right: 220, bottom: 454),
      ];

      final String reconstructed = ReceiptOcrParser.reconstructVisualLines(boxes);
      expect(reconstructed, contains('TOTAL BELANJA : 26,400'));
      expect(reconstructed, contains('NON TUNAI : 26,400'));

      final SmartInputResult result = ReceiptOcrParser.parse(
        reconstructed,
        categories: categories,
      );
      expect(result.amount, 26400);
      expect(result.note, 'Indomaret');
    });

    test('still picks PURCHASE 26,400 over HARGA JUAL 37,207 if columns stay split', () {
      const String splitBlockOcr = '''
PT INDOMARCO PRISMATAMA
GEDUNG MENARA
TOTAL BELANJA :
NON TUNAI :
ANDA HEMAT :
26,400
26,400
14,900
: DPP= 34,107 PPN= 4,093
HARGA JUAL : 37,207
NO:***************AAAB,PURCHASE:26,400
''';

      final SmartInputResult result = ReceiptOcrParser.parse(
        splitBlockOcr,
        categories: categories,
      );

      expect(result.amount, 26400);
      expect(result.note, 'Indomaret');
    });
  });
}
