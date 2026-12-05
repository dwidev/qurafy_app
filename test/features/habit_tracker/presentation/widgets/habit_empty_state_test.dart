import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/widgets/habit_empty_state.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  testWidgets('empty state menjelaskan keadaan dan menyediakan aksi tambah', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      localizedTestApp(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: HabitEmptyState(onAdd: () => tapped++),
          ),
        ),
        theme: QurafyTheme.light,
      ),
    );

    expect(find.text('Belum ada kebiasaan'), findsOneWidget);
    await tester.tap(find.text('Tambah yang pertama'));
    expect(tapped, 1);
  });
}
