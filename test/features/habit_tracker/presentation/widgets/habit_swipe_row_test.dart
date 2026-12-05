import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/widgets/habit_swipe_row.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  Widget buildApp(Widget child) =>
      localizedTestApp(Scaffold(body: child), theme: QurafyTheme.light);

  testWidgets('geser kiri menampilkan aksi edit, pin, dan hapus', (
    tester,
  ) async {
    var edited = 0;
    var pinned = 0;

    await tester.pumpWidget(
      buildApp(
        HabitSwipeRow(
          isPinned: false,
          onEdit: () => edited++,
          onPin: () => pinned++,
          onDelete: () {},
          child: const SizedBox(height: 64.0, child: Text('Tilawah')),
        ),
      ),
    );

    await tester.drag(find.text('Tilawah'), const Offset(-220.0, 0));
    await tester.pumpAndSettle();

    expect(find.text('Ubah'), findsOneWidget);
    expect(find.text('Pin'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);
    await tester.tap(find.text('Pin'));
    expect(pinned, 1);

    await tester.drag(find.text('Tilawah'), const Offset(-220.0, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah'));
    expect(edited, 1);
  });
}
