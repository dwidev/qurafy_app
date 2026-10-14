import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_progress_bar.dart';

void main() {
  Widget buildTestWidget({
    required double value,
    double height = 6.0,
    BorderRadiusGeometry? borderRadius,
  }) {
    return MaterialApp(
      theme: QurafyTheme.light,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 200.0,
            child: QfProgressBar(
              value: value,
              height: height,
              borderRadius: borderRadius,
            ),
          ),
        ),
      ),
    );
  }

  group('QfProgressBar', () {
    testWidgets('merender bilah progres dengan benar', (tester) async {
      await tester.pumpWidget(buildTestWidget(value: 0.5));

      expect(find.byType(QfProgressBar), findsOneWidget);
      expect(find.byType(FractionallySizedBox), findsOneWidget);

      final fractionalBox = tester.widget<FractionallySizedBox>(
        find.byType(FractionallySizedBox),
      );
      expect(fractionalBox.widthFactor, 0.5);
    });

    testWidgets('melakukan clamp nilai di luar rentang 0..1', (tester) async {
      await tester.pumpWidget(buildTestWidget(value: 1.5));

      final fractionalBox = tester.widget<FractionallySizedBox>(
        find.byType(FractionallySizedBox),
      );
      expect(fractionalBox.widthFactor, 1.0);
    });

    testWidgets('merender tinggi kustom', (tester) async {
      await tester.pumpWidget(buildTestWidget(value: 0.3, height: 8.0));

      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(QfProgressBar),
          matching: find.byType(Container).first,
        ),
      );
      expect(container.constraints?.minHeight, 8.0);
    });
  });
}
