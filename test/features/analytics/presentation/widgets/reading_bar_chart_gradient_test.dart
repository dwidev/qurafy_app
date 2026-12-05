import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/widgets/qf_progress_bar.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/reading_bar_chart.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  Widget wrap(Widget child) => localizedTestApp(
    Scaffold(
      body: Center(child: SizedBox(width: 200, height: 320, child: child)),
    ),
    theme: QurafyTheme.light,
  );

  testWidgets('batang personal memakai warna progress bar', (tester) async {
    // 1. Ambil gradient progress bar (referensi).
    await tester.pumpWidget(wrap(const QfProgressBar(value: 0.5)));
    await tester.pumpAndSettle();
    final bar = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(QfProgressBar),
            matching: find.byType(Container),
          )
          .last,
    );
    final progressGradient =
        (bar.decoration as BoxDecoration).gradient as LinearGradient;

    // 2. Ambil gradient batang personal.
    await tester.pumpWidget(
      wrap(
        const ReadingBarChart(
          showHeader: false,
          points: [DailyReadingPoint(dayLabel: 'S', minutesRead: 90)],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final decorated = tester
        .widgetList<Container>(find.byType(Container))
        .where((c) => (c.decoration as BoxDecoration?)?.gradient != null)
        .toList();
    expect(decorated, isNotEmpty, reason: 'batang personal harus bergradasi');

    final chartGradient =
        (decorated.first.decoration as BoxDecoration).gradient
            as LinearGradient;

    // 3. Warna harus identik; hanya arahnya yang berbeda.
    expect(chartGradient.colors, progressGradient.colors);
    expect(chartGradient.begin, Alignment.topCenter);
    expect(chartGradient.end, Alignment.bottomCenter);
  });
}
