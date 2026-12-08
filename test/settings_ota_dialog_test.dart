import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/constants/app_constants.dart';
import 'package:kaskita/features/settings/data/ota_update_service.dart';
import 'package:kaskita/features/settings/models/settings_models.dart';
import 'package:kaskita/features/settings/presentation/settings_tab_view.dart';
import 'package:kaskita/features/settings/providers/ai_config_provider.dart';
import 'package:kaskita/features/settings/providers/settings_provider.dart';
import 'package:kaskita/l10n/app_localizations.dart';

class _FakeSettingsNotifier extends SettingsNotifier {
  @override
  Future<AppSecurityConfigModel> build() async =>
      const AppSecurityConfigModel(
        appLockEnabled: false,
        hasPinConfigured: false,
        dueRemindersEnabled: false,
      );
}

class _FakeAiConfigNotifier extends AiConfigNotifier {
  @override
  Future<AiConfigModel> build() async => const AiConfigModel(
        enabled: false,
        hasApiKey: false,
        maskedApiKey: '',
        model: AppConstants.defaultGeminiModel,
      );
}

class _FakeOtaUpdateService extends OtaUpdateService {
  _FakeOtaUpdateService({required this.result});

  final OtaReleaseCheckResult result;
  String? openedUrl;

  @override
  Future<OtaReleaseCheckResult> checkLatestRelease() async => result;

  @override
  Future<void> openReleaseUrl(String url) async {
    openedUrl = url;
  }
}

void main() {
  group('SettingsTabView OTA update dialog regression', () {
    Widget buildApp(_FakeOtaUpdateService fakeOta) {
      return ProviderScope(
        overrides: <Override>[
          settingsProvider.overrideWith(_FakeSettingsNotifier.new),
          aiConfigProvider.overrideWith(_FakeAiConfigNotifier.new),
          otaUpdateServiceProvider.overrideWithValue(fakeOta),
        ],
        child: const MaterialApp(
          locale: Locale('id'),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SettingsTabView()),
        ),
      );
    }

    testWidgets(
      'tapping Unduh / Buka Rilis launches the release download URL',
      (WidgetTester tester) async {
        const String expectedApkUrl =
            'https://github.com/Madik1139/kaskita/releases/download/v1.3.1/app-release.apk';
        final _FakeOtaUpdateService fakeOta = _FakeOtaUpdateService(
          result: const OtaReleaseCheckResult(
            currentVersion: '1.3.0',
            latestVersion: 'v1.3.1',
            releaseUrl:
                'https://github.com/Madik1139/kaskita/releases/tag/v1.3.1',
            hasUpdate: true,
            downloadUrl: expectedApkUrl,
            releaseNotes: 'Perbaikan tombol unduh pembaruan.',
          ),
        );

        await tester.pumpWidget(buildApp(fakeOta));
        await tester.pumpAndSettle();

        final Finder checkUpdateTile =
            find.text('Cek Pembaruan (GitHub OTA)');
        await tester.scrollUntilVisible(
          checkUpdateTile,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        await tester.tap(checkUpdateTile);
        await tester.pumpAndSettle();

        expect(find.text('Pembaruan Tersedia (v1.3.1)'), findsOneWidget);

        await tester.tap(find.text('Unduh / Buka Rilis'));
        await tester.pumpAndSettle();

        expect(fakeOta.openedUrl, expectedApkUrl);
      },
    );

    testWidgets(
      'tapping Tutup closes dialog without launching URL',
      (WidgetTester tester) async {
        final _FakeOtaUpdateService fakeOta = _FakeOtaUpdateService(
          result: const OtaReleaseCheckResult(
            currentVersion: '1.3.0',
            latestVersion: 'v1.3.1',
            releaseUrl:
                'https://github.com/Madik1139/kaskita/releases/tag/v1.3.1',
            hasUpdate: true,
            downloadUrl:
                'https://github.com/Madik1139/kaskita/releases/download/v1.3.1/app-release.apk',
            releaseNotes: 'Perbaikan tombol unduh pembaruan.',
          ),
        );

        await tester.pumpWidget(buildApp(fakeOta));
        await tester.pumpAndSettle();

        final Finder checkUpdateTile =
            find.text('Cek Pembaruan (GitHub OTA)');
        await tester.scrollUntilVisible(
          checkUpdateTile,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        await tester.tap(checkUpdateTile);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        expect(fakeOta.openedUrl, isNull);
      },
    );
  });
}
