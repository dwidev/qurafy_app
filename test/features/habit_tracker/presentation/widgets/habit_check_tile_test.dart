import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/widgets/habit_check_tile.dart';

void main() {
  testWidgets('ketuk isi baris membuka form, bukan menandai selesai', (
    tester,
  ) async {
    var opened = 0;
    var toggled = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: Scaffold(
          body: HabitCheckTile(
            habit: const Habit(
              id: 'habit-1',
              title: 'Dzikir pagi',
              iconKey: 'heart',
            ),
            date: DateTime(2026, 11, 14),
            onToggle: (_) => toggled++,
            onIncrement: (_) {},
            onDecrement: (_) {},
            onOpen: (_) => opened++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Dzikir pagi'));
    await tester.pump();

    expect(opened, 1);
    expect(toggled, 0);
  });
}
