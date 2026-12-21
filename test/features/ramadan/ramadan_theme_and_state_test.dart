import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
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
    test(
      'themeFor mengganti QurafyColors terang tanpa menghapus extension lain',
      () {
        final themed = RamadanTheme.themeFor(QurafyTheme.light);
        final colors = themed.extension<QurafyColors>()!;

        expect(themed.brightness, Brightness.light);
        expect(colors, QurafyColors.ramadanLight);
        expect(colors.paper, const Color(0xFFFAF7F0));
        expect(colors.surface, const Color(0xFFFFFDF9));
        expect(colors.accent, const Color(0xFF0F3D2E));
        expect(colors.planSurfaceStart, colors.planSurfaceEnd);
        expect(themed.extension<QurafyTypography>(), isNotNull);
        expect(themed.extension<TajweedColors>(), isNotNull);
        expect(themed.extension<RecitationFeedbackColors>(), isNotNull);
        expect(themed.scaffoldBackgroundColor, QurafyColors.ramadanLight.paper);
      },
    );

    test(
      'themeFor mengganti QurafyColors gelap tanpa menghapus extension lain',
      () {
        final themed = RamadanTheme.themeFor(QurafyTheme.dark);
        final colors = themed.extension<QurafyColors>()!;

        expect(themed.brightness, Brightness.dark);
        expect(colors, QurafyColors.ramadanDark);
        expect(colors.paper, const Color(0xFF071712));
        expect(colors.surface, const Color(0xFF10271F));
        expect(colors.edge, const Color(0xFF1E3B30));
        expect(colors.edgeSoft, const Color(0xFF0D221B));
        expect(colors.accent, const Color(0xFFC6A15B));
        expect(colors.planSurfaceStart, colors.planSurfaceEnd);
        expect(themed.extension<QurafyTypography>(), isNotNull);
        expect(themed.extension<TajweedColors>(), isNotNull);
        expect(themed.extension<RecitationFeedbackColors>(), isNotNull);
        expect(themed.scaffoldBackgroundColor, QurafyColors.ramadanDark.paper);
      },
    );

    test('palet Ramadan terang dan gelap memenuhi rasio kontras WCAG AA', () {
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
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(palette.onAccent, palette.accent),
          greaterThanOrEqualTo(4.5),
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
