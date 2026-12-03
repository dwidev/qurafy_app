import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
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
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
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

      // Pastikan label kolom hari tampil urut Minggu → Sabtu (M, S, S, R, K, J, S).
      expect(
        find.text('S'),
        findsNWidgets(3),
      ); // S (Senin), S (Selasa), S (Sabtu)
      expect(find.text('R'), findsOneWidget);
      expect(find.text('K'), findsOneWidget);
      expect(find.text('J'), findsOneWidget);
      expect(find.text('M'), findsOneWidget);
    });

    testWidgets('menampilkan badge streak dengan ikon api dan totalnya', (
      tester,
    ) async {
      final days = [
        QfHeatmapDay(status: QfHeatmapDayStatus.completed, isToday: false),
      ];

      await tester.pumpWidget(
        buildTestWidget(title: 'Konsistensi bacaan', days: days, streakDays: 5),
      );

      // Ikon api + angka total streak, didampingi label "5 hari".
      expect(find.byIcon(LucideIcons.flame), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('5 hari'), findsOneWidget);
    });

    testWidgets('badge streak tidak overflow pada layar sempit', (
      tester,
    ) async {
      // 360px adalah lebar ponsel paling sempit yang didukung; streak
      // berdigit banyak dulu meluber di sini.
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      for (final streak in [1, 12, 365]) {
        await tester.pumpWidget(
          buildTestWidget(
            title: 'Jejak tilawahmu',
            days: [
              QfHeatmapDay(
                status: QfHeatmapDayStatus.completed,
                isToday: false,
              ),
            ],
            streakDays: streak,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.takeException(),
          isNull,
          reason: 'streak $streak tidak boleh overflow',
        );
        expect(find.text('$streak'), findsOneWidget);
      }
    });

    testWidgets('badge bulan dan streak berdampingan tanpa overflow', (
      tester,
    ) async {
      // Kasus nyata halaman plan: mode bulan aktif DAN streak ada.
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      for (final streak in [1, 12, 365]) {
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
                  subtitle: 'Geser untuk lihat bulan lain',
                  days: const [],
                  streakDays: streak,
                  rangeStart: DateTime(2026, 7, 6),
                  rangeEnd: DateTime(2026, 12, 20),
                  initialMonth: DateTime(2026, 10, 17),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.takeException(),
          isNull,
          reason: 'bulan + streak $streak tidak boleh overflow',
        );
        // Keduanya hadir: badge bulan dan ikon api.
        expect(find.text('Okt 2026'), findsOneWidget);
        expect(find.byIcon(LucideIcons.flame), findsOneWidget);
      }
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
      expect(find.textContaining('Tuntas'), findsOneWidget);

      // Tutup detail lewat tombol x
      await tester.tap(find.byIcon(LucideIcons.x));
      await tester.pumpAndSettle();

      // Ringkasan muncul kembali
      expect(find.text('Tuntas (1)'), findsOneWidget);
    });
  });

  group('QfConsistencyHeatmap mode bulan', () {
    Widget buildMonthWidget({
      required List<QfHeatmapDay> days,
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
              days: days,
              rangeStart: rangeStart,
              rangeEnd: rangeEnd,
              initialMonth: initialMonth,
            ),
          ),
        ),
      );
    }

    // Rentang Sep–Des 2026 = September, Oktober, November, Desember.
    final rangeStart = DateTime(2026, 9, 6);
    final rangeEnd = DateTime(2026, 12, 20);

    testWidgets('membuka bulan initialMonth, bukan bulan pertama rentang', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildMonthWidget(
          days: const [],
          rangeStart: rangeStart,
          rangeEnd: rangeEnd,
          initialMonth: DateTime(2026, 11, 10),
        ),
      );

      expect(find.text('Nov 2026'), findsOneWidget);
      expect(find.text('Sep 2026'), findsNothing);
    });

    testWidgets('swipe mengubah label bulan', (tester) async {
      await tester.pumpWidget(
        buildMonthWidget(
          days: const [],
          rangeStart: rangeStart,
          rangeEnd: rangeEnd,
          initialMonth: DateTime(2026, 9, 6),
        ),
      );

      expect(find.text('Sep 2026'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(find.text('Okt 2026'), findsOneWidget);
    });

    testWidgets('tidak bisa digeser melewati batas akhir rentang', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildMonthWidget(
          days: const [],
          rangeStart: rangeStart,
          rangeEnd: rangeEnd,
          initialMonth: DateTime(2026, 12, 20),
        ),
      );

      expect(find.text('Des 2026'), findsOneWidget);

      // Geser ke kiri (bulan berikutnya) sudah di ujung rentang: tetap Des.
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(find.text('Des 2026'), findsOneWidget);
    });

    testWidgets('tidak bisa digeser melewati batas awal rentang', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildMonthWidget(
          days: const [],
          rangeStart: rangeStart,
          rangeEnd: rangeEnd,
          initialMonth: DateTime(2026, 9, 6),
        ),
      );

      await tester.drag(find.byType(PageView), const Offset(400, 0));
      await tester.pumpAndSettle();

      expect(find.text('Sep 2026'), findsOneWidget);
    });

    testWidgets('initialMonth di luar rentang dijepit ke dalam rentang', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildMonthWidget(
          days: const [],
          rangeStart: rangeStart,
          rangeEnd: rangeEnd,
          // Plan sudah selesai: "hari ini" melewati targetDate.
          initialMonth: DateTime(2027, 3, 1),
        ),
      );

      expect(find.text('Des 2026'), findsOneWidget);
    });

    testWidgets('days kosong tetap merender grid bulan tanpa crash', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildMonthWidget(
          days: const [],
          rangeStart: rangeStart,
          rangeEnd: rangeEnd,
          initialMonth: DateTime(2026, 9, 6),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(PageView), findsOneWidget);
    });

    testWidgets('tanggal tanpa data tidak menampilkan dot status', (
      tester,
    ) async {
      // Hanya 1 hari berstatus selesai di dalam rentang.
      final days = [
        QfHeatmapDay(
          status: QfHeatmapDayStatus.completed,
          isToday: false,
          date: DateTime(2026, 9, 10),
          dayNumber: 5,
        ),
      ];

      await tester.pumpWidget(
        buildMonthWidget(
          days: days,
          rangeStart: rangeStart,
          rangeEnd: rangeEnd,
          initialMonth: DateTime(2026, 9, 6),
        ),
      );

      // Hanya satu dot centang, bukan 30.
      expect(find.byIcon(LucideIcons.check), findsOneWidget);
    });

    testWidgets('rentang satu bulan hanya punya satu halaman', (tester) async {
      await tester.pumpWidget(
        buildMonthWidget(
          days: const [],
          rangeStart: DateTime(2026, 9, 1),
          rangeEnd: DateTime(2026, 9, 30),
          initialMonth: DateTime(2026, 9, 10),
        ),
      );

      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(PageView), const Offset(400, 0));
      await tester.pumpAndSettle();

      expect(find.text('Sep 2026'), findsOneWidget);
    });

    testWidgets('rentang terbalik (start > end) tidak bikin crash', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildMonthWidget(
          days: const [],
          rangeStart: DateTime(2026, 12, 20),
          rangeEnd: DateTime(2026, 9, 6),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
