import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/ramadan_brand.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/features/ramadan/domain/entities/ramadan_plan_config.dart';
import 'package:qurafy_app/features/ramadan/presentation/pages/ramadan_calendar_page.dart';
import 'package:qurafy_app/features/ramadan/presentation/pages/ramadan_collection_page.dart';
import 'package:qurafy_app/features/ramadan/presentation/pages/ramadan_home_page.dart';
import 'package:qurafy_app/features/ramadan/presentation/pages/ramadan_hub_page.dart';
import 'package:qurafy_app/features/ramadan/presentation/pages/ramadan_plan_page.dart';
import 'package:qurafy_app/features/ramadan/presentation/pages/ramadan_settings_page.dart';
import 'package:qurafy_app/features/ramadan/presentation/pages/ramadan_share_preview_page.dart';
import 'package:qurafy_app/features/ramadan/presentation/state/ramadan_preview_mode.dart';
import 'package:qurafy_app/features/ramadan/presentation/state/ramadan_ui_controller.dart';
import 'package:qurafy_app/features/ramadan/presentation/widgets/ramadan_home_banner.dart';
import 'package:qurafy_app/features/ramadan/presentation/widgets/ramadan_ornaments.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

/// Mengonfigurasi viewport sempit 320dp dengan kepadatan 1.0 untuk verifikasi
/// bebas overflow pada perangkat layar kecil.
void _configureNarrowViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(320.0, 800.0);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Membungkus layar target dengan lokalisasi Qurafy, tema terang/gelap (termasuk
/// dukungan [RamadanPreviewMode]), dan skala teks 1.3.
Widget _buildRamadanTestApp({
  required Widget home,
  Brightness brightness = Brightness.light,
  bool useRamadanPalette = false,
  Locale locale = const Locale('id'),
  double textScale = 1.3,
}) {
  final baseTheme = brightness == Brightness.dark
      ? QurafyTheme.dark
      : QurafyTheme.light;
  final resolvedTheme = useRamadanPalette
      ? RamadanTheme.themeFor(baseTheme)
      : baseTheme;

  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: resolvedTheme,
    builder: (context, child) {
      final mediaQuery = MediaQuery.of(context);
      return ValueListenableBuilder<bool>(
        valueListenable: RamadanPreviewMode.instance,
        builder: (context, isPreview, _) {
          final content = MediaQuery(
            data: mediaQuery.copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          );
          if (!isPreview) return content;
          return Theme(
            data: RamadanTheme.themeFor(Theme.of(context)),
            child: content,
          );
        },
      );
    },
    home: home,
  );
}

