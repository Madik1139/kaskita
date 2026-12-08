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
  });
}
