import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/recitation_feedback_colors.dart';
import 'package:qurafy_app/core/design_system/tajweed_colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/design_system/typography.dart';
import 'package:qurafy_app/features/ramadan/domain/entities/ramadan_day_record.dart';
import 'package:qurafy_app/features/ramadan/domain/entities/ramadan_plan_config.dart';
import 'package:qurafy_app/features/ramadan/presentation/state/ramadan_preview_mode.dart';
import 'package:qurafy_app/features/ramadan/presentation/state/ramadan_ui_controller.dart';

void main() {
  setUp(() {
    RamadanUiController.instance.reset();
    RamadanPreviewMode.instance.reset();
  });

  tearDown(() {
    RamadanUiController.instance.reset();
    RamadanPreviewMode.instance.reset();
  });

  group('RamadanTheme & RamadanPreviewMode', () {
    test(
      'themeFor mengganti QurafyColors terang tanpa menghapus extension lain',
      () {
        final themed = RamadanTheme.themeFor(QurafyTheme.light);

        expect(themed.brightness, Brightness.light);
        expect(themed.extension<QurafyColors>(), QurafyColors.ramadanLight);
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

        expect(themed.brightness, Brightness.dark);
        expect(themed.extension<QurafyColors>(), QurafyColors.ramadanDark);
        expect(themed.extension<QurafyTypography>(), isNotNull);
        expect(themed.extension<TajweedColors>(), isNotNull);
        expect(themed.extension<RecitationFeedbackColors>(), isNotNull);
        expect(themed.scaffoldBackgroundColor, QurafyColors.ramadanDark.paper);
      },
    );

    test('RamadanPreviewMode default false dan reset kembali ke false', () {
      expect(RamadanPreviewMode.instance.value, isFalse);
      RamadanPreviewMode.instance.setEnabled(true);
      expect(RamadanPreviewMode.instance.isEnabled, isTrue);
      RamadanPreviewMode.instance.reset();
      expect(RamadanPreviewMode.instance.isEnabled, isFalse);
    });
  });

  group('RamadanUiController', () {
    test(
      'memuat data dummy awal hari ke-12, 8 juz/240 halaman, streak 7 hari',
      () {
        final profile = RamadanUiController.instance.profile;

        expect(profile.hijriYear, 1448);
        expect(profile.currentDay, 12);
        expect(profile.plan.targetJuz, 30);
        expect(profile.completedJuz, 8);
        expect(profile.completedPages, 240);
        expect(profile.streakDays, 7);
        expect(profile.days, hasLength(30));
        expect(profile.presenceTrophyAchieved, isTrue);
        expect(profile.khatamTrophyAchieved, isFalse);
      },
    );

    test('toggle check-in tilawah hari ini memperbarui status dan streak', () {
      final controller = RamadanUiController.instance;
      expect(controller.profile.todayRecord.tilawahDone, isFalse);
      expect(controller.profile.streakDays, 7);

      controller.toggleTodayCheckIn(RamadanCheckInType.tilawah);
      expect(controller.profile.todayRecord.tilawahDone, isTrue);
      expect(controller.profile.streakDays, 8);
      expect(controller.profile.completedPages, 250);

      controller.toggleTodayCheckIn(RamadanCheckInType.tilawah);
      expect(controller.profile.todayRecord.tilawahDone, isFalse);
      expect(controller.profile.streakDays, 7);
      expect(controller.profile.completedPages, 240);
    });

    test('savePlan memperbarui target rencana dan porsi harian', () {
      final controller = RamadanUiController.instance;
      controller.setPlanActive(false);
      expect(controller.profile.plan.isActive, isFalse);

      controller.savePlan(
        const RamadanPlanConfig(
          type: RamadanPlanTargetType.juz15,
          targetJuz: 15,
          pagesPerDay: 10,
        ),
      );

      expect(controller.profile.plan.isActive, isTrue);
      expect(controller.profile.plan.targetJuz, 15);
      expect(controller.profile.plan.pagesPerDay, 10);
      expect(controller.profile.todayRecord.targetPages, 10);
    });
  });
}
