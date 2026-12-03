import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/weekly_recap/data/models/weekly_recap_model.dart';
import 'package:qurafy_app/features/weekly_recap/presentation/widgets/weekly_recap_banner.dart';

WeeklyRecapModel _dummyRecap({List<int>? secondsPerDay}) {
  // Detik per hari berbeda-beda supaya tinggi batang benar-benar teruji.
  // Bila skala salah (mis. membaca field level hari yang sudah dihapus),
  // semua batang jatuh ke tinggi minimum dan test di bawah akan gagal.
  final seconds = secondsPerDay ?? [900, 1800, 600, 0, 2400, 1200, 900];
  return WeeklyRecapModel.fromJson({
    'weekStart': '2026-09-28',
    'weekEnd': '2026-10-04',
    'weekLabel': '28 Sep - 4 Okt 2026',
    'isEmpty': false,
    'totalReading': {"seconds": 8100, "minutes": 135, "hours": 2.2},
    'totalPagesRead': 30,
    'activeDays': 5,
    'targetMetDays': 4,
    'missedDays': 1,
    'pausedDays': 1,
    'planName': 'Khatam Ramadhan 1447H',
    'dailyBreakdown': List.generate(7, (i) {
      final sec = seconds[i];
      return {
        'date': '2026-09-${28 + i}',
        'dayName': ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i],
        'status': sec == 0 ? 'missed' : 'completed',
        'isTargetMet': sec > 0,
        // Angka harian ada di `schedules[]` (contract §8.3).
        'schedules': [
          if (sec > 0)
            {
              'scope': 'personal',
              'startPosition': {
                'page': 42,
                'surah': 2,
                'verse': 1,
                'juz': 1,
                'surahNameId': 'Al-Baqarah',
                'surahNameArabic': 'البقرة',
              },
              'endPosition': {
                'page': 47,
                'surah': 2,
                'verse': 86,
                'juz': 1,
                'surahNameId': 'Al-Baqarah',
                'surahNameArabic': 'البقرة',
              },
              'duration': {
                'seconds': sec,
                'minutes': (sec / 60).round(),
                'hours': ((sec / 60).round() / 60 * 10).round() / 10,
              },
              'pagesRead': 3,
              'sessionCount': 1,
            },
        ],
      };
    }),
  });
}

