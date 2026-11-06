import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_habit_check_dot.dart';

void main() {
  testWidgets('ketukan beruntun saat animasi hanya memicu satu aksi', (
    tester,
  ) async {
    var taps = 0;
    var done = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => QfHabitCheckDot(
              done: done,
              animate: true,
              onPressed: () {
                taps++;
                setState(() => done = !done);
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(QfHabitCheckDot));
    await tester.pump();
    await tester.tap(find.byType(QfHabitCheckDot));
    await tester.tap(find.byType(QfHabitCheckDot));
    expect(taps, 1);

    // Animasi selesai → tombol terbuka lagi, termasuk untuk membatalkan.
    await tester.pumpAndSettle();
    await tester.tap(find.byType(QfHabitCheckDot));
    await tester.pumpAndSettle();
    expect(taps, 2);
    expect(done, isFalse);
  });
}
