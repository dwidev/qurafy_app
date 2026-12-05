import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/widgets/prayer_checklist.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  Widget buildApp(Widget child) =>
      localizedTestApp(Scaffold(body: child), theme: QurafyTheme.light);

  Habit prayer(DateTime? scheduledAt) => Habit(
    id: 'subuh',
    title: 'Sholat Subuh',
    iconKey: 'sunrise',
    category: HabitCategory.prayer,
    isPrayer: true,
    scheduledAt: scheduledAt,
  );

  testWidgets(
    'jam sholat belum diketahui tampil kerangka dan tak bisa dicentang',
    (tester) async {
      var toggled = 0;
      await tester.pumpWidget(
        buildApp(
          PrayerChecklist(
            prayers: [prayer(null)],
            date: DateTime.now(),
            onToggle: (_) => toggled++,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Subuh'), findsOneWidget);
      expect(find.byType(QfSkeleton), findsWidgets);

      await tester.tap(find.text('Subuh'));
      expect(toggled, 0);
    },
  );

  testWidgets('sholat yang belum masuk waktu tidak bisa dicentang', (
    tester,
  ) async {
    var toggled = 0;
    await tester.pumpWidget(
      buildApp(
        PrayerChecklist(
          prayers: [prayer(DateTime.now().add(const Duration(hours: 1)))],
          date: DateTime.now(),
          onToggle: (_) => toggled++,
        ),
      ),
    );

    await tester.tap(find.text('Subuh'), warnIfMissed: false);
    expect(toggled, 0);
  });

  testWidgets('sholat yang waktunya sudah lewat tetap bisa dicentang', (
    tester,
  ) async {
    var toggled = 0;
    await tester.pumpWidget(
      buildApp(
        PrayerChecklist(
          prayers: [prayer(DateTime.now().subtract(const Duration(hours: 1)))],
          date: DateTime.now(),
          onToggle: (_) => toggled++,
        ),
      ),
    );

    await tester.tap(find.text('Subuh'));
    expect(toggled, 1);
  });
}
