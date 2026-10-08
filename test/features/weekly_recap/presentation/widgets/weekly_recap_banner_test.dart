import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/weekly_recap/data/models/weekly_recap_model.dart';
import 'package:qurafy_app/features/weekly_recap/presentation/widgets/weekly_recap_banner.dart';

WeeklyRecapModel _dummyRecap({bool isEmpty = false}) {
  return WeeklyRecapModel.fromJson({
    'weekStart': '2026-09-28',
    'weekEnd': '2026-10-04',
    'weekLabel': '28 Sep - 4 Okt 2026',
    'isEmpty': isEmpty,
    'totalDurationMinutes': isEmpty ? 0 : 135,
    'totalPagesRead': isEmpty ? 0 : 30,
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
        'durationMinutes': 15,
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
  testWidgets('renders week label, plan, stats and 7 day dots', (tester) async {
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

    expect(find.text('28 Sep - 4 Okt 2026'), findsOneWidget);
    expect(find.text('Khatam Ramadhan 1447H'), findsOneWidget);
    expect(find.textContaining('Al-Baqarah'), findsWidgets);
    expect(find.textContaining('البقرة'), findsWidgets);
    for (final day in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']) {
      expect(find.text(day), findsOneWidget);
    }

    // No more "Lihat detail" CTA — whole banner taps to detail.
    expect(find.text('Lihat detail'), findsNothing);
    await tester.tap(find.text('28 Sep - 4 Okt 2026'));
    await tester.pump();
    expect(tapped, isTrue);

    final dismissIcon = find.descendant(
      of: find.byType(IconButton),
      matching: find.byIcon(LucideIcons.x),
    );
    await tester.tap(dismissIcon);
    expect(dismissed, isTrue);
  });

  testWidgets('renders empty-state copy when isEmpty', (tester) async {
    await tester.pumpWidget(
      _wrap(
        WeeklyRecapBanner(
          recap: _dummyRecap(isEmpty: true),
          onDismiss: () {},
          onTapDetail: () {},
        ),
      ),
    );

    expect(find.textContaining('Belum ada catatan pekan lalu'), findsOneWidget);
    expect(find.textContaining('Target'), findsNothing);
  });
}
