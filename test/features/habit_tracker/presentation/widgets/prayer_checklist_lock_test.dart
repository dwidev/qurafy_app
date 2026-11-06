import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/widgets/prayer_checklist.dart';

void main() {
  Widget buildApp(Widget child) => MaterialApp(
    theme: QurafyTheme.light,
    home: Scaffold(body: child),
  );

  Habit prayer(DateTime? scheduledAt) => Habit(
    id: 'subuh',
    title: 'Sholat Subuh',
    iconKey: 'sunrise',
    category: HabitCategory.prayer,
    isPrayer: true,
    scheduledAt: scheduledAt,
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
