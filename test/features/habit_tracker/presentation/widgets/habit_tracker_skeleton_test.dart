import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/widgets/habit_tracker_skeleton.dart';

void main() {
  testWidgets('kerangka habit tracker muat tanpa overflow di lebar 320', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320.0, 800.0);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: const Scaffold(body: HabitTrackerSkeleton()),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
