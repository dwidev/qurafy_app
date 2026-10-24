import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_archive_day.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/khatam_daily_chart.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';

Position _pos(int page) => Position(
  page: page,
  surah: 1,
  verse: 1,
  juz: 1,
  surahNameId: 'Al-Fatihah',
  surahNameArabic: 'الفاتحة',
);

KhatamArchiveDay _day({
  required int dayNumber,
  required int minuteCount,
  int sessionCount = 1,
  String status = 'completed',
}) {
  return KhatamArchiveDay(
    scheduleId: 's$dayNumber',
    dayNumber: dayNumber,
    scheduledDate: DateTime(2025, 3, dayNumber.clamp(1, 28)),
    startPosition: _pos(1),
    endPosition: _pos(5),
    status: status,
    sessions: [
      for (var i = 0; i < sessionCount; i++)
        KhatamArchiveSession(
          sessionId: 'sess-$dayNumber-$i',
          sessionNumber: i + 1,
          startPosition: _pos(1 + i),
          endPosition: _pos(2 + i),
          startedAt: DateTime(2025, 3, dayNumber.clamp(1, 28), 20, 0),
          endedAt: DateTime(
            2025,
            3,
            dayNumber.clamp(1, 28),
            20,
            0,
          ).add(Duration(minutes: minuteCount)),
          durationSeconds: minuteCount * 60,
        ),
    ],
  );
}

/// Label nomor hari pada sumbu grafik — satu-satunya `Text` bernilai angka
/// murni di dalam daftar mendatar.
Finder _dayLabel(int dayNumber) => find.descendant(
  of: find.byType(ListView),
  matching: find.text('$dayNumber'),
);

Future<void> _pump(WidgetTester tester, List<KhatamArchiveDay> days) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: QurafyTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(child: KhatamDailyChart(days: days)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('total menit & hari aktif dihitung dari sesi', (tester) async {
    await _pump(tester, [
      _day(dayNumber: 1, minuteCount: 10),
      _day(dayNumber: 2, minuteCount: 20),
      _day(dayNumber: 3, minuteCount: 0, sessionCount: 0, status: 'missed'),
    ]);

    expect(find.text('30'), findsOneWidget);
    expect(find.text('menit · 2 hari'), findsOneWidget);
  });

  testWidgets('ketuk batang membuka rincian hari tepat di bawah grafik', (
    tester,
  ) async {
    await _pump(tester, [
      _day(dayNumber: 1, minuteCount: 10),
      _day(dayNumber: 2, minuteCount: 20, sessionCount: 2),
    ]);

    // Belum ada rincian sebelum batang diketik.
    expect(find.text('Hari 1'), findsNothing);
    expect(find.textContaining('Sesi 1'), findsNothing);

    // Ketuk batang hari kedua.
    await tester.tap(_dayLabel(2));
    await tester.pumpAndSettle();

    expect(find.text('Hari 2'), findsOneWidget);
    expect(find.text('Sesi 1'), findsOneWidget);
    expect(find.text('Sesi 2'), findsOneWidget);

    // Ketuk lagi → rincian tertutup.
    await tester.tap(_dayLabel(2));
    await tester.pumpAndSettle();
    expect(find.text('Hari 2'), findsNothing);
  });

  testWidgets('memilih batang lain mengganti rincian yang terbuka', (
    tester,
  ) async {
    await _pump(tester, [
      _day(dayNumber: 1, minuteCount: 10),
      _day(dayNumber: 2, minuteCount: 20),
    ]);

    await tester.tap(_dayLabel(1));
    await tester.pumpAndSettle();
    expect(find.text('Hari 1'), findsOneWidget);

    await tester.tap(_dayLabel(2));
    await tester.pumpAndSettle();
    expect(find.text('Hari 1'), findsNothing);
    expect(find.text('Hari 2'), findsOneWidget);
  });

  testWidgets('rincian menampilkan pesan bila hari tanpa sesi', (tester) async {
    await _pump(tester, [
      _day(dayNumber: 1, minuteCount: 0, sessionCount: 0, status: 'missed'),
    ]);

    await tester.tap(_dayLabel(1));
    await tester.pumpAndSettle();

    expect(
      find.text('Tidak ada sesi membaca yang tercatat untuk hari ini.'),
      findsOneWidget,
    );
  });

  testWidgets('grafik bisa digeser mendatar pada perjalanan panjang', (
    tester,
  ) async {
    await _pump(tester, [
      for (var i = 1; i <= 28; i++) _day(dayNumber: i, minuteCount: 5),
    ]);

    final listFinder = find.byType(ListView);
    expect(listFinder, findsOneWidget);
    expect(
      tester.widget<ListView>(listFinder).scrollDirection,
      Axis.horizontal,
    );

    // Hari terakhir belum terjangkau sebelum digeser.
    expect(_dayLabel(28), findsNothing);

    await tester.dragUntilVisible(
      _dayLabel(28),
      listFinder,
      const Offset(-120, 0),
    );
    await tester.pumpAndSettle();

    // Setelah digeser, ujung perjalanan bisa dicapai dan diketuk.
    await tester.tap(_dayLabel(28));
    await tester.pumpAndSettle();

    expect(find.text('Hari 28'), findsOneWidget);
  });

  testWidgets('hari tanpa aktivitas tetap punya batang tipis', (tester) async {
    await _pump(tester, [
      _day(dayNumber: 1, minuteCount: 0, sessionCount: 0, status: 'missed'),
    ]);

    // Batang tipis tetap dirender supaya sumbu hari tidak bolong.
    expect(find.byType(FractionallySizedBox), findsOneWidget);
  });
}
