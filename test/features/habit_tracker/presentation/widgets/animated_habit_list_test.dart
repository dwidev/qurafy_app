import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/widgets/animated_habit_list.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  const habitA = Habit(id: 'a', title: 'Alpha', iconKey: 'heart');
  const habitB = Habit(id: 'b', title: 'Beta', iconKey: 'book');

  Widget list(List<Habit> habits) => localizedTestApp(
    Scaffold(
      body: AnimatedHabitList(
        habits: habits,
        date: DateTime(2026, 11, 6),
        onToggle: (_) {},
        onIncrement: (_) {},
        onDecrement: (_) {},
        onPin: (_) {},
        onDelete: (_) {},
      ),
    ),
    theme: QurafyTheme.light,
  );

  testWidgets('item yang dipin bergerak ke atas setelah urutan berubah', (
    tester,
  ) async {
    await tester.pumpWidget(list(const [habitA, habitB]));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Alpha')).dy,
      lessThan(tester.getTopLeft(find.text('Beta')).dy),
    );

    await tester.pumpWidget(
      list(const [
        Habit(id: 'b', title: 'Beta', iconKey: 'book', isPinned: true),
        habitA,
      ]),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Beta')).dy,
      lessThan(tester.getTopLeft(find.text('Alpha')).dy),
    );
  });

  testWidgets('unpin memindahkan item yang sama ke bawah', (tester) async {
    const pinnedB = Habit(
      id: 'b',
      title: 'Beta',
      iconKey: 'book',
      isPinned: true,
    );

    await tester.pumpWidget(list(const [pinnedB, habitA]));
    await tester.pumpAndSettle();

    await tester.pumpWidget(list(const [habitA, habitB]));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Alpha')).dy,
      lessThan(tester.getTopLeft(find.text('Beta')).dy),
    );
  });
}
