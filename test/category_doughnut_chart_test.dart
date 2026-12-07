import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/features/reports/models/report_models.dart';
import 'package:kaskita/features/reports/presentation/widgets/category_breakdown_card.dart';
import 'package:kaskita/features/reports/presentation/widgets/category_doughnut_chart.dart';
import 'package:kaskita/l10n/app_localizations.dart';

void main() {
  Widget buildTestApp(ReportSummaryState report) {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('id'),
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: CategoryBreakdownCard(report: report),
          ),
        ),
      ),
    );
  }

  ReportSummaryState makeReport(List<CategoryBreakdownItem> items) {
    final int total = items.fold<int>(
      0,
      (int sum, CategoryBreakdownItem item) => sum + item.totalAmount,
    );
    return ReportSummaryState(
      activePeriod: DateTime(2026, 12, 1),
      sixMonthTrend: const <MonthlyComparisonPoint>[],
      categoryBreakdown: items,
      totalPureExpenseInMonth: total,
      categoryRangeStart: DateTime(2026, 12, 1),
      categoryRangeEnd: DateTime(2026, 12, 31),
      categoryGranularity: ReportPeriodGranularity.monthly,
      categoryType: ReportCategoryType.expense,
    );
  }

  testWidgets(
    'renders doughnut chart with all categories, compact rows, and interactive selection',
    (WidgetTester tester) async {
      final List<CategoryBreakdownItem> items = <CategoryBreakdownItem>[
        const CategoryBreakdownItem(
          categoryName: 'Makan & Minum',
          iconName: 'utensils',
          colorHex: '#0F5247',
          totalAmount: 400000,
          percentage: 40.0,
        ),
        const CategoryBreakdownItem(
          categoryName: 'Transport',
          iconName: 'car',
          colorHex: '#1D4ED8',
          totalAmount: 200000,
          percentage: 20.0,
        ),
        const CategoryBreakdownItem(
          categoryName: 'Belanja',
          iconName: 'shopping_bag',
          colorHex: '#C83349',
          totalAmount: 150000,
          percentage: 15.0,
        ),
        const CategoryBreakdownItem(
          categoryName: 'Tagihan',
          iconName: 'receipt',
          colorHex: '#B45309',
          totalAmount: 100000,
          percentage: 10.0,
        ),
        const CategoryBreakdownItem(
          categoryName: 'Hiburan',
          iconName: 'film',
          colorHex: '#7C3AED',
          totalAmount: 70000,
          percentage: 7.0,
        ),
        const CategoryBreakdownItem(
          categoryName: 'Kesehatan',
          iconName: 'heart_pulse',
          colorHex: '#0D7A5F',
          totalAmount: 50000,
          percentage: 5.0,
        ),
        const CategoryBreakdownItem(
          categoryName: 'Lainnya',
          iconName: 'more_horizontal',
          colorHex: '#686B73',
          totalAmount: 30000,
          percentage: 3.0,
        ),
      ];

      await tester.pumpWidget(buildTestApp(makeReport(items)));
      await tester.pumpAndSettle();

      // Doughnut chart renders with all 7 categories (no Top 5 grouping)
      expect(find.byType(CategoryDoughnutChart), findsOneWidget);
      final PieChart pieChart = tester.widget<PieChart>(find.byType(PieChart));
      expect(pieChart.data.sections.length, 7);

      // Compact rows: no LinearProgressIndicator bars
      expect(find.byType(LinearProgressIndicator), findsNothing);

      // Default center shows 100%
      expect(find.text('100%'), findsOneWidget);

      // Tap a category row to highlight it in the doughnut center
      await tester.tap(find.text('Transport'));
      await tester.pumpAndSettle();

      expect(find.text('100%'), findsNothing);
      // 20.0% appears in both the doughnut center and the compact row
      expect(find.text('20.0%'), findsNWidgets(2));

      // Tap the same row again to reset back to total
      await tester.tap(find.text('Transport').last);
      await tester.pumpAndSettle();

      expect(find.text('100%'), findsOneWidget);
    },
  );

  testWidgets(
    'hides doughnut chart when category breakdown is empty',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestApp(makeReport(const <CategoryBreakdownItem>[])),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CategoryDoughnutChart), findsNothing);
      expect(find.byType(PieChart), findsNothing);
    },
  );
}
