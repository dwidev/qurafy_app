import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/analytics_comparison.dart';
import '../../domain/entities/analytics_data.dart';
import '../../domain/entities/analytics_speed_insight.dart';
import '../../domain/entities/analytics_summary.dart';
import '../../domain/entities/completed_plan_item.dart';
import '../../domain/entities/monthly_overview.dart';
import '../../domain/entities/recent_session_item.dart';
import '../../domain/entities/weekly_overview.dart';

class AnalyticsDummyData {
  const AnalyticsDummyData._();

  static AnalyticsData get sample {
    final now = DateTime.now();

    final weeklyBars = [
      WeeklyBarItem(
        day: 'Sen',
        date: now.subtract(const Duration(days: 6)),
        durationMinutes: 35,
        pagesRead: 10,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: 'Sel',
        date: now.subtract(const Duration(days: 5)),
        durationMinutes: 42,
        pagesRead: 12,
        groupDurationMinutes: 15,
        groupPagesRead: 4,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: 'Rab',
        date: now.subtract(const Duration(days: 4)),
        durationMinutes: 25,
        pagesRead: 8,
        isTargetMet: false,
        isToday: false,
      ),
      WeeklyBarItem(
        day: 'Kam',
        date: now.subtract(const Duration(days: 3)),
        durationMinutes: 50,
        pagesRead: 15,
        groupDurationMinutes: 12,
        groupPagesRead: 3,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: 'Jum',
        date: now.subtract(const Duration(days: 2)),
        durationMinutes: 60,
        pagesRead: 20,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: 'Sab',
        date: now.subtract(const Duration(days: 1)),
        durationMinutes: 30,
        pagesRead: 10,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: 'Min',
        date: now,
        durationMinutes: 28,
        pagesRead: 10,
        groupDurationMinutes: 20,
        groupPagesRead: 6,
        isTargetMet: true,
        isToday: true,
      ),
    ];

    final calendarDays = List.generate(30, (index) {
      final dayNumber = index + 1;
      final isCompleted = dayNumber % 7 != 3;
      return MonthlyCalendarDayItem(
        date: DateTime(now.year, now.month, dayNumber),
        dayNumber: dayNumber,
        status: isCompleted ? 'completed' : 'missed',
        durationMinutes: isCompleted ? 35 : 0,
        pagesRead: isCompleted ? 10 : 0,
      );
    });

    const weeksBreakdown = [
      MonthlyWeekBreakdownItem(
        weekNumber: 1,
        label: 'Minggu 1',
        pagesRead: 75,
        durationMinutes: 240,
        activeDays: 6,
      ),
      MonthlyWeekBreakdownItem(
        weekNumber: 2,
        label: 'Minggu 2',
        pagesRead: 85,
        durationMinutes: 270,
        activeDays: 7,
      ),
      MonthlyWeekBreakdownItem(
        weekNumber: 3,
        label: 'Minggu 3',
        pagesRead: 65,
        durationMinutes: 210,
        activeDays: 5,
      ),
      MonthlyWeekBreakdownItem(
        weekNumber: 4,
        label: 'Minggu 4',
        pagesRead: 80,
        durationMinutes: 255,
        activeDays: 6,
      ),
    ];

    final recentSessions = [
      RecentSessionItem(
        id: 'dummy-1',
        scope: RecentSessionScope.personal,
        title: 'Al-Baqarah 142 - 176',
        dayNumber: 12,
        startedAt: now.subtract(const Duration(hours: 3)),
        endedAt: now.subtract(const Duration(hours: 3)).add(
          const Duration(minutes: 22),
        ),
        durationSeconds: 1320,
        durationMinutes: 22,
        startPosition: const Position(
          page: 21,
          surah: 2,
          verse: 142,
          juz: 1,
          surahNameId: 'Al-Baqarah',
          surahNameArabic: 'البقرة',
        ),
        endPosition: const Position(
          page: 26,
          surah: 2,
          verse: 176,
          juz: 2,
          surahNameId: 'Al-Baqarah',
          surahNameArabic: 'البقرة',
        ),
        pagesRead: 5,
        versesRead: 35,
        isCompleted: true,
      ),
      // Sesi Khatam Bareng — memakai scope group, planId/scheduleId null,
      // dayNumber 0 (lihat contract §8.1).
      RecentSessionItem(
        id: 'dummy-grup-1',
        scope: RecentSessionScope.group,
        title: 'Khatam Bareng',
        dayNumber: 0,
        startedAt: now.subtract(const Duration(days: 1, hours: 4)),
        endedAt: now
            .subtract(const Duration(days: 1, hours: 4))
            .add(const Duration(minutes: 30)),
        durationSeconds: 1800,
        durationMinutes: 30,
        startPosition: const Position(
          page: 210,
          surah: 9,
          verse: 1,
          juz: 10,
          surahNameId: 'At-Taubah',
          surahNameArabic: 'التوبة',
        ),
        endPosition: const Position(
          page: 215,
          surah: 9,
          verse: 46,
          juz: 10,
          surahNameId: 'At-Taubah',
          surahNameArabic: 'التوبة',
        ),
        pagesRead: 6,
        versesRead: 46,
        isCompleted: true,
      ),
      RecentSessionItem(
        id: 'dummy-2',
        scope: RecentSessionScope.personal,
        title: 'Ali \'Imran 1 - 35',
        dayNumber: 11,
        startedAt: now.subtract(const Duration(days: 1, hours: 2)),
        endedAt: now
            .subtract(const Duration(days: 1, hours: 2))
            .add(const Duration(minutes: 25)),
        durationSeconds: 1500,
        durationMinutes: 25,
        startPosition: const Position(
          page: 50,
          surah: 3,
          verse: 1,
          juz: 3,
          surahNameId: 'Ali \'Imran',
          surahNameArabic: 'آل عمران',
        ),
        endPosition: const Position(
          page: 55,
          surah: 3,
          verse: 35,
          juz: 3,
          surahNameId: 'Ali \'Imran',
          surahNameArabic: 'آل عمران',
        ),
        pagesRead: 6,
        versesRead: 35,
        isCompleted: true,
      ),
      RecentSessionItem(
        id: 'dummy-grup-2',
        scope: RecentSessionScope.group,
        title: 'Khatam Bareng',
        dayNumber: 0,
        startedAt: now.subtract(const Duration(days: 2, hours: 6)),
        endedAt: now
            .subtract(const Duration(days: 2, hours: 6))
            .add(const Duration(minutes: 18)),
        durationSeconds: 1080,
        durationMinutes: 18,
        startPosition: const Position(
          page: 300,
          surah: 18,
          verse: 1,
          juz: 15,
          surahNameId: 'Al-Kahf',
          surahNameArabic: 'الكهف',
        ),
        endPosition: const Position(
          page: 304,
          surah: 18,
          verse: 20,
          juz: 15,
          surahNameId: 'Al-Kahf',
          surahNameArabic: 'الكهف',
        ),
        pagesRead: 4,
        versesRead: 20,
        isCompleted: true,
      ),
      RecentSessionItem(
        id: 'dummy-3',
        scope: RecentSessionScope.personal,
        title: 'An-Nisa\' 1 - 23',
        dayNumber: 10,
        startedAt: now.subtract(const Duration(days: 2, hours: 5)),
        endedAt: now
            .subtract(const Duration(days: 2, hours: 5))
            .add(const Duration(minutes: 20)),
        durationSeconds: 1200,
        durationMinutes: 20,
        startPosition: const Position(
          page: 77,
          surah: 4,
          verse: 1,
          juz: 5,
          surahNameId: 'An-Nisa\'',
          surahNameArabic: 'النساء',
        ),
        endPosition: const Position(
          page: 81,
          surah: 4,
          verse: 23,
          juz: 5,
          surahNameId: 'An-Nisa\'',
          surahNameArabic: 'النساء',
        ),
        pagesRead: 5,
        versesRead: 23,
        isCompleted: true,
      ),
    ];

    final completedPlans = [
      CompletedPlanItem(
        id: 'dummy-plan-1',
        title: 'Khatam Ramadhan 1445H',
        totalDays: 30,
        totalReadingMinutes: 1200,
        completedAt: DateTime(now.year, now.month - 2, 10),
      ),
      CompletedPlanItem(
        id: 'dummy-plan-2',
        title: 'Khatam Istiqomah 60 Hari',
        totalDays: 60,
        totalReadingMinutes: 2400,
        completedAt: DateTime(now.year, now.month - 5, 20),
      ),
    ];

    return AnalyticsData(
      summary: const AnalyticsSummary(
        totalReadingSeconds: 16200,
        totalPagesRead: 85,
        totalVersesRead: 1420,
        totalSessionsCount: 12,
        totalKhatamCompleted: 2,
        totalActiveDays: 180,
        currentStreak: 14,
        longestStreak: 28,
      ),
      speedInsight: const AnalyticsSpeedInsight(
        averageMinutesPerPage: 1.8,
        primeTimeWindow: 'Ba\'da Subuh (05:00 - 06:30)',
        timeDistribution: TimeDistribution(
          subuh: 45,
          dhuha: 10,
          dzuhur: 15,
          ashar: 10,
          maghrib: 12,
          isya: 8,
          night: 0,
        ),
      ),
      comparison: const AnalyticsComparison(
        thisWeek: PeriodComparisonMetric(
          durationSeconds: 16200,
          pagesRead: 85,
          sessionCount: 12,
        ),
        lastWeek: PeriodComparisonMetric(
          durationSeconds: 13720,
          pagesRead: 72,
          sessionCount: 10,
        ),
        thisMonth: PeriodComparisonMetric(
          durationSeconds: 58500,
          pagesRead: 305,
          sessionCount: 40,
        ),
        lastMonth: PeriodComparisonMetric(
          durationSeconds: 50000,
          pagesRead: 270,
          sessionCount: 36,
        ),
      ),
      weeklyOverview: WeeklyOverview(
        weekRange: 'Senin - Minggu ini',
        totalDurationSeconds: 16200,
        totalPagesRead: 85,
        dailyTargetMinutes: 30,
        bars: weeklyBars,
      ),
      monthlyOverview: MonthlyOverview(
        month: 'Bulan Ini',
        year: now.year,
        monthLabel: 'Ringkasan Bulanan',
        totalDurationSeconds: 58500,
        totalPagesRead: 305,
        totalVersesRead: 4500,
        juzEstimate: 15.2,
        completionPercentage: 82,
        weeksBreakdown: weeksBreakdown,
        calendar: calendarDays,
      ),
      recentSessions: recentSessions,
      completedPlans: completedPlans,
    );
  }
}
