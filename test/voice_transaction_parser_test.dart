import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/features/transactions/domain/voice_transaction_parser.dart';
import 'package:kaskita/features/transactions/models/smart_input_result.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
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
    CategoryModel(
      id: 4,
      name: 'Tagihan & Kuota',
      type: 'EXPENSE',
      iconName: 'zap',
      colorHex: '#1D4ED8',
      isDefault: true,
    ),
    CategoryModel(
      id: 10,
      name: 'Gaji / Upah',
      type: 'INCOME',
      iconName: 'briefcase',
      colorHex: '#0D7A5F',
      isDefault: true,
    ),
    CategoryModel(
      id: 11,
      name: 'Bonus / Pemberian',
      type: 'INCOME',
      iconName: 'gift',
      colorHex: '#1D4ED8',
      isDefault: true,
    ),
  ];

  const List<ContactOptionModel> contacts = <ContactOptionModel>[
    ContactOptionModel(
      id: 1,
      name: 'Budi Santoso',
      netBalance: 0,
      trustBadge: 'GOOD',
    ),
    ContactOptionModel(
      id: 2,
      name: 'Riko',
      netBalance: 0,
      trustBadge: 'GOOD',
    ),
  ];

  final DateTime refNow = DateTime(2026, 12, 8, 14, 0);

  group('VoiceTransactionParser', () {
    test('parses Indonesian expense with ribu shorthand and category', () {
      final SmartInputResult result = VoiceTransactionParser.parse(
        'Makan siang nasi padang 35 ribu',
        categories: categories,
        contacts: contacts,
        now: refNow,
      );

      expect(result.trxType, 'EXPENSE');
      expect(result.amount, 35000);
      expect(result.matchedCategoryId, 1);
      expect(result.note, 'Makan siang nasi padang');
      expect(result.trxDate, isNull);
    });

    test('parses Indonesian spoken words amount and transport category', () {
      final SmartInputResult result = VoiceTransactionParser.parse(
        'Beli bensin pertamax dua puluh lima ribu',
        categories: categories,
        contacts: contacts,
        now: refNow,
      );

      expect(result.trxType, 'EXPENSE');
      expect(result.amount, 25000);
      expect(result.matchedCategoryId, 2);
      expect(result.note, 'Beli bensin pertamax');
    });

    test('parses fractional millions and income category', () {
      final SmartInputResult result = VoiceTransactionParser.parse(
        'Gaji bulan ini dua setengah juta',
        categories: categories,
        contacts: contacts,
        now: refNow,
      );

      expect(result.trxType, 'INCOME');
      expect(result.amount, 2500000);
      expect(result.matchedCategoryId, 10);
      expect(result.note, 'Gaji bulan ini');
    });

    test('parses setengah juta bonus', () {
      final SmartInputResult result = VoiceTransactionParser.parse(
        'Terima bonus setengah juta',
        categories: categories,
        contacts: contacts,
        now: refNow,
      );

      expect(result.trxType, 'INCOME');
      expect(result.amount, 500000);
      expect(result.matchedCategoryId, 11);
    });

    test('parses receivable with contact name and relative yesterday date', () {
      final SmartInputResult result = VoiceTransactionParser.parse(
        'Pinjamkan Budi Santoso 100 ribu kemarin',
        categories: categories,
        contacts: contacts,
        now: refNow,
      );

      expect(result.trxType, 'RECEIVABLE_OUT');
      expect(result.amount, 100000);
      expect(result.matchedContactId, 1);
      expect(result.matchedContactName, 'Budi Santoso');
      expect(result.trxDate, DateTime(2026, 12, 7));
      expect(result.matchedCategoryId, isNull);
    });

    test('parses payable with rb suffix and contact name', () {
      final SmartInputResult result = VoiceTransactionParser.parse(
        'Hutang ke Riko 50rb',
        categories: categories,
        contacts: contacts,
        now: refNow,
      );

      expect(result.trxType, 'DEBT_IN');
      expect(result.amount, 50000);
      expect(result.matchedContactId, 2);
      expect(result.matchedContactName, 'Riko');
    });

    test('parses compound amount and strips dictation command prefix', () {
      final SmartInputResult result = VoiceTransactionParser.parse(
        'Tolong catat pengeluaran belanja Indomaret 35 ribu 500',
        categories: categories,
        contacts: contacts,
        now: refNow,
      );

      expect(result.trxType, 'EXPENSE');
      expect(result.amount, 35500);
      expect(result.matchedCategoryId, 3);
      expect(result.note, 'Belanja Indomaret');
    });

    test('parses English salary transcript with yesterday date', () {
      final SmartInputResult result = VoiceTransactionParser.parse(
        'Received salary 5 million yesterday',
        categories: categories,
        contacts: contacts,
        now: refNow,
      );

      expect(result.trxType, 'INCOME');
      expect(result.amount, 5000000);
      expect(result.matchedCategoryId, 10);
      expect(result.trxDate, DateTime(2026, 12, 7));
    });
  });
}
