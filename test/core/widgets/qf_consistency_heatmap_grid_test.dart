import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_consistency_heatmap.dart';

void main() {
  Widget build({
    required DateTime rangeStart,
    required DateTime rangeEnd,
    DateTime? initialMonth,
  }) {
    return MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: QurafyTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: QfConsistencyHeatmap(
            title: 'Konsistensi bacaan',
            days: const [],
            rangeStart: rangeStart,
            rangeEnd: rangeEnd,
            initialMonth: initialMonth,
          ),
        ),
      ),
    );
  }

  /// Jumlah sel tanggal nyata pada halaman bulan yang sedang tampil.
  /// Sel pengisi (padding ke kelipatan 7) tidak ikut dihitung.
  int cellCount(WidgetTester tester) {
    return find
        .byWidgetPredicate(
          (w) =>
              w is Center &&
              w.key is ValueKey<String> &&
              (w.key as ValueKey<String>).value.startsWith('heatmap-cell-'),
        )
        .evaluate()
        .length;
  }

  group('grid bulanan', () {
    testWidgets('September 2026 menampilkan 30 sel tanggal', (tester) async {
      await tester.pumpWidget(
        build(
          rangeStart: DateTime(2026, 9, 1),
          rangeEnd: DateTime(2026, 9, 30),
          initialMonth: DateTime(2026, 9, 1),
        ),
      );

      expect(cellCount(tester), 30);
    });

    testWidgets('Oktober 2026 menampilkan 31 sel tanggal', (tester) async {
      await tester.pumpWidget(
        build(
          rangeStart: DateTime(2026, 10, 1),
          rangeEnd: DateTime(2026, 10, 31),
          initialMonth: DateTime(2026, 10, 1),
        ),
      );

      expect(cellCount(tester), 31);
    });

    testWidgets('Februari 2028 (kabisat) menampilkan 29 sel tanggal', (
      tester,
    ) async {
      await tester.pumpWidget(
        build(
          rangeStart: DateTime(2028, 2, 1),
          rangeEnd: DateTime(2028, 2, 29),
          initialMonth: DateTime(2028, 2, 1),
        ),
      );

      expect(cellCount(tester), 29);
    });

    testWidgets('Februari 2027 menampilkan 28 sel tanggal', (tester) async {
      await tester.pumpWidget(
        build(
          rangeStart: DateTime(2027, 2, 1),
          rangeEnd: DateTime(2027, 2, 28),
          initialMonth: DateTime(2027, 2, 1),
        ),
      );

      expect(cellCount(tester), 28);
    });

    testWidgets('tanggal 1 jatuh di kolom yang benar sesuai hari', (
      tester,
    ) async {
      // 1 September 2026 = Selasa. Grid dimulai Minggu, jadi tanggal 1 harus
      // berada di kolom ketiga (indeks 2), didahului dua sel kosong.
      await tester.pumpWidget(
        build(
          rangeStart: DateTime(2026, 9, 1),
          rangeEnd: DateTime(2026, 9, 30),
          initialMonth: DateTime(2026, 9, 1),
        ),
      );

      final rows = tester
          .widgetList<Row>(find.byType(Row))
          .where((r) => r.children.length == 7)
          .toList();
      expect(rows, isNotEmpty);

      // Baris pertama adalah label hari (S S R K J S M); baris grid pertama
      // adalah yang memuat sel bertanggal.
      final gridRow = rows.firstWhere(
        (r) => r.children.any(
          (c) =>
              (c as Expanded).child is Center &&
              ((c).child as Center).key is ValueKey<String>,
        ),
      );

      // Dua sel pertama pengisi kosong, sel ketiga bertanggal 1 September.
      expect((gridRow.children[0] as Expanded).child, isA<SizedBox>());
      expect((gridRow.children[1] as Expanded).child, isA<SizedBox>());
      final third = (gridRow.children[2] as Expanded).child;
      expect(third, isA<Center>());
      final key = (third as Center).key;
      expect(
        key,
        isA<ValueKey<String>>().having(
          (k) => k.value,
          'value',
          contains('2026-09-01'),
        ),
      );
    });

    testWidgets('tanggal 13 November 2026 jatuh di kolom Jumat', (
      tester,
    ) async {
      // 13 November 2026 = Jumat. Dengan urutan kolom Minggu → Sabtu, sel itu
      // harus berada di indeks 5 — bukan 6 (Sabtu).
      await tester.pumpWidget(
        build(
          rangeStart: DateTime(2026, 11, 1),
          rangeEnd: DateTime(2026, 11, 30),
          initialMonth: DateTime(2026, 11, 1),
        ),
      );

      final key = ValueKey(
        'heatmap-cell-${DateTime(2026, 11, 13).toIso8601String()}',
      );
      final row = tester.widget<Row>(
        find.ancestor(of: find.byKey(key), matching: find.byType(Row)).first,
      );
      final index = row.children.indexWhere(
        (c) =>
            (c as Expanded).child is Center && ((c).child as Center).key == key,
      );
      expect(index, 5);
    });

    testWidgets('semua tanggal berangka, berapapun statusnya', (tester) async {
      // 1–3 selesai, 4 terlewat, 5 mendatang.
      final days = <QfHeatmapDay>[
        for (var d = 1; d <= 3; d++)
          QfHeatmapDay(
            status: QfHeatmapDayStatus.completed,
            isToday: false,
            date: DateTime(2026, 9, d),
            dayNumber: d,
          ),
        QfHeatmapDay(
          status: QfHeatmapDayStatus.missed,
          isToday: false,
          date: DateTime(2026, 9, 4),
          dayNumber: 4,
        ),
        QfHeatmapDay(
          status: QfHeatmapDayStatus.upcoming,
          isToday: true,
          date: DateTime(2026, 9, 5),
          dayNumber: 5,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,

          theme: QurafyTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: QfConsistencyHeatmap(
                title: 'Jejak tilawahmu',
                days: days,
                rangeStart: DateTime(2026, 9, 1),
                rangeEnd: DateTime(2026, 9, 30),
                initialMonth: DateTime(2026, 9, 1),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Finder cellOf(int day) => find.byKey(
        ValueKey('heatmap-cell-${DateTime(2026, 9, day).toIso8601String()}'),
      );

      // Semua tanggal berangka, apapun statusnya (selesai, terlewat,
      // mendatang) dan termasuk tanggal terakhir bulan.
      for (final d in [1, 2, 3, 4, 5, 30]) {
        expect(
          find.descendant(of: cellOf(d), matching: find.text('$d')),
          findsOneWidget,
          reason: 'tanggal $d harus menampilkan angkanya',
        );
      }
    });

    testWidgets('dot hari mendatang berupa titik penuh, bukan cincin', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,

          theme: QurafyTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: QfConsistencyHeatmap(
                title: 'Jejak tilawahmu',
                days: [
                  QfHeatmapDay(
                    status: QfHeatmapDayStatus.upcoming,
                    isToday: false,
                    date: DateTime(2026, 9, 10),
                    dayNumber: 10,
                  ),
                ],
                rangeStart: DateTime(2026, 9, 1),
                rangeEnd: DateTime(2026, 9, 30),
                initialMonth: DateTime(2026, 9, 1),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cell = find.byKey(
        ValueKey('heatmap-cell-${DateTime(2026, 9, 10).toIso8601String()}'),
      );
      final circles = tester
          .widgetList<Container>(
            find.descendant(of: cell, matching: find.byType(Container)),
          )
          .where((c) {
            final d = c.decoration;
            return d is BoxDecoration && d.shape == BoxShape.circle;
          })
          .toList();

      // Titik penuh: ada isian warna, tanpa border cincin.
      expect(circles, isNotEmpty, reason: 'dot mendatang harus ada');
      final decoration = circles.first.decoration as BoxDecoration;
      expect(decoration.color, isNotNull);
      expect(decoration.border, isNull, reason: 'bukan cincin bergaris');
    });

    testWidgets('dot berada di atas angka tanggal', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,

          theme: QurafyTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: QfConsistencyHeatmap(
                title: 'Jejak tilawahmu',
                days: [
                  QfHeatmapDay(
                    status: QfHeatmapDayStatus.upcoming,
                    isToday: true,
                    date: DateTime(2026, 9, 10),
                    dayNumber: 10,
                  ),
                ],
                rangeStart: DateTime(2026, 9, 1),
                rangeEnd: DateTime(2026, 9, 30),
                initialMonth: DateTime(2026, 9, 1),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cell = find.byKey(
        ValueKey('heatmap-cell-${DateTime(2026, 9, 10).toIso8601String()}'),
      );
      final dotRect = tester.getRect(
        find.descendant(of: cell, matching: find.byType(GestureDetector)).first,
      );
      final numberRect = tester.getRect(
        find.descendant(of: cell, matching: find.text('10')),
      );

      // Dot di atas, angka di bawahnya, tanpa tumpang tindih.
      expect(dotRect.top, lessThan(numberRect.top));
      expect(dotRect.bottom, lessThanOrEqualTo(numberRect.top));
    });

    testWidgets('tanggal di luar rentang tetap berangka tapi tanpa dot', (
      tester,
    ) async {
      // Rentang mulai 6 Sep; tanggal 1–5 tetap punya sel berangka agar posisi
      // kolom benar, tapi tanpa dot status karena di luar rencana.
      await tester.pumpWidget(
        build(
          rangeStart: DateTime(2026, 9, 6),
          rangeEnd: DateTime(2026, 9, 30),
          initialMonth: DateTime(2026, 9, 6),
        ),
      );

      final day1 = find.byKey(
        ValueKey('heatmap-cell-${DateTime(2026, 9, 1).toIso8601String()}'),
      );
      expect(day1, findsOneWidget);

      // Angka tanggal tetap tampil.
      expect(
        find.descendant(of: day1, matching: find.text('1')),
        findsOneWidget,
      );

      // Tapi tidak ada dot status (tidak ada Container bulat).
      final circles = tester
          .widgetList<Container>(
            find.descendant(of: day1, matching: find.byType(Container)),
          )
          .where((c) {
            final d = c.decoration;
            return d is BoxDecoration && d.shape == BoxShape.circle;
          });
      expect(circles, isEmpty);
    });

    testWidgets('header menampilkan badge bulan berjalan', (tester) async {
      await tester.pumpWidget(
        build(
          rangeStart: DateTime(2026, 9, 1),
          rangeEnd: DateTime(2026, 12, 31),
          initialMonth: DateTime(2026, 11, 1),
        ),
      );

      expect(find.text('Nov 2026'), findsOneWidget);
    });

    testWidgets('checklist streak tetap tampil bersama badge bulan', (
      tester,
    ) async {
      // Regresi: dulu badge bulan menimpa slot kanan header sehingga streak
      // hilang sama sekali di halaman plan.
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,

          theme: QurafyTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: QfConsistencyHeatmap(
                title: 'Jejak tilawahmu',
                days: const [],
                streakDays: 5,
                rangeStart: DateTime(2026, 9, 6),
                rangeEnd: DateTime(2026, 12, 20),
                initialMonth: DateTime(2026, 9, 17),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Keduanya tampil: checklist streak dan badge bulan. Angka streak juga
      // muncul sebagai tanggal di grid, jadi dicari berpasangan dengan label
      // "5 hari" agar tidak tertukar.
      expect(find.text('5 hari'), findsOneWidget);
      expect(find.text('Sep 2026'), findsOneWidget);

      // Angka streak berada di baris yang sama dengan label "5 hari".
      final streakRow = find.ancestor(
        of: find.text('5 hari'),
        matching: find.byType(Row),
      );
      expect(
        find.descendant(of: streakRow.first, matching: find.text('5')),
        findsOneWidget,
      );
    });
  });
}
