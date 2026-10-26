import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/weekly_recap/data/models/weekly_recap_model.dart';
import 'package:qurafy_app/features/weekly_recap/presentation/widgets/weekly_recap_banner.dart';

WeeklyRecapModel _dummyRecap() {
  return WeeklyRecapModel.fromJson({
    'weekStart': '2026-09-28',
    'weekEnd': '2026-10-04',
    'weekLabel': '28 Sep - 4 Okt 2026',
    'isEmpty': false,
    'totalReading': { "seconds": 8100, "minutes": 135, "hours": 2.2 },
    'totalPagesRead': 30,
    'activeDays': 5,
    'targetMetDays': 4,
    'missedDays': 1,
    'pausedDays': 1,
    'planName': 'Khatam Ramadhan 1447H',
    'dailyBreakdown': List.generate(7, (i) {
      return {
        'date': '2026-09-${28 + i}',
        'dayName': ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i],
        'status': i == 3 ? 'missed' : 'completed',
        'duration': { "seconds": 900, "minutes": 15, "hours": 0.2 },
        'pagesRead': 3,
        'isTargetMet': i != 3,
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
      };
    }),
  });
}

Widget _wrap(Widget child) {
  return MaterialApp(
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
}
