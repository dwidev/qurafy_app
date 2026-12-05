import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_progress_bar.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/khatam_progress_card.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  final testPlan = KhatamPlan(
    id: 'plan-1',
    name: 'Khatam Ramadhan',
    targetDate: DateTime(2026, 11, 20),
    status: 'active',
  );

  final testOverview = KhatamOverview(
    plan: testPlan,
    totalDays: 30,
    completedDays: 12,
    missedDays: 0,
    remainingDays: 18,
    currentDay: 13,
    totalPages: 604,
    readPages: 240,
    progressPercentage: 40.0,
    status: 'active',
    streakDays: 5,
  );

  Widget buildTestWidget({
    required double progressPct,
    required int days,
    required int totalDays,
    required int daysLeft,
    required int currentStreak,
  }) {
    return localizedTestApp(
      Scaffold(
        body: KhatamProgressCard(
          plan: testPlan,
          overview: testOverview,
          progressPct: progressPct,
          days: days,
          totalDays: totalDays,
          daysLeft: daysLeft,
          currentStreak: currentStreak,
        ),
      ),
      theme: QurafyTheme.light,
    );
  }

  group('KhatamProgressCard', () {
    testWidgets('menampilkan progres, bilah gradasi, dan metrik section', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          progressPct: 0.40,
          days: 12,
          totalDays: 30,
          daysLeft: 18,
          currentStreak: 5,
        ),
      );

      expect(find.text('Progres khatam'), findsOneWidget);
      expect(find.text('Target: 20 Nov 2026'), findsOneWidget);
      expect(find.text('Hari 12 dari 30 hari'), findsOneWidget);
      expect(find.text('40%'), findsOneWidget);
      expect(find.text('18 hari'), findsOneWidget);
      expect(find.text('240/604'), findsOneWidget);
      expect(find.text('5 hari'), findsOneWidget);
      expect(find.byType(QfProgressBar), findsOneWidget);
    });

    testWidgets('menampilkan badge khatam penuh saat mulai dari Al-Fatihah', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          progressPct: 0.40,
          days: 12,
          totalDays: 30,
          daysLeft: 18,
          currentStreak: 5,
        ),
      );

      expect(find.text('Khatam penuh 30 juz'), findsOneWidget);
    });

    testWidgets(
      'menampilkan badge lanjutan khatam saat lanjut dari surah lain',
      (tester) async {
        final continuingPlan = KhatamPlan(
          id: 'plan-2',
          name: 'Lanjutan Khatam',
          startPosition: const Position(
            page: 22,
            surah: 2,
            verse: 142,
            juz: 2,
            surahNameId: 'Al-Baqarah',
            surahNameArabic: 'البقرة',
          ),
          targetDate: DateTime(2026, 11, 20),
          status: 'active',
        );

        await tester.pumpWidget(
          localizedTestApp(
            Scaffold(
              body: KhatamProgressCard(
                plan: continuingPlan,
                overview: testOverview,
                progressPct: 0.40,
                days: 12,
                totalDays: 30,
                daysLeft: 18,
                currentStreak: 5,
              ),
            ),
            theme: QurafyTheme.light,
          ),
        );

        expect(find.text('Lanjutan khatam'), findsOneWidget);
      },
    );

    testWidgets('menampilkan status "Belum dimulai" untuk plan upcoming', (
      tester,
    ) async {
      final upcomingPlan = KhatamPlan(
        id: 'plan-3',
        name: 'Khatam Ramadhan',
        startDate: DateTime(2026, 11, 25),
        targetDate: DateTime(2026, 12, 24),
        status: 'upcoming',
      );

      await tester.pumpWidget(
        localizedTestApp(
          Scaffold(
            body: KhatamProgressCard(
              plan: upcomingPlan,
              overview: testOverview,
              progressPct: 0.0,
              days: 0,
              totalDays: 30,
              daysLeft: 30,
              currentStreak: 0,
            ),
          ),
          theme: QurafyTheme.light,
        ),
      );

      expect(find.text('Belum dimulai · 25 Nov 2026'), findsOneWidget);

      // Progres dan metrik tetap tampil (tidak disembunyikan) untuk plan
      // upcoming — hanya badge yang berubah menjadi "Belum dimulai".
      expect(find.byType(QfProgressBar), findsOneWidget);
      expect(find.text('Hari 0 dari 30 hari'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
    });
  });
}
