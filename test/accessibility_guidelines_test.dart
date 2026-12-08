import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/core/database/database_helper.dart';
import 'package:kaskita/core/theme/app_theme.dart';
import 'package:kaskita/core/utils/category_icon_mapper.dart';
import 'package:kaskita/core/widgets/custom_numpad.dart';
import 'package:kaskita/core/widgets/tactile_filter_chip.dart';
import 'package:kaskita/features/settings/presentation/widgets/pin_lock_and_setup_views.dart';
import 'package:kaskita/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('M-16: Pengujian Aksesibilitas (WCAG Guidelines), Skala Teks 2.0x & PinLockOverlay', () {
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

    testWidgets(
      'PinLockOverlay mendukung keyboard fisik, skala teks 2.0x, dan memenuhi labeledTapTargetGuideline di Light & Dark Mode',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final ThemeData theme in <ThemeData>[
          AppTheme.lightTheme,
          AppTheme.darkTheme,
        ]) {
          final SemanticsHandle semantics = tester.ensureSemantics();
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                locale: const Locale('id'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: theme,
                builder: (BuildContext context, Widget? child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(2.0),
                  ),
                  child: child!,
                ),
                home: const PinLockOverlay(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Pastikan tidak ada overflow pada skala teks 2.0x
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

          // Uji input angka & backspace via keyboard fisik (M-04)
          await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
          await tester.pump();
          expect(tester.takeException(), isNull);

          semantics.dispose();
        }
      },
    );

    testWidgets(
      'TactileFilterChip memenuhi labeledTapTargetGuideline dan semantik selected',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        bool selected = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Center(
                child: StatefulBuilder(
                  builder: (BuildContext context, StateSetter setState) =>
                      TactileFilterChip(
                    label: 'Semua Dompet',
                    selected: selected,
                    onTap: () => setState(() => selected = !selected),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await tester.tap(find.text('Semua Dompet'));
        await tester.pumpAndSettle();
        expect(selected, isTrue);

        semantics.dispose();
      },
    );

    testWidgets(
      'CustomNumpad & CategoryIconMapper memenuhi kontras WCAG AA serta bebas overflow pada skala teks 2.0x',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final ThemeData theme in <ThemeData>[
          AppTheme.lightTheme,
          AppTheme.darkTheme,
        ]) {
          final SemanticsHandle semantics = tester.ensureSemantics();
          late Color resolvedAmber;
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: theme,
              builder: (BuildContext context, Widget? child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2.0),
                ),
                child: child!,
              ),
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext context) {
                    resolvedAmber = CategoryIconMapper.resolveAdaptiveColor(
                      context,
                      '#D97706',
                    );
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: CustomNumpad(
                        amount: 50000,
                        onAmountChanged: (_) {},
                        onSubmit: () {},
                      ),
                    );
                  },
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

          // Verifikasi kontras warna kategori amber >= 4.5:1 di Light & Dark Mode
          final double surfaceLum = theme.colorScheme.surface.computeLuminance();
          final double colorLum = resolvedAmber.computeLuminance();
          final double hi = colorLum > surfaceLum ? colorLum : surfaceLum;
          final double lo = colorLum > surfaceLum ? surfaceLum : colorLum;
          expect((hi + 0.05) / (lo + 0.05), greaterThanOrEqualTo(4.5));

          semantics.dispose();
        }
      },
    );
  });
}
