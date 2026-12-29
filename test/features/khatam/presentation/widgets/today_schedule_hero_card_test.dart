import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/today_schedule_hero_card.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

KhatamPlan _plan() => KhatamPlan(
  id: 'plan-1',
  name: 'Khatam Harian',
  status: 'active',
  targetDays: 30,
  startDate: DateTime(2027, 1, 1),
  targetDate: DateTime(2027, 1, 30),
);

KhatamSchedule _schedule(DateTime date) => KhatamSchedule(
  id: 'sched-next',
  planId: 'plan-1',
  dayNumber: 6,
  scheduledDate: date,
  status: 'upcoming',
  startPosition: const Position(
    page: 1,
    surah: 1,
    verse: 1,
    juz: 1,
    surahNameId: 'Al-Fatihah',
    surahNameArabic: 'الفاتحة',
  ),
  endPosition: const Position(
    page: 20,
    surah: 2,
    verse: 30,
    juz: 1,
    surahNameId: 'Al-Baqarah',
    surahNameArabic: 'البقرة',
  ),
);

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('id'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: QurafyTheme.light,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  testWidgets(
    'plan loaded tanpa schedule hari ini menampilkan state libur haid, bukan Memuat jadwal',
    (tester) async {
      await tester.pumpWidget(
        _app(
          TodayScheduleHeroCard(
            plan: _plan(),
            overview: null,
            schedule: null,
            daysDone: 5,
            scheduleStatus: 'Hari Ini',
            isLocked: false,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('HAID SELESAI'), findsOneWidget);
      expect(
        find.text('Haid selesai — jadwal tilawahmu lanjut besok'),
        findsOneWidget,
      );
      expect(find.text('Memuat jadwal...'), findsNothing);
    },
  );

  testWidgets(
    'jadwal berikutnya dari overview ditampilkan pada state libur haid',
    (tester) async {
      final next = DateTime(2027, 1, 6);
      await tester.pumpWidget(
        _app(
          TodayScheduleHeroCard(
            plan: _plan(),
            overview: KhatamOverview(
              totalDays: 30,
              completedDays: 5,
              missedDays: 0,
              remainingDays: 25,
              currentDay: 6,
              totalPages: 604,
              readPages: 100,
              progressPercentage: 16.0,
              status: 'active',
              streakDays: 3,
              schedules: [_schedule(next)],
            ),
            schedule: null,
            daysDone: 5,
            scheduleStatus: 'Hari Ini',
            isLocked: false,
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('6 Jan'), findsOneWidget);
      expect(find.text('Memuat jadwal...'), findsNothing);
    },
  );
}
