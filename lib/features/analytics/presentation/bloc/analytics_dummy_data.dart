import 'package:intl/intl.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/analytics_comparison.dart';
import '../../domain/entities/analytics_data.dart';
import '../../domain/entities/analytics_duration.dart';
import '../../domain/entities/analytics_speed_insight.dart';
import '../../domain/entities/analytics_summary.dart';
import '../../domain/entities/completed_plan_item.dart';
import '../../domain/entities/monthly_overview.dart';
import '../../domain/entities/recent_session_item.dart';
import '../../domain/entities/weekly_overview.dart';

/// Data contoh (fallback untuk tier Free) — meniru bentuk payload backend
/// personal analytics (contract §8.1) di mana semua durasi adalah objek
/// `Duration` `{ seconds, minutes, hours }`.
class AnalyticsDummyData {
  const AnalyticsDummyData._();

  /// Membangun objek durasi konsisten dari [minutes] (fixture, bukan konversi
  /// runtime UI). `hours` dibulatkan 1 desimal sesuai aturan backend.
  static AnalyticsDuration _d(int minutes) {
    final seconds = minutes * 60;
    final hours = (seconds / 3600.0 * 10).round() / 10;
    return AnalyticsDuration(seconds: seconds, minutes: minutes, hours: hours);
  }

  static AnalyticsData sample(AppLocalizations l10n) {
    final now = DateTime.now();

    final weeklyBars = [
      WeeklyBarItem(
        day: DateFormat.E(l10n.localeName)
            .format(now.subtract(const Duration(days: 6))),
        date: now.subtract(const Duration(days: 6)),
        duration: _d(35),
        pagesRead: 10,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: DateFormat.E(l10n.localeName)
            .format(now.subtract(const Duration(days: 5))),
        date: now.subtract(const Duration(days: 5)),
        duration: _d(42),
        groupDuration: _d(15),
        pagesRead: 12,
        groupPagesRead: 4,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: DateFormat.E(l10n.localeName)
            .format(now.subtract(const Duration(days: 4))),
        date: now.subtract(const Duration(days: 4)),
        duration: _d(25),
        pagesRead: 8,
        isTargetMet: false,
        isToday: false,
      ),
      WeeklyBarItem(
        day: DateFormat.E(l10n.localeName)
            .format(now.subtract(const Duration(days: 3))),
        date: now.subtract(const Duration(days: 3)),
        duration: _d(50),
        groupDuration: _d(12),
        pagesRead: 15,
        groupPagesRead: 3,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: DateFormat.E(l10n.localeName)
            .format(now.subtract(const Duration(days: 2))),
        date: now.subtract(const Duration(days: 2)),
        duration: _d(60),
        pagesRead: 20,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: DateFormat.E(l10n.localeName)
            .format(now.subtract(const Duration(days: 1))),
        date: now.subtract(const Duration(days: 1)),
        duration: _d(30),
        pagesRead: 10,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: DateFormat.E(l10n.localeName).format(now),
        date: now,
        duration: _d(28),
        groupDuration: _d(20),
        pagesRead: 10,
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
        duration: isCompleted ? _d(35) : AnalyticsDuration.zero,
        pagesRead: isCompleted ? 10 : 0,
      );
    });

