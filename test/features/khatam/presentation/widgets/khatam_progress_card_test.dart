import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_progress_bar.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/khatam_progress_card.dart';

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
    required int daysDone,
    required int totalDays,
    required int daysLeft,
    required int currentStreak,
  }) {
    return MaterialApp(
      theme: QurafyTheme.light,
      home: Scaffold(
        body: KhatamProgressCard(
          plan: testPlan,
          overview: testOverview,
          progressPct: progressPct,
          daysDone: daysDone,
          totalDays: totalDays,
          daysLeft: daysLeft,
          currentStreak: currentStreak,
        ),
      ),
    );
  }

  group('KhatamProgressCard', () {
    testWidgets('menampilkan progres, bilah gradasi, dan metrik section', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          progressPct: 0.40,
          daysDone: 12,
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
  });
}
