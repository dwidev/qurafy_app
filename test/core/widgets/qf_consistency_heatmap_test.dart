import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_consistency_heatmap.dart';

void main() {
  Widget buildTestWidget({
    required String title,
    String? subtitle,
    required List<QfHeatmapDay> days,
    int? streakDays,
    ValueChanged<QfHeatmapDay>? onDayTap,
  }) {
    return MaterialApp(
      theme: QurafyTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: QfConsistencyHeatmap(
            title: title,
            subtitle: subtitle,
            days: days,
            streakDays: streakDays,
            onDayTap: onDayTap,
          ),
        ),
      ),
    );
  }

  group('QfConsistencyHeatmap', () {
    testWidgets('menampilkan judul, subtitle, dan header hari', (tester) async {
      final days = [
        QfHeatmapDay(
          status: QfHeatmapDayStatus.completed,
          isToday: false,
          date: DateTime(2026, 10, 1),
          dayNumber: 1,
        ),
        QfHeatmapDay(
          status: QfHeatmapDayStatus.upcoming,
          isToday: true,
          date: DateTime(2026, 10, 2),
          dayNumber: 2,
        ),
      ];

      await tester.pumpWidget(
        buildTestWidget(
          title: 'Konsistensi bacaan',
          subtitle: '30 hari terakhir',
          days: days,
        ),
      );

      expect(find.text('Konsistensi bacaan'), findsOneWidget);
      expect(find.text('30 hari terakhir'), findsOneWidget);

      // Pastikan label kolom hari tampil (S, S, R, K, J, S, M)
      expect(
        find.text('S'),
        findsNWidgets(3),
      ); // S (Senin), S (Sabtu), S (Selasa)
      expect(find.text('R'), findsOneWidget);
      expect(find.text('K'), findsOneWidget);
      expect(find.text('J'), findsOneWidget);
      expect(find.text('M'), findsOneWidget);
    });

    testWidgets('menampilkan badge streak saat streakDays > 0', (tester) async {
      final days = [
        QfHeatmapDay(status: QfHeatmapDayStatus.completed, isToday: false),
      ];

      await tester.pumpWidget(
        buildTestWidget(title: 'Konsistensi bacaan', days: days, streakDays: 5),
      );

      expect(find.text('5 hari streak'), findsOneWidget);
      expect(find.byIcon(LucideIcons.flame), findsOneWidget);
    });

    testWidgets('menampilkan ringkasan tuntas dan mendatang pada footer', (
      tester,
    ) async {
      final days = [
        QfHeatmapDay(status: QfHeatmapDayStatus.completed, isToday: false),
        QfHeatmapDay(status: QfHeatmapDayStatus.completed, isToday: false),
        QfHeatmapDay(status: QfHeatmapDayStatus.missed, isToday: false),
        QfHeatmapDay(status: QfHeatmapDayStatus.upcoming, isToday: true),
      ];

      await tester.pumpWidget(
        buildTestWidget(title: 'Konsistensi bacaan', days: days),
      );

      expect(find.text('Tuntas (2)'), findsOneWidget);
      expect(find.text('Terlewat (1)'), findsOneWidget);
      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('Mendatang'), findsOneWidget);
    });

    testWidgets('menampilkan detail hari saat cell di-tap', (tester) async {
      QfHeatmapDay? tappedDay;
      final targetDate = DateTime(2026, 10, 5);
      final days = [
        QfHeatmapDay(
          status: QfHeatmapDayStatus.completed,
          isToday: false,
          date: targetDate,
          dayNumber: 5,
        ),
      ];

      await tester.pumpWidget(
        buildTestWidget(
          title: 'Konsistensi bacaan',
          days: days,
          onDayTap: (day) => tappedDay = day,
        ),
      );

      // Tap ikon checkmark pada cell
      await tester.tap(find.byIcon(LucideIcons.check).first);
      await tester.pumpAndSettle();

      expect(tappedDay, isNotNull);
      expect(tappedDay?.dayNumber, 5);

      // Pill detail muncul menggantikan ringkasan
      expect(find.textContaining('Tuntas ✨'), findsOneWidget);

      // Tutup detail lewat tombol x
      await tester.tap(find.byIcon(LucideIcons.x));
      await tester.pumpAndSettle();

      // Ringkasan muncul kembali
      expect(find.text('Tuntas (1)'), findsOneWidget);
    });
  });
}
