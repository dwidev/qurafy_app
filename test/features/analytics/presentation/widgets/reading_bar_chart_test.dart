import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/reading_bar_chart.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  Widget wrap(Widget child) => localizedTestApp(
    Scaffold(
      body: Center(child: SizedBox(width: 360, child: child)),
    ),
    theme: QurafyTheme.light,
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

  // ── Fade batang yang tidak dipilih ──────────────────────────────────────

  /// Opasitas **target** batang ke-[index], urut sesuai urutan batang.
  ///
  /// Ini membaca `AnimatedOpacity.opacity`, yaitu nilai yang dituju — bukan
  /// nilai yang sedang dirender. Berguna untuk memastikan batang mana yang
  /// diredupkan, tapi **tidak** bisa dipakai menguji animasinya.
  List<double> barTargetOpacities(WidgetTester tester) {
    return tester
        .widgetList<AnimatedOpacity>(
          find.descendant(
            of: find.byType(ReadingBarChart),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .map((w) => w.opacity)
        .toList();
  }

  /// Opasitas yang benar-benar **sedang dirender** per batang.
  ///
  /// `AnimatedOpacity.opacity` melompat ke nilai tujuan seketika; yang
  /// beranimasi adalah render object-nya. Karena itu pengujian "halus/tidak
  /// melompat" harus membaca `RenderAnimatedOpacity`, bukan properti widget.
  List<double> barRenderedOpacities(WidgetTester tester) {
    final result = <double>[];
    for (final element
        in find
            .descendant(
              of: find.byType(ReadingBarChart),
              matching: find.byType(AnimatedOpacity),
            )
            .evaluate()) {
      if (element.renderObject case final RenderAnimatedOpacity animated) {
        result.add(animated.opacity.value);
      }
    }
    return result;
  }

  testWidgets('batang lain meredup saat satu batang dipilih', (tester) async {
    await tester.pumpWidget(
      wrap(
        const ReadingBarChart(
          points: [
            DailyReadingPoint(dayLabel: 'Sen', minutesRead: 20),
            DailyReadingPoint(dayLabel: 'Sel', minutesRead: 15),
          ],
          selectedIndex: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final opacities = barRenderedOpacities(tester);
    expect(opacities.length, 2);
    // Batang terpilih tetap penuh, yang lain meredup.
    expect(opacities[1], 1.0);
    expect(opacities[0], lessThan(1.0));
  });

  testWidgets('peredupan dianimasikan, bukan melompat seketika', (
    tester,
  ) async {
    Widget build(int? selected) => wrap(
      ReadingBarChart(
        points: const [
          DailyReadingPoint(dayLabel: 'Sen', minutesRead: 20),
          DailyReadingPoint(dayLabel: 'Sel', minutesRead: 15),
        ],
        selectedIndex: selected,
      ),
    );

    await tester.pumpWidget(build(null));
    await tester.pumpAndSettle();
    expect(barRenderedOpacities(tester), [1.0, 1.0]);

    // Pilih batang kedua, lalu amati opasitas batang pertama di tengah animasi.
    await tester.pumpWidget(build(1));
    await tester.pump(); // frame pertama: animasi baru dimulai
    expect(
      barRenderedOpacities(tester)[0],
      1.0,
      reason: 'animasi harus mulai dari kondisi terang, bukan langsung redup',
    );

    await tester.pump(const Duration(milliseconds: 60));
    final mid = barRenderedOpacities(tester)[0];
    expect(
      mid,
      allOf(greaterThan(0.35), lessThan(1.0)),
      reason: 'di tengah animasi opasitas harus di antara awal dan akhir',
    );

    // Setelah animasi selesai, nilainya mencapai target.
    await tester.pumpAndSettle();
    expect(barRenderedOpacities(tester)[0], 0.35);
    expect(barTargetOpacities(tester)[0], 0.35);

    expect(tester.takeException(), isNull);
  });

  testWidgets('melepas pilihan memudarkan kembali ke penuh', (tester) async {
    Widget build(int? selected) => wrap(
      ReadingBarChart(
        points: const [
          DailyReadingPoint(dayLabel: 'Sen', minutesRead: 20),
          DailyReadingPoint(dayLabel: 'Sel', minutesRead: 15),
        ],
        selectedIndex: selected,
      ),
    );

    await tester.pumpWidget(build(0));
    await tester.pumpAndSettle();
    expect(barRenderedOpacities(tester)[1], 0.35);

    // Lepas pilihan: batang kedua harus memudar naik, bukan langsung penuh.
    await tester.pumpWidget(build(null));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(
      barRenderedOpacities(tester)[1],
      allOf(greaterThan(0.35), lessThan(1.0)),
    );

    await tester.pumpAndSettle();
    expect(barRenderedOpacities(tester), [1.0, 1.0]);

    expect(tester.takeException(), isNull);
  });
}
