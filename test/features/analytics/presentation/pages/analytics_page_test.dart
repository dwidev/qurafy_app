import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/analytics/presentation/pages/analytics_page.dart';

void main() {
  testWidgets('renders AnalyticsPage and switches tabs without runtime error', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: QurafyTheme.light, home: const AnalyticsPage()),
    );

    await tester.pumpAndSettle();

    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('Minggu Ini'), findsOneWidget);
    expect(find.text('Bulan Ini'), findsOneWidget);
    expect(find.text('Sepanjang Waktu'), findsOneWidget);

    // Switch to Bulan Ini tab
    await tester.tap(find.text('Bulan Ini'));
    await tester.pumpAndSettle();
    expect(find.text('KALENDER KONSISTENSI'), findsOneWidget);

    // Switch to Sepanjang Waktu tab
    await tester.tap(find.text('Sepanjang Waktu'));
    await tester.pumpAndSettle();
    expect(find.text('PERJALANAN KHATAM AL-QUR\'AN'), findsOneWidget);
  });
}
