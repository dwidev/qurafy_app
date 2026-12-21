import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/ramadan_brand.dart';
import 'package:qurafy_app/core/design_system/ramadan_ornaments.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/recitation_feedback_colors.dart';
import 'package:qurafy_app/core/design_system/tajweed_colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/design_system/typography.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/ramadan/presentation/state/ramadan_preview_mode.dart';

/// Menghitung rasio kontras WCAG 2.x antara dua warna solid [a] dan [b].
double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

/// Mengumpulkan seluruh path rute [GoRoute] secara rekursif dari daftar [routes].
List<String> _collectRoutePaths(List<RouteBase> routes) {
  final paths = <String>[];
  for (final route in routes) {
    if (route is GoRoute) {
      paths.add(route.path);
    }
    paths.addAll(_collectRoutePaths(route.routes));
  }
  return paths;
}

void main() {
  setUp(() {
    RamadanPreviewMode.instance.reset();
  });

  tearDown(() {
    RamadanPreviewMode.instance.reset();
  });

  group('RamadanTheme & RamadanPreviewMode', () {
    test('themeFor terang memakai palet putih default Qurafy (#FAFAFA/#FFFFFF) dan menyematkan RamadanThemeMarker', () {
      final themed = RamadanTheme.themeFor(QurafyTheme.light);
      final colors = themed.extension<QurafyColors>()!;

      expect(themed.brightness, Brightness.light);
      expect(colors, same(QurafyColors.light));
      expect(colors, same(QurafyColors.ramadanLight));
      expect(colors.paper, const Color(0xFFFAFAFA));
      expect(colors.surface, const Color(0xFFFFFFFF));
      expect(colors.edge, const Color(0xFFE5E5E5));
      expect(colors.edgeSoft, const Color(0xFFF2F2F2));
      expect(colors.ink, const Color(0xFF0A0A0A));
      expect(RamadanThemeMarker.isActiveTheme(themed), isTrue);
      expect(themed.extension<QurafyTypography>(), isNotNull);
      expect(themed.extension<TajweedColors>(), isNotNull);
      expect(themed.extension<RecitationFeedbackColors>(), isNotNull);
      expect(themed.scaffoldBackgroundColor, Colors.transparent);
      expect(themed.appBarTheme.backgroundColor, Colors.transparent);
      expect(themed.appBarTheme.actionsPadding, isNull);
      expect(QurafyTheme.light.appBarTheme.actionsPadding, isNull);
      expect(RamadanTheme.topOrnamentLeftInset, 8.0);
      expect(RamadanTheme.topOrnamentTopOffset, kToolbarHeight + 6.0);
      expect(RamadanTheme.topOrnamentWidth, 60.0);
      expect(RamadanTheme.topOrnamentHeight, 46.0);
      expect(themed.colorScheme.surface, const Color(0xFFFFFFFF));
    });

    test('themeFor gelap memakai palet dark default Qurafy (#0A0A0A/#171717) dan menyematkan RamadanThemeMarker', () {
      final themed = RamadanTheme.themeFor(QurafyTheme.dark);
      final colors = themed.extension<QurafyColors>()!;

      expect(themed.brightness, Brightness.dark);
      expect(colors, same(QurafyColors.dark));
      expect(colors, same(QurafyColors.ramadanDark));
      expect(colors.paper, const Color(0xFF0A0A0A));
      expect(colors.surface, const Color(0xFF171717));
      expect(colors.edge, const Color(0xFF2E2E2E));
      expect(colors.edgeSoft, const Color(0xFF1F1F1F));
      expect(colors.ink, const Color(0xFFFAFAFA));
      expect(RamadanThemeMarker.isActiveTheme(themed), isTrue);
      expect(themed.extension<QurafyTypography>(), isNotNull);
      expect(themed.extension<TajweedColors>(), isNotNull);
      expect(themed.extension<RecitationFeedbackColors>(), isNotNull);
      expect(themed.scaffoldBackgroundColor, Colors.transparent);
      expect(themed.appBarTheme.backgroundColor, Colors.transparent);
      expect(themed.appBarTheme.actionsPadding, isNull);
      expect(QurafyTheme.dark.appBarTheme.actionsPadding, isNull);
      expect(themed.colorScheme.surface, const Color(0xFF171717));
    });

    test('themeFor memasang RamadanRoutePageTransitionsBuilder di semua platform secara idempoten sementara tema standar tetap bawaan', () {
      for (final base in [QurafyTheme.light, QurafyTheme.dark]) {
        for (final platform in TargetPlatform.values) {
          expect(
            base.pageTransitionsTheme.builders[platform],
            isNot(isA<RamadanRoutePageTransitionsBuilder>()),
          );
        }

        final themed = RamadanTheme.themeFor(base);
        final reThemed = RamadanTheme.themeFor(themed);

        for (final platform in TargetPlatform.values) {
          final builder = themed.pageTransitionsTheme.builders[platform];
          final reBuilder = reThemed.pageTransitionsTheme.builders[platform];
          expect(builder, isA<RamadanRoutePageTransitionsBuilder>());
          expect(reBuilder, isA<RamadanRoutePageTransitionsBuilder>());
          final ramadanBuilder = builder as RamadanRoutePageTransitionsBuilder;
          final reRamadanBuilder =
              reBuilder as RamadanRoutePageTransitionsBuilder;
          expect(
            ramadanBuilder.delegate,
            isNot(isA<RamadanRoutePageTransitionsBuilder>()),
          );
          expect(reRamadanBuilder.delegate, ramadanBuilder.delegate);
        }
      }
    });

    test('RamadanTopOrnament.resolveVariant memetakan rute utama ke varian berbeda dengan fallback generic', () {
      expect(
        RamadanTopOrnament.resolveVariant('/'),
        RamadanTopOrnamentVariant.home,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.dashboardPath),
        RamadanTopOrnamentVariant.home,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.settingsPath),
        RamadanTopOrnamentVariant.settings,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.readerPreferencesPath),
        RamadanTopOrnamentVariant.settings,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.planPath),
        RamadanTopOrnamentVariant.planner,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.createPlanPath),
        RamadanTopOrnamentVariant.planner,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.milestonesPath),
        RamadanTopOrnamentVariant.milestone,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.surahPath),
        RamadanTopOrnamentVariant.reader,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.quranReaderPath),
        RamadanTopOrnamentVariant.reader,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.khatamReaderPath),
        RamadanTopOrnamentVariant.reader,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.khatamMushafPath),
        RamadanTopOrnamentVariant.reader,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.khatamGroupListPath),
        RamadanTopOrnamentVariant.generic,
      );
      expect(
        RamadanTopOrnament.resolveVariant(AppRouter.mediaPlayerPath),
        RamadanTopOrnamentVariant.generic,
      );
      expect(
        RamadanTopOrnament.resolveVariant(null),
        RamadanTopOrnamentVariant.generic,
      );
      expect(
        RamadanTopOrnament.resolveVariant(''),
        RamadanTopOrnamentVariant.generic,
      );

      final keys = RamadanTopOrnamentVariant.values
          .map(RamadanTopOrnament.keyForVariant)
          .toSet();
      expect(keys.length, RamadanTopOrnamentVariant.values.length);
    });

    test('palet Ramadan terang dan gelap mempertahankan kontras teks AA', () {
      for (final palette in [
        QurafyColors.ramadanLight,
        QurafyColors.ramadanDark,
      ]) {
        expect(
          _contrastRatio(palette.ink, palette.paper),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(palette.ink, palette.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(palette.body, palette.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(palette.muted, palette.paper),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(palette.muted, palette.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(palette.accent, palette.surface),
          greaterThanOrEqualTo(3.0),
        );
        expect(
          _contrastRatio(palette.onAccent, palette.accent),
          greaterThanOrEqualTo(3.0),
        );
      }
    });

    test('RamadanPreviewMode default false dan reset kembali ke false', () {
      expect(RamadanPreviewMode.instance.value, isFalse);
      RamadanPreviewMode.instance.setEnabled(true);
      expect(RamadanPreviewMode.instance.isEnabled, isTrue);
      RamadanPreviewMode.instance.toggle();
      expect(RamadanPreviewMode.instance.isEnabled, isFalse);
      RamadanPreviewMode.instance.setEnabled(true);
      RamadanPreviewMode.instance.reset();
      expect(RamadanPreviewMode.instance.isEnabled, isFalse);
    });

    test('AppRouter tidak lagi mendaftarkan rute khusus /ramadan*', () {
      final registeredPaths = _collectRoutePaths(
        AppRouter.router.configuration.routes,
      );
      const removedPaths = [
        '/ramadan',
        '/ramadan/hub',
        '/ramadan/plan',
        '/ramadan/calendar',
        '/ramadan/collection',
        '/ramadan/share',
        '/ramadan/settings',
      ];

      for (final path in removedPaths) {
        expect(registeredPaths, isNot(contains(path)));
      }
      expect(
        registeredPaths.where((path) => path.startsWith('/ramadan')),
        isEmpty,
      );
      expect(registeredPaths, contains(AppRouter.createPlanPath));
    });
  });
}
