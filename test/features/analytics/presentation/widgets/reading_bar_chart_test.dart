import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/reading_bar_chart.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: QurafyTheme.light,
    home: Scaffold(
      body: Center(child: SizedBox(width: 360, child: child)),
    ),
  );

  const points = [
    DailyReadingPoint(dayLabel: 'Sen', minutesRead: 0),
    DailyReadingPoint(dayLabel: 'Sel', minutesRead: 0, isToday: true),
  ];

  testWidgets('judul bawaan personal dipakai bila title tak diberi', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const ReadingBarChart(points: points)));
    await tester.pumpAndSettle();

    // Sentence case: judul ini adalah anak hierarki di dalam kartu, bukan
    // label seksi. Huruf kapital berspasi membuatnya berteriak melebihi
    // judul kartu di atasnya.
    expect(find.text('Aktivitas minggu ini'), findsOneWidget);
    expect(find.text('AKTIVITAS MEMBACA MINGGU INI'), findsNothing);
  });

  testWidgets('title kustom menggantikan judul bawaan', (tester) async {
    await tester.pumpWidget(
      wrap(
        const ReadingBarChart(
          points: points,
          groupMinutes: [10, 0],
          groupOnly: true,
          title: 'AKTIVITAS MINGGUAN',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AKTIVITAS MINGGUAN'), findsOneWidget);
    expect(find.text('AKTIVITAS MEMBACA MINGGU INI'), findsNothing);
  });

  testWidgets('groupOnly: batang pakai menit grup, tanpa legenda', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const ReadingBarChart(
          points: points,
          groupMinutes: [25, 0],
          groupOnly: true,
          title: 'AKTIVITAS MINGGUAN',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Nilai batang = menit grup ("25m"), bukan pribadi (0).
    expect(find.text('25m'), findsOneWidget);
    // Legenda Pribadi/Grup disembunyikan di mode grup-saja.
    expect(find.text('Pribadi'), findsNothing);
    expect(find.text('Grup'), findsNothing);
  });

  testWidgets('mode gabungan tetap menampilkan legenda Pribadi/Grup', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(const ReadingBarChart(points: points, groupMinutes: [5, 0])),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pribadi'), findsOneWidget);
    expect(find.text('Grup'), findsOneWidget);
  });

  testWidgets('baris total muncul dengan label', (tester) async {
    await tester.pumpWidget(
      wrap(
        const ReadingBarChart(
          points: points,
          groupMinutes: [25, 7],
          groupOnly: true,
          totalMinutes: 32,
          totalLabel: 'menit dibaca bersama',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('32'), findsOneWidget);
    expect(find.text('menit dibaca bersama'), findsOneWidget);
  });

  testWidgets('target menampilkan garis + label', (tester) async {
    await tester.pumpWidget(
      wrap(
        const ReadingBarChart(
          points: points,
          groupMinutes: [25, 7],
          groupOnly: true,
          targetMinutes: 20,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Target 20 mnt / hari'), findsOneWidget);
  });
}
