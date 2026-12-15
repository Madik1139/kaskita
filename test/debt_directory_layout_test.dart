import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/features/debts/models/debt_models.dart';
import 'package:kaskita/features/debts/presentation/debt_directory_tab_view.dart';
import 'package:kaskita/features/debts/providers/debt_provider.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kaskita/core/constants/app_constants.dart';

class _FakeDebtsDirectoryNotifier extends DebtsDirectoryNotifier {
  _FakeDebtsDirectoryNotifier(this._state);

  final DebtsDirectoryState _state;

  @override
  Future<DebtsDirectoryState> build() async => _state;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('DebtDirectoryTabView layout & responsiveness', () {
    late Database db;

    setUp(() async {
      db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: AppConstants.dbVersion,
          onConfigure: (Database d) async {
            await d.execute('PRAGMA foreign_keys = ON;');
          },
          onCreate: DatabaseHelper.createSchemaAndSeed,
        ),
      );
      DatabaseHelper.overrideForTest(db);
    });

    tearDown(() async {
      await db.close();
    });

    const DebtsDirectoryState sampleState = DebtsDirectoryState(
      contacts: <ContactSummaryModel>[
        ContactSummaryModel(
          id: 1,
          name: 'Riko Pratama',
          phoneNote: '0812-3456',
          netBalance: 50000,
          lateCount: 0,
          trustBadge: 'GOOD',
          openDebtsCount: 1,
          earliestDueDate: null,
        ),
        ContactSummaryModel(
          id: 2,
          name: 'Budi Santoso',
          phoneNote: '',
          netBalance: -30000,
          lateCount: 1,
          trustBadge: 'LATE',
          openDebtsCount: 1,
          earliestDueDate: '2026-11-01',
          maxOverdueDays: 3,
        ),
      ],
      totalReceivables: 50000,
      totalPayables: 30000,
      lendingCapLimit: 500000,
    );

    testWidgets(
      'All 4 filter chips and + Kontak button stay inside 360dp viewport without horizontal scroll',
      (WidgetTester tester) async {
        const double logicalWidth = 360;
        const double logicalHeight = 800;
        tester.view.physicalSize = const Size(logicalWidth * 3, logicalHeight * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              debtsDirectoryProvider.overrideWith(
                () => _FakeDebtsDirectoryNotifier(sampleState),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(
                body: SafeArea(child: DebtDirectoryTabView()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Ensure no horizontal scroll is used for filters / add button
        expect(
          find.byWidgetPredicate(
            (Widget w) =>
                w is SingleChildScrollView &&
                w.scrollDirection == Axis.horizontal,
          ),
          findsNothing,
        );

        // Header shows contact count and + Kontak button is fully within viewport
        expect(find.text('Daftar Kontak (2)'), findsOneWidget);

        final List<String> requiredLabels = <String>[
          '+ Kontak',
          'Semua',
          'Mereka Hutang',
          'Saya Hutang',
          'Jatuh Tempo',
        ];

        for (final String label in requiredLabels) {
          final Finder finder = find.textContaining(label).first;
          expect(finder, findsOneWidget, reason: '$label should be rendered');
          final Rect rect = tester.getRect(finder);
          expect(
            rect.left,
            greaterThanOrEqualTo(0),
            reason: '$label left edge should not be clipped',
          );
          expect(
            rect.right,
            lessThanOrEqualTo(logicalWidth),
            reason: '$label right edge should fit within $logicalWidth dp',
          );
        }

        // Filter chips are interactive without scrolling
        await tester.tap(find.textContaining('Jatuh Tempo').first);
        await tester.pumpAndSettle();
        expect(find.text('Daftar Kontak (1)'), findsOneWidget);
        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(find.text('Riko Pratama'), findsNothing);

        // + Kontak button is directly tappable and opens ContactFormSheet
        await tester.tap(find.text('+ Kontak'));
        await tester.pumpAndSettle();
        expect(find.text('Tambah Kontak Teman'), findsOneWidget);
      },
    );
  });
}
