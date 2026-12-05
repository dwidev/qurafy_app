import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/widgets/animated_habit_list.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  testWidgets('setelah dipin baris tetap bisa digeser lagi', (tester) async {
    const a = Habit(id: 'a', title: 'Alpha', iconKey: 'heart');
    const b = Habit(id: 'b', title: 'Beta', iconKey: 'book');

    var habits = const [a, b];

    await tester.pumpWidget(
      localizedTestApp(
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => AnimatedHabitList(
              habits: habits,
              date: DateTime(2026, 11, 6),
              onToggle: (_) {},
              onIncrement: (_) {},
              onDecrement: (_) {},
              onPin: (habit) => setState(() {
                habits = [
                  if (habit.isPinned)
                    Habit(
                      id: habit.id,
                      title: habit.title,
                      iconKey: habit.iconKey,
                    )
                  else
                    Habit(
                      id: habit.id,
                      title: habit.title,
                      iconKey: habit.iconKey,
                      isPinned: true,
                    ),
                  for (final h in habits)
                    if (h.id != habit.id) h,
                ];
              }),
              onDelete: (_) {},
            ),
          ),
        ),
        theme: QurafyTheme.light,
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.text('Beta'), const Offset(-160.0, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pin').last);
    await tester.pumpAndSettle();

    // Sekali lagi pada baris yang sama setelah pindah ke atas.
    await tester.drag(find.text('Beta'), const Offset(-160.0, 0));
    await tester.pumpAndSettle();

    expect(find.text('Lepas'), findsOneWidget);
  });
}