    final weeksBreakdown = [
      MonthlyWeekBreakdownItem(
        weekNumber: 1,
        label: l10n.analyticsWeekNumber(1),
        pagesRead: 75,
        duration: AnalyticsDuration(seconds: 14400, minutes: 240, hours: 4),
        activeDays: 6,
      ),
      MonthlyWeekBreakdownItem(
        weekNumber: 2,
        label: l10n.analyticsWeekNumber(2),
        pagesRead: 85,
        duration: AnalyticsDuration(seconds: 16200, minutes: 270, hours: 4.5),
        activeDays: 7,
      ),
      MonthlyWeekBreakdownItem(
        weekNumber: 3,
        label: l10n.analyticsWeekNumber(3),
        pagesRead: 65,
        duration: AnalyticsDuration(seconds: 12600, minutes: 210, hours: 3.5),
        activeDays: 5,
      ),
      MonthlyWeekBreakdownItem(
        weekNumber: 4,
        label: l10n.analyticsWeekNumber(4),
        pagesRead: 80,
        duration: AnalyticsDuration(seconds: 15300, minutes: 255, hours: 4.3),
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
        endedAt: now
            .subtract(const Duration(hours: 3))
            .add(const Duration(minutes: 22)),
        duration: _d(22),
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
        title: l10n.analyticsDummyGroupTitle,
        dayNumber: 0,
        startedAt: now.subtract(const Duration(days: 1, hours: 4)),
        endedAt: now
            .subtract(const Duration(days: 1, hours: 4))
            .add(const Duration(minutes: 30)),
        duration: _d(30),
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
        duration: _d(25),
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
        title: l10n.analyticsDummyGroupTitle,
        dayNumber: 0,
        startedAt: now.subtract(const Duration(days: 2, hours: 6)),
        endedAt: now
            .subtract(const Duration(days: 2, hours: 6))
            .add(const Duration(minutes: 18)),
        duration: _d(18),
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
        duration: _d(20),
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
        title: l10n.analyticsDummyPlanRamadhan,
        totalDays: 30,
        totalReading: _d(1200),
        completedAt: DateTime(now.year, now.month - 2, 10),
      ),
      CompletedPlanItem(
        id: 'dummy-plan-2',
        title: l10n.analyticsDummyPlanConsistency,
        totalDays: 60,
        totalReading: _d(2400),
        completedAt: DateTime(now.year, now.month - 5, 20),
      ),
    ];

    return AnalyticsData(
      // Data contoh memuat cabang mingguan sekaligus bulanan; `overviewType`
      // dipakai UI untuk memilih cabang mana yang dirender.
      overviewType: 'weekly',
      summary: const AnalyticsSummary(
        totalReading: AnalyticsDuration(
          seconds: 16200,
          minutes: 270,
          hours: 4.5,
        ),
        totalPagesRead: 85,
        totalVersesRead: 1420,
        totalSessionsCount: 12,
        totalKhatamCompleted: 2,
        totalActiveDays: 180,
        currentStreak: 14,
        longestStreak: 28,
      ),
      speedInsight: AnalyticsSpeedInsight(
        averageMinutesPerPage: 1.8,
        primeTimeWindow: l10n.analyticsDummyAfterFajr,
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
          duration: AnalyticsDuration(seconds: 16200, minutes: 270, hours: 4.5),
          pagesRead: 85,
          sessionCount: 12,
        ),
        lastWeek: PeriodComparisonMetric(
          duration: AnalyticsDuration(seconds: 13720, minutes: 229, hours: 3.8),
          pagesRead: 72,
          sessionCount: 10,
        ),
        thisMonth: PeriodComparisonMetric(
          duration: AnalyticsDuration(
            seconds: 58500,
            minutes: 975,
            hours: 16.3,
          ),
          pagesRead: 305,
          sessionCount: 40,
        ),
        lastMonth: PeriodComparisonMetric(
          duration: AnalyticsDuration(
            seconds: 50000,
            minutes: 833,
            hours: 13.9,
          ),
          pagesRead: 270,
          sessionCount: 36,
        ),
      ),
      weekly: WeeklyOverview(
        weekRange: l10n.analyticsDummyThisWeekRange,
        totalDuration: const AnalyticsDuration(
          seconds: 16200,
          minutes: 270,
          hours: 4.5,
        ),
        totalPagesRead: 85,
        dailyTargetMinutes: 30,
        bars: weeklyBars,
      ),
      monthly: MonthlyOverview(
        month: l10n.analyticsDummyThisMonth,
        year: now.year,
        monthLabel: l10n.analyticsDummyMonthlySummary,
        totalDuration: const AnalyticsDuration(
          seconds: 58500,
          minutes: 975,
          hours: 16.3,
        ),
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
