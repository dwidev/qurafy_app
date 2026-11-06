import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/widgets/habit_swipe_row.dart';

void main() {
  Widget buildApp(Widget child) => MaterialApp(
    theme: QurafyTheme.light,
    home: Scaffold(body: child),
  );

  testWidgets('geser kiri menampilkan aksi pin dan hapus', (tester) async {
    var pinned = 0;

    await tester.pumpWidget(
      buildApp(
        HabitSwipeRow(
          isPinned: false,
          onPin: () => pinned++,
          onDelete: () {},
          child: const SizedBox(height: 64.0, child: Text('Tilawah')),
        ),
      ),
    );

    await tester.drag(find.text('Tilawah'), const Offset(-160.0, 0));
    await tester.pumpAndSettle();

    expect(find.text('Pin'), findsOneWidget);
    await tester.tap(find.text('Pin'));
    expect(pinned, 1);
  });
}