void main() {
  setUp(() {
    RamadanUiController.instance.reset();
    RamadanPreviewMode.instance.reset();
  });

  tearDown(() {
    RamadanUiController.instance.reset();
    RamadanPreviewMode.instance.reset();
  });

  final pages = <(String, Widget Function())>[
    ('RamadanHomePage', () => const RamadanHomePage()),
    ('RamadanHubPage', () => const RamadanHubPage()),
    ('RamadanPlanPage', () => const RamadanPlanPage()),
    ('RamadanCalendarPage', () => const RamadanCalendarPage()),
    ('RamadanCollectionPage', () => const RamadanCollectionPage()),
    ('RamadanSharePreviewPage', () => const RamadanSharePreviewPage()),
    ('RamadanSettingsPage', () => const RamadanSettingsPage()),
  ];

  group('Render seluruh layar Mode Ramadan di 320dp + textScale 1.3', () {
    for (final entry in pages) {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        testWidgets(
          '${entry.$1} merender tanpa overflow pada ${brightness.name} mode',
          (tester) async {
            _configureNarrowViewport(tester);

            await tester.pumpWidget(
              _buildRamadanTestApp(
                home: entry.$2(),
                brightness: brightness,
                useRamadanPalette: true,
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });

  group('Interaksi kunci Mode Ramadan', () {
    testWidgets('toggle check-in tilawah & tarawih memperbarui state lokal', (
      tester,
    ) async {
      _configureNarrowViewport(tester);

      await tester.pumpWidget(
        _buildRamadanTestApp(home: const RamadanHubPage()),
      );
      await tester.pumpAndSettle();

      expect(
        RamadanUiController.instance.profile.todayRecord.tilawahDone,
        isFalse,
      );
      expect(
        RamadanUiController.instance.profile.todayRecord.tarawihDone,
        isFalse,
      );

      final tilawahTile = find.byKey(
        const ValueKey('ramadan_hub_checkin_tilawah'),
      );
      await tester.ensureVisible(tilawahTile);
      await tester.tap(tilawahTile);
      await tester.pumpAndSettle();

      expect(
        RamadanUiController.instance.profile.todayRecord.tilawahDone,
        isTrue,
      );
      expect(RamadanUiController.instance.profile.streakDays, 8);

      final tarawihTile = find.byKey(
        const ValueKey('ramadan_hub_checkin_tarawih'),
      );
      await tester.ensureVisible(tarawihTile);
      await tester.tap(tarawihTile);
      await tester.pumpAndSettle();

      expect(
        RamadanUiController.instance.profile.todayRecord.tarawihDone,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'memilih target 15 juz dan memulai rencana Ramadan menyimpan state',
      (tester) async {
        _configureNarrowViewport(tester);
        RamadanUiController.instance.setPlanActive(false);

        await tester.pumpWidget(
          _buildRamadanTestApp(home: const RamadanPlanPage()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mulai Rencana Ramadan'), findsOneWidget);

        final option15 = find.byKey(
          const ValueKey('ramadan_plan_option_juz15'),
        );
        await tester.ensureVisible(option15);
        await tester.tap(option15);
        await tester.pumpAndSettle();

        final submit = find.byKey(const ValueKey('ramadan_plan_submit_button'));
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pumpAndSettle();

        expect(RamadanUiController.instance.profile.plan.isActive, isTrue);
        expect(
          RamadanUiController.instance.profile.plan.type,
          RamadanPlanTargetType.juz15,
        );
        expect(RamadanUiController.instance.profile.plan.targetJuz, 15);
        expect(find.text('Simpan Perubahan Rencana'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'toggle preview mode di Pengaturan Ramadan mengaktifkan tema & banner Home',
      (tester) async {
        _configureNarrowViewport(tester);

        await tester.pumpWidget(
          _buildRamadanTestApp(home: const RamadanSettingsPage()),
        );
        await tester.pumpAndSettle();

        expect(RamadanPreviewMode.instance.isEnabled, isFalse);

        final previewSwitch = find.byKey(
          const ValueKey('ramadan_preview_theme_switch'),
        );
        await tester.ensureVisible(previewSwitch);
        await tester.tap(previewSwitch);
        await tester.pumpAndSettle();

        expect(RamadanPreviewMode.instance.isEnabled, isTrue);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _buildRamadanTestApp(home: const Scaffold(body: RamadanHomeBanner())),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('ramadan_home_banner')),
          findsOneWidget,
        );
        final bannerCard = tester.widget<QfSurfaceCard>(
          find.byKey(const ValueKey('ramadan_home_banner')),
        );
        expect(bannerCard.gradient, isNull);
        expect(bannerCard.shadow, isEmpty);
        expect(find.byType(RamadanBrandMark), findsOneWidget);

        RamadanPreviewMode.instance.reset();
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('ramadan_home_banner')), findsNothing);
      },
    );

    testWidgets(
      'RamadanHomePage menampilkan satu fokus hero Ramadan 1448 H tanpa ornamen berulang',
      (tester) async {
        _configureNarrowViewport(tester);

        await tester.pumpWidget(
          _buildRamadanTestApp(
            home: const RamadanHomePage(),
            useRamadanPalette: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ramadan 1448 H'), findsOneWidget);
        expect(find.byType(RamadanBrandMark), findsOneWidget);
        expect(find.byType(RamadanHeroOrnamentBackground), findsOneWidget);
        expect(find.byType(KetupatMark), findsNothing);
        expect(find.byType(RamadanCompactMotif), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'RamadanCollectionPage menampilkan TrophyBadge ramadan_presence_2027 dan ramadan_khatam_2027',
      (tester) async {
        _configureNarrowViewport(tester);

        await tester.pumpWidget(
          _buildRamadanTestApp(home: const RamadanCollectionPage()),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TrophyBadge), findsNWidgets(2));
        expect(find.text('Ramadan 1448 H'), findsOneWidget);
        expect(find.text('Khatam Ramadan 1448 H'), findsOneWidget);
        expect(find.text('Diraih'), findsOneWidget);
        expect(find.text('Terkunci'), findsOneWidget);

        final presenceBadge = tester.widget<TrophyBadge>(
          find.descendant(
            of: find.byKey(const ValueKey('ramadan_trophy_presence')),
            matching: find.byType(TrophyBadge),
          ),
        );
        final khatamBadge = tester.widget<TrophyBadge>(
          find.descendant(
            of: find.byKey(const ValueKey('ramadan_trophy_khatam')),
            matching: find.byType(TrophyBadge),
          ),
        );
        expect(presenceBadge.achieved, isTrue);
        expect(khatamBadge.achieved, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'status loading, empty, dan error tampil rapi tanpa exception',
      (tester) async {
        _configureNarrowViewport(tester);

        for (final status in [
          RamadanViewStatus.loading,
          RamadanViewStatus.empty,
          RamadanViewStatus.error,
        ]) {
          RamadanUiController.instance.setStatus(status);
          await tester.pumpWidget(
            _buildRamadanTestApp(home: const RamadanHomePage()),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