/// Tinggi tiap batang di dalam grafik mini banner, urut Senin–Minggu.
List<double> _barHeights(WidgetTester tester) {
  // Batang digambar sebagai Container berwarna putih di dalam ShaderMask;
  // ShaderMask adalah pembungkus seluruh baris, jadi dicari dari situ.
  final row = find.descendant(
    of: find.byType(ShaderMask),
    matching: find.byType(Container),
  );
  return tester
      .widgetList<Container>(row)
      .map((c) => (c.constraints?.maxHeight ?? 0).toDouble())
      .toList();
}

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('renders a simple white card with duration and week label', (
    tester,
  ) async {
    var tapped = false;
    var dismissed = false;

    await tester.pumpWidget(
      _wrap(
        WeeklyRecapBanner(
          recap: _dummyRecap(),
          onDismiss: () => dismissed = true,
          onTapDetail: () => tapped = true,
        ),
      ),
    );

    // Sederhana: label, satu baris fakta, tanpa tombol terpisah.
    expect(find.text('Rekap pekan lalu'), findsOneWidget);
    expect(find.text('135'), findsOneWidget);
    expect(find.textContaining('menit baca'), findsOneWidget);
    expect(find.textContaining('28 Sep - 4 Okt 2026'), findsOneWidget);

    // Tidak ada tombol "Rekap lengkap" dan tidak ada deretan nama hari —
    // detailnya ada di halaman terpisah, bukan di kartu ringkasan.
    expect(find.text('Rekap lengkap'), findsNothing);
    expect(find.text('Lihat rekap lengkap'), findsNothing);
    expect(find.text('Sen'), findsNothing);

    // Seluruh kartu membuka detail.
    await tester.tap(find.text('135'));
    await tester.pump();
    expect(tapped, isTrue);

    await tester.tap(find.byIcon(LucideIcons.x));
    await tester.pump();
    expect(dismissed, isTrue);
  });

  testWidgets('tinggi batang mengikuti detik baca tiap hari', (tester) async {
    // Regresi: sebelum angka harian dibaca dari `schedules[]`, semua batang
    // jatuh ke tinggi minimum karena skalanya membaca field yang sudah tidak
    // dikirim server — grafiknya tampak rata padahal pekan itu ada bacaan.
    await tester.pumpWidget(
      _wrap(
        WeeklyRecapBanner(
          recap: _dummyRecap(),
          onDismiss: () {},
          onTapDetail: () {},
        ),
      ),
    );
    await tester.pump();

    final heights = _barHeights(tester);
    expect(heights, hasLength(7));

    // Hari dengan detik terbanyak (Jumat, 2400s) harus paling tinggi.
    final maxHeight = heights.reduce((a, b) => a > b ? a : b);
    final minHeight = heights.reduce((a, b) => a < b ? a : b);
    expect(
      maxHeight,
      greaterThan(minHeight),
      reason: 'batang tidak boleh rata semua',
    );

    // Kamis tidak ada bacaan → batang terendah.
    expect(heights[3], minHeight);
    // Jumat adalah puncaknya.
    expect(heights[4], maxHeight);
  });

  testWidgets('batang mengukur total personal + grup, bukan personal saja', (
    tester,
  ) async {
    // Hari Jumat: personal 600s + grup 1800s = 2400s, total terbesar pekan.
    // Bila batang hanya mengukur personal, Jumat (600s) justru tampil lebih
    // pendek daripada Selasa (1200s) — inilah yang dikunci test ini.
    Map<String, dynamic> dur(int s) => {
      'seconds': s,
      'minutes': (s / 60).round(),
      'hours': ((s / 60).round() / 60 * 10).round() / 10,
    };

    final recap = WeeklyRecapModel.fromJson({
      'weekStart': '2026-09-28',
      'weekEnd': '2026-10-04',
      'weekLabel': '28 Sep - 4 Okt 2026',
      'isEmpty': false,
      'totalReading': dur(3600),
      'totalPersonalReading': dur(1800),
      'totalGroupReading': dur(1800),
      'totalPagesRead': 12,
      'totalPersonalPages': 6,
      'totalGroupPages': 6,
      'activeDays': 3,
      'targetMetDays': 2,
      'missedDays': 4,
      'pausedDays': 0,
      'dailyBreakdown': List.generate(7, (i) {
        // Selasa: personal 1200s. Jumat: personal 600s + grup 1800s.
        final personalSec = i == 1 ? 1200 : (i == 4 ? 600 : 0);
        final groupSec = i == 4 ? 1800 : 0;
        return {
          'date': '2026-09-${28 + i}',
          'dayName': ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i],
          'status': (personalSec + groupSec) > 0 ? 'completed' : 'missed',
          'isTargetMet': personalSec > 0,
          'schedules': [
            if (personalSec > 0)
              {
                'scope': 'personal',
                'duration': dur(personalSec),
                'pagesRead': 3,
                'sessionCount': 1,
              },
            if (groupSec > 0)
              {
                'scope': 'group',
                'duration': dur(groupSec),
                'pagesRead': 3,
                'sessionCount': 1,
              },
          ],
        };
      }),
    });

    await tester.pumpWidget(
      _wrap(
        WeeklyRecapBanner(recap: recap, onDismiss: () {}, onTapDetail: () {}),
      ),
    );
    await tester.pump();

    final heights = _barHeights(tester);
    expect(
      heights[4],
      greaterThan(heights[1]),
      reason: 'Jumat (2400s total) harus lebih tinggi dari Selasa (1200s)',
    );
  });

  testWidgets('hari yang hanya dibaca grup tetap punya batang', (tester) async {
    // Batang mengukur total hari (personal + grup). Bila hanya personal yang
    // dipakai, hari bermodel grup saja akan tampak kosong.
    final recap = WeeklyRecapModel.fromJson({
      'weekStart': '2026-09-28',
      'weekEnd': '2026-10-04',
      'weekLabel': '28 Sep - 4 Okt 2026',
      'isEmpty': false,
      'totalReading': {"seconds": 300, "minutes": 5, "hours": 0.1},
      'totalGroupReading': {"seconds": 300, "minutes": 5, "hours": 0.1},
      'totalPagesRead': 6,
      'totalGroupPages': 6,
      'activeDays': 1,
      'targetMetDays': 0,
      'missedDays': 6,
      'pausedDays': 0,
      'dailyBreakdown': List.generate(7, (i) {
        return {
          'date': '2026-09-${28 + i}',
          'dayName': ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i],
          'status': i == 0 ? 'completed' : 'missed',
          'isTargetMet': false,
          'schedules': [
            if (i == 0)
              {
                'scope': 'group',
                'duration': {"seconds": 300, "minutes": 5, "hours": 0.1},
                'pagesRead': 6,
                'sessionCount': 1,
              },
          ],
        };
      }),
    });

    await tester.pumpWidget(
      _wrap(
        WeeklyRecapBanner(recap: recap, onDismiss: () {}, onTapDetail: () {}),
      ),
    );
    await tester.pump();

    final heights = _barHeights(tester);
    final maxHeight = heights.reduce((a, b) => a > b ? a : b);
    final minHeight = heights.reduce((a, b) => a < b ? a : b);
    expect(heights[0], maxHeight, reason: 'Senin punya bacaan grup');
    expect(maxHeight, greaterThan(minHeight));
  });
}
