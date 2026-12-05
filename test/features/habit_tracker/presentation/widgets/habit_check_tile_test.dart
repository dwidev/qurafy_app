import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/widgets/habit_check_tile.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  testWidgets('ketuk baris menandai selesai, bukan membuka form', (
    tester,
  ) async {
    var toggled = 0;

    await tester.pumpWidget(
      localizedTestApp(
        Scaffold(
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
          ),
        ),
        theme: QurafyTheme.light,
      ),
    );

    await tester.tap(find.text('Dzikir pagi'));
    await tester.pump();

    expect(toggled, 1);
  });

  testWidgets('habit mendatang ditandai dan tidak bisa dicentang', (
    tester,
  ) async {
    var toggled = 0;

    await tester.pumpWidget(
      localizedTestApp(
        Scaffold(
          body: HabitCheckTile(
            habit: const Habit(
              id: 'habit-2',
              title: 'Lari pagi',
              iconKey: 'activity',
              startDate: '2026-11-20',
            ),
            date: DateTime(2026, 11, 14),
            onToggle: (_) => toggled++,
            onIncrement: (_) {},
            onDecrement: (_) {},
          ),
        ),
        theme: QurafyTheme.light,
      ),
    );

    expect(find.text('Mendatang'), findsOneWidget);

    await tester.tap(find.text('Mendatang'));
    await tester.pump();

    expect(toggled, 0);
  });

  testWidgets('startDate rusak tidak menjatuhkan baris', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: HabitCheckTile(
            habit: const Habit(
              id: 'habit-3',
              title: 'Dzikir sore',
              iconKey: 'heart',
              startDate: 'bukan-tanggal',
            ),
            date: DateTime(2026, 11, 14),
            onToggle: (_) {},
            onIncrement: (_) {},
            onDecrement: (_) {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Dzikir sore'), findsOneWidget);
    expect(find.text('Mendatang'), findsNothing);
  });
}
