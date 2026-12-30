import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/core/utils/category_icon_mapper.dart';
import 'package:kaskita/features/settings/presentation/widgets/feedback_sheet.dart';
import 'package:kaskita/features/transactions/domain/smart_category_matcher.dart';
import 'package:kaskita/features/wallets/models/category_model.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  group('FeedbackSheet email target', () {
    test('buildMailtoUri targets emienda84@gmail.com with localized subject',
        () {
      expect(AppConstants.feedbackEmail, 'emienda84@gmail.com');

      final Uri idUri = FeedbackSheet.buildMailtoUri(
        isEn: false,
        osName: 'android',
      );
      expect(idUri.scheme, 'mailto');
      expect(idUri.path, 'emienda84@gmail.com');
      expect(idUri.queryParameters['subject'], contains('Masukan'));
      expect(idUri.queryParameters['body'], contains('android'));

      final Uri enUri = FeedbackSheet.buildMailtoUri(
        isEn: true,
        osName: 'android',
      );
      expect(enUri.scheme, 'mailto');
      expect(enUri.path, 'emienda84@gmail.com');
      expect(enUri.queryParameters['subject'], contains('Feedback'));
    });

    testWidgets('displays emienda84@gmail.com on the email feedback option',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: FeedbackSheet()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('feedback_email_tile')), findsOneWidget);
      expect(find.textContaining('emienda84@gmail.com'), findsOneWidget);
    });
  });

  group('CategoryIconMapper expanded icon catalog', () {
    test('includes beauty and everyday icons with unique non-fallback mappings',
        () {
      const List<String> expectedNewIcons = <String>[
        'sparkles',
        'scissors',
        'flower',
        'gem',
        'bath',
        'cup_soda',
        'cake',
        'bus',
        'train',
        'luggage',
        'droplets',
        'laptop',
        'sofa',
        'washing_machine',
        'package',
        'pill',
        'stethoscope',
        'book_open',
        'ticket',
        'camera',
        'palette',
        'heart',
        'users',
        'heart_handshake',
        'moon_star',
        'credit_card',
        'receipt',
        'shield',
      ];

      expect(CategoryIconMapper.selectableIconNames.length, 60);
      expect(
        CategoryIconMapper.selectableIconNames.toSet().length,
        CategoryIconMapper.selectableIconNames.length,
      );

      final Set<IconData> mappedIcons = <IconData>{};
      for (final String name in CategoryIconMapper.selectableIconNames) {
        final IconData icon = CategoryIconMapper.getIcon(name);
        if (name != 'more_horizontal') {
          expect(
            icon,
            isNot(LucideIcons.ellipsis),
            reason: 'Icon "$name" fell back to ellipsis',
          );
        }
        mappedIcons.add(icon);
      }
      expect(mappedIcons.length, CategoryIconMapper.selectableIconNames.length);

      for (final String expected in expectedNewIcons) {
        expect(CategoryIconMapper.selectableIconNames, contains(expected));
      }
    });

    test('SmartCategoryMatcher recognizes beauty, salon, laundry, and charity',
        () {
      const List<CategoryModel> categories = <CategoryModel>[
        CategoryModel(
          id: 1,
          name: 'Perawatan',
          type: 'EXPENSE',
          iconName: 'sparkles',
          colorHex: '#BE185D',
          isDefault: false,
        ),
        CategoryModel(
          id: 2,
          name: 'Potong Rambut',
          type: 'EXPENSE',
          iconName: 'scissors',
          colorHex: '#9333EA',
          isDefault: false,
        ),
        CategoryModel(
          id: 3,
          name: 'Cuci',
          type: 'EXPENSE',
          iconName: 'washing_machine',
          colorHex: '#0284C7',
          isDefault: false,
        ),
        CategoryModel(
          id: 4,
          name: 'Sosial',
          type: 'EXPENSE',
          iconName: 'heart_handshake',
          colorHex: '#0D7A5F',
          isDefault: false,
        ),
      ];

      expect(
        SmartCategoryMatcher.matchCategoryId(
          rawText: 'beli skincare sunscreen sociolla 150rb',
          trxType: 'EXPENSE',
          categories: categories,
        ),
        1,
      );
      expect(
        SmartCategoryMatcher.matchCategoryId(
          rawText: 'creambath di salon 85rb',
          trxType: 'EXPENSE',
          categories: categories,
        ),
        2,
      );
      expect(
        SmartCategoryMatcher.matchCategoryId(
          rawText: 'bayar laundry kiloan 35rb',
          trxType: 'EXPENSE',
          categories: categories,
        ),
        3,
      );
      expect(
        SmartCategoryMatcher.matchCategoryId(
          rawText: 'sedekah jumat 50rb',
          trxType: 'EXPENSE',
          categories: categories,
        ),
        4,
      );
    });
  });
}
