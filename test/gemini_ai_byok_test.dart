import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/errors/app_exception.dart';
import 'package:kaskita/features/settings/data/ai_config_service.dart';
import 'package:kaskita/features/transactions/data/gemini_transaction_ai_service.dart';
import 'package:kaskita/features/transactions/models/smart_input_result.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';
import 'package:kaskita/features/wallets/models/category_model.dart';
import 'package:kaskita/features/wallets/models/wallet_model.dart';

void main() {
  const List<WalletModel> wallets = <WalletModel>[
    WalletModel(
      id: 1,
      name: 'Dompet Tunai',
      type: 'CASH',
      initialBalance: 0,
      currentBalance: 100000,
    ),
    WalletModel(
      id: 2,
      name: 'GoPay',
      type: 'EWALLET',
      initialBalance: 0,
      currentBalance: 250000,
    ),
    WalletModel(
      id: 3,
      name: 'BCA',
      type: 'BANK',
      initialBalance: 0,
      currentBalance: 1000000,
    ),
  ];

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
      name: 'Belanja Harian',
      type: 'EXPENSE',
      iconName: 'shopping_bag',
      colorHex: '#0F5247',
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
  ];

  const List<ContactOptionModel> contacts = <ContactOptionModel>[
    ContactOptionModel(
      id: 7,
      name: 'Riko',
      netBalance: 0,
      trustBadge: 'GOOD',
    ),
  ];

  group('AiConfigService helpers', () {
    test('masks API keys safely without revealing middle characters', () {
      expect(AiConfigService.maskApiKey(''), '');
      expect(AiConfigService.maskApiKey('short'), '••••••••');
      expect(
        AiConfigService.maskApiKey('AIzaSyDummyKey1234567890ABCD'),
        'AIza••••••••ABCD',
      );
    });

    test('validates plausible Gemini API key format including AQ. keys', () {
      expect(
        AiConfigService.isPlausibleApiKey('AIzaSyDummyKey1234567890ABCD'),
        isTrue,
      );
      expect(
        AiConfigService.isPlausibleApiKey(
          'AQ.Ab8RN6JuKOnr03SVXAX2W2aZUFk1234567890',
        ),
        isTrue,
      );
      expect(
        AiConfigService.maskApiKey('AQ.Ab8RN6JuKOnr03SVXAX2W2aZUFkiKlg'),
        'AQ.A••••••••iKlg',
      );
      expect(AiConfigService.isPlausibleApiKey('too-short'), isFalse);
      expect(
        AiConfigService.isPlausibleApiKey('AIzaSy has space 1234567890'),
        isFalse,
      );
    });
  });

  group('GeminiTransactionAiService.parseAiJsonText', () {
    test('parses complex split-expense JSON with wallet, category, and contact', () {
      const String aiJson = '''
{
  "trx_type": "EXPENSE",
  "amount": 65000,
  "note": "Makan bakso bareng Riko",
  "wallet_name": "GoPay",
  "category_name": "Makan & Minum",
  "trx_date": "2026-12-08",
  "is_split_talangan": true,
  "friend_share_amount": 30000,
  "contact_name": "Riko"
}
''';

      final SmartInputResult result = GeminiTransactionAiService.parseAiJsonText(
        aiJson,
        wallets: wallets,
        categories: categories,
        contacts: contacts,
        rawText: 'Tadi makan bakso bareng Riko total 65 ribu, porsi Riko 30 ribu bayar pakai GoPay',
      );

      expect(result.parsedByAi, isTrue);
      expect(result.trxType, 'EXPENSE');
      expect(result.amount, 65000);
      expect(result.note, 'Makan bakso bareng Riko');
      expect(result.matchedWalletId, 2);
      expect(result.matchedCategoryId, 1);
      expect(result.isSplitTalangan, isTrue);
      expect(result.friendShareAmount, 30000);
      expect(result.matchedContactId, 7);
      expect(result.matchedContactName, 'Riko');
      expect(result.trxDate, DateTime(2026, 12, 8));
    });

    test('handles markdown code fences and preserves savePhoto false default', () {
      const String fenced = '''
```json
{
  "trx_type": "EXPENSE",
  "amount": 43000,
  "note": "Indomaret Sudirman",
  "wallet_name": "BCA",
  "category_name": "Belanja Harian",
  "trx_date": "2026-12-07",
  "is_split_talangan": false,
  "friend_share_amount": 0,
  "contact_name": null
}
```
''';

      final SmartInputResult result = GeminiTransactionAiService.parseAiJsonText(
        fenced,
        wallets: wallets,
        categories: categories,
        contacts: contacts,
        tempImagePath: '/tmp/struk.jpg',
        savePhoto: false,
      );

      expect(result.parsedByAi, isTrue);
      expect(result.amount, 43000);
      expect(result.matchedWalletId, 3);
      expect(result.matchedCategoryId, 2);
      expect(result.savePhoto, isFalse);
      expect(result.tempImagePath, '/tmp/struk.jpg');
    });

    test('sanitizes invalid split share exceeding total amount', () {
      const String badSplit = '''
{
  "trx_type": "EXPENSE",
  "amount": 50000,
  "note": "Makan",
  "is_split_talangan": true,
  "friend_share_amount": 60000,
  "contact_name": "Riko"
}
''';

      final SmartInputResult result = GeminiTransactionAiService.parseAiJsonText(
        badSplit,
        wallets: wallets,
        categories: categories,
        contacts: contacts,
      );

      expect(result.isSplitTalangan, isFalse);
      expect(result.friendShareAmount, 0);
    });

    test('throws AppException.aiRequestFailed on invalid JSON output', () {
      expect(
        () => GeminiTransactionAiService.parseAiJsonText(
          'not valid json',
          wallets: wallets,
          categories: categories,
          contacts: contacts,
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.code,
            'code',
            AppErrorCode.aiRequestFailed,
          ),
        ),
      );
    });
  });
}
