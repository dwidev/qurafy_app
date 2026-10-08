import 'package:intl/intl.dart';

import '../../domain/entities/analytics_data.dart';
import '../../domain/entities/recent_session_item.dart';
import '../../domain/entities/yearly_analytics.dart';
import '../widgets/all_time_khatam_journey_card.dart';
import '../widgets/analytics_hero_card.dart';
import '../widgets/monthly_breakdown_card.dart';
import '../widgets/monthly_comparison_card.dart';
import '../widgets/qurafy_consistency_calendar.dart';
import '../widgets/reading_bar_chart.dart';
import '../widgets/reading_history_tile.dart';
import '../widgets/weekly_comparison_card.dart';

class AnalyticsUiMapper {
  const AnalyticsUiMapper._();

  // --- WEEKLY MAPPERS ---

  static AnalyticsHeroCardData mapWeeklyHero(AnalyticsData data) {
    final weeklyOverview = data.weeklyOverview;
    final dateRange = weeklyOverview.weekRange;

    final thisWeekSeconds = weeklyOverview.totalDurationSeconds;
    final lastWeekSeconds = data.comparison.lastWeek.durationSeconds;
    final primaryHours = (thisWeekSeconds / 3600.0).toStringAsFixed(1);

    String? percentageDeltaText;
    bool isPositiveDelta = true;

    if (lastWeekSeconds > 0) {
      final delta =
          ((thisWeekSeconds - lastWeekSeconds) / lastWeekSeconds) * 100;
      isPositiveDelta = delta >= 0;
      percentageDeltaText =
          '${isPositiveDelta ? '+' : ''}${delta.toStringAsFixed(0)}%';
    }

    final consistencyDays = weeklyOverview.bars
        .where((b) => b.pagesRead > 0 || b.durationMinutes > 0)
        .length;

    return AnalyticsHeroCardData(
      dateRange: dateRange,
      primaryValue: primaryHours,
      primaryUnit: 'Jam',
      subtitle: 'Total waktu tilawah minggu ini',
      percentageDeltaText: percentageDeltaText,
      isPositiveDelta: isPositiveDelta,
      metrics: [
        AnalyticsMetricItem(
          label: 'Halaman',
          value: '${weeklyOverview.totalPagesRead} Hal',
        ),
        AnalyticsMetricItem(
          label: 'Sesi',
          value: '${data.comparison.thisWeek.sessionCount} Sesi',
        ),
        AnalyticsMetricItem(
          label: 'Konsistensi',
          value: '$consistencyDays Hari',
        ),
      ],
    );
  }

  static List<DailyReadingPoint> mapWeeklyChart(AnalyticsData data) {
    return data.weeklyOverview.bars
        .map(
          (bar) => DailyReadingPoint(
            dayLabel: bar.day,
            minutesRead: bar.durationMinutes,
            isToday: bar.isToday,
            isTargetMet: bar.isTargetMet,
          ),
        )
        .toList();
  }

  /// Menit baca **grup** per hari, paralel dengan [mapWeeklyChart]. Default 0
  /// bila backend belum mengirim segmen grup — aman untuk [ReadingBarChart]
  /// yang mengabaikan nilai 0.
  static List<int> mapWeeklyGroupMinutes(AnalyticsData data) {
    return data.weeklyOverview.bars
        .map((bar) => bar.groupDurationMinutes)
        .toList();
  }

  static List<WeeklyMetricComparison> mapWeeklyComparison(AnalyticsData data) {
    final thisWeek = data.comparison.thisWeek;
    final lastWeek = data.comparison.lastWeek;

    final thisDurationText = _formatDurationAdaptive(thisWeek.durationSeconds);
    final lastDurationText = _formatDurationAdaptive(lastWeek.durationSeconds);
    final deltaSeconds = thisWeek.durationSeconds - lastWeek.durationSeconds;
    final deltaDurationText = _formatDeltaDurationAdaptive(deltaSeconds);

    final deltaPages = thisWeek.pagesRead - lastWeek.pagesRead;
    final deltaPagesText = '${deltaPages >= 0 ? '+' : ''}$deltaPages hal';

    final deltaSessions = thisWeek.sessionCount - lastWeek.sessionCount;
    final deltaSessionsText =
        '${deltaSessions >= 0 ? '+' : ''}$deltaSessions sesi';

    return [
      WeeklyMetricComparison(
        label: 'Durasi',
        thisWeekValue: thisDurationText,
        lastWeekValue: lastDurationText,
        deltaText: deltaDurationText,
        isPositive: deltaSeconds >= 0,
      ),
      WeeklyMetricComparison(
        label: 'Halaman',
        thisWeekValue: '${thisWeek.pagesRead} Hal',
        lastWeekValue: '${lastWeek.pagesRead} Hal',
        deltaText: deltaPagesText,
        isPositive: deltaPages >= 0,
      ),
      WeeklyMetricComparison(
        label: 'Sesi',
        thisWeekValue: '${thisWeek.sessionCount} Sesi',
        lastWeekValue: '${lastWeek.sessionCount} Sesi',
        deltaText: deltaSessionsText,
        isPositive: deltaSessions >= 0,
      ),
    ];
  }

  static List<ReadingHistoryItem> mapRecentSessions(AnalyticsData data) {
    return data.recentSessions.map((session) {
      final dateText = _formatSessionDate(session.startedAt);

      String pagesOrVerses;
      if (session.startPosition != null && session.endPosition != null) {
        final startP = session.startPosition!.page;
        final endP = session.endPosition!.page;
        pagesOrVerses = startP == endP ? 'Hal $startP' : 'Hal $startP - $endP';
      } else if (session.pagesRead > 0) {
        pagesOrVerses = '${session.pagesRead} Halaman';
      } else {
        pagesOrVerses = '${session.versesRead} Ayat';
      }

      return ReadingHistoryItem(
        title: session.title,
        dateText: dateText,
        durationMinutes: session.durationMinutes,
        pagesOrVerses: pagesOrVerses,
        isCompleted: session.isCompleted,
        scope: session.scope,
        positionRange: _formatPositionRange(session),
      );
    }).toList();
  }

  /// Rentang posisi ringkas, mis. "Al-Ma'idah 5:82 → Al-An'am 6:35". Null bila
  /// salah satu posisi tidak tersedia.
  static String? _formatPositionRange(RecentSessionItem session) {
    final start = session.startPosition;
    final end = session.endPosition;
    if (start == null && end == null) return null;

    final startText = start != null
        ? '${start.surahNameId} ${start.surah}:${start.verse}'
        : '—';
    final endText = end != null
        ? '${end.surahNameId} ${end.surah}:${end.verse}'
        : '—';
    return '$startText → $endText';
  }

  // --- MONTHLY MAPPERS ---

  static AnalyticsHeroCardData mapMonthlyHero(AnalyticsData data) {
    final monthlyOverview = data.monthlyOverview;
    final dateRange = monthlyOverview.monthLabel;
    final totalSeconds = monthlyOverview.totalDurationSeconds;
    final primaryHours = (totalSeconds / 3600.0).toStringAsFixed(1);

    final lastMonthSeconds = data.comparison.lastMonth.durationSeconds;
    String? percentageDeltaText;
    bool isPositiveDelta = true;

    if (lastMonthSeconds > 0) {
      final delta =
          ((totalSeconds - lastMonthSeconds) / lastMonthSeconds) * 100;
      isPositiveDelta = delta >= 0;
      percentageDeltaText =
          '${isPositiveDelta ? '+' : ''}${delta.toStringAsFixed(0)}%';
    }

    return AnalyticsHeroCardData(
      dateRange: dateRange,
      primaryValue: primaryHours,
      primaryUnit: 'Jam',
      subtitle: 'Total waktu tilawah bulan ini',
      percentageDeltaText: percentageDeltaText,
      isPositiveDelta: isPositiveDelta,
      metrics: [
        AnalyticsMetricItem(
          label: 'Halaman',
          value: '${monthlyOverview.totalPagesRead} Hal',
        ),
        AnalyticsMetricItem(
          label: 'Ayat',
          value: '${monthlyOverview.totalVersesRead} Ayat',
        ),
        AnalyticsMetricItem(
          label: 'Juz',
          value: '~${monthlyOverview.juzEstimate.toStringAsFixed(1)} Juz',
        ),
      ],
    );
  }

  static List<List<CalendarDayData>> mapConsistencyCalendar(
    AnalyticsData data,
  ) {
    final monthlyOverview = data.monthlyOverview;
    final calendarDays = monthlyOverview.calendar;

    if (calendarDays.isEmpty) return [];

    final firstDate = calendarDays.first.date;
    final leadDays = (firstDate.weekday - DateTime.monday) % 7;

    final allDays = <CalendarDayData>[];

    for (int i = 0; i < leadDays; i++) {
      allDays.add(
        CalendarDayData(
          dayNumber: 0,
          date: firstDate.subtract(Duration(days: leadDays - i)),
          state: CalendarDayState.missed,
          isCurrentMonth: false,
          hasActivity: false,
        ),
      );
    }

    for (final calItem in calendarDays) {
      CalendarDayState state;
      switch (calItem.status) {
        case 'completed':
          state = CalendarDayState.completed;
          break;
        case 'today':
          state = CalendarDayState.today;
          break;
        case 'upcoming':
          state = CalendarDayState.upcoming;
          break;
        case 'paused':
          state = CalendarDayState.paused;
          break;
        case 'missed':
        default:
          state = CalendarDayState.missed;
          break;
      }

      allDays.add(
        CalendarDayData(
          dayNumber: calItem.dayNumber,
          date: calItem.date,
          state: state,
          isCurrentMonth: true,
          hasActivity: calItem.pagesRead > 0 || calItem.durationMinutes > 0,
        ),
      );
    }

    final weeks = <List<CalendarDayData>>[];
    for (int i = 0; i < allDays.length; i += 7) {
      final end = (i + 7 > allDays.length) ? allDays.length : i + 7;
      final week = allDays.sublist(i, end);
      while (week.length < 7) {
        final lastDay = week.last.date;
        week.add(
          CalendarDayData(
            dayNumber: 0,
            date: lastDay.add(const Duration(days: 1)),
            state: CalendarDayState.upcoming,
            isCurrentMonth: false,
            hasActivity: false,
          ),
        );
      }
      weeks.add(week);
    }

    return weeks;
  }

  static List<MonthWeekStat> mapMonthlyBreakdown(AnalyticsData data) {
    final monthlyOverview = data.monthlyOverview;
    return monthlyOverview.weeksBreakdown.map((item) {
      return MonthWeekStat(
        weekLabel: 'Minggu ${item.weekNumber}',
        dateRange: item.label,
        minutesRead: item.durationMinutes,
        pagesRead: item.pagesRead,
        targetCompletionRate: item.activeDays > 0
            ? (item.activeDays / 7.0).clamp(0.0, 1.0)
            : 0.0,
      );
    }).toList();
  }

  static List<MonthlyMetricComparison> mapMonthlyComparison(
    AnalyticsData data,
  ) {
    final thisMonth = data.comparison.thisMonth;
    final lastMonth = data.comparison.lastMonth;

    final thisDurationText = _formatDurationAdaptive(thisMonth.durationSeconds);
    final lastDurationText = _formatDurationAdaptive(lastMonth.durationSeconds);
    final deltaSeconds = thisMonth.durationSeconds - lastMonth.durationSeconds;
    final deltaDurationText = _formatDeltaDurationAdaptive(deltaSeconds);

    final deltaPages = thisMonth.pagesRead - lastMonth.pagesRead;
    final deltaPagesText = '${deltaPages >= 0 ? '+' : ''}$deltaPages hal';

    final deltaSessions = thisMonth.sessionCount - lastMonth.sessionCount;
    final deltaSessionsText =
        '${deltaSessions >= 0 ? '+' : ''}$deltaSessions sesi';

    return [
      MonthlyMetricComparison(
        label: 'Durasi',
        thisMonthValue: thisDurationText,
        lastMonthValue: lastDurationText,
        deltaText: deltaDurationText,
        isPositive: deltaSeconds >= 0,
      ),
      MonthlyMetricComparison(
        label: 'Halaman',
        thisMonthValue: '${thisMonth.pagesRead} Hal',
        lastMonthValue: '${lastMonth.pagesRead} Hal',
        deltaText: deltaPagesText,
        isPositive: deltaPages >= 0,
      ),
      MonthlyMetricComparison(
        label: 'Sesi',
        thisMonthValue: '${thisMonth.sessionCount} Sesi',
        lastMonthValue: '${lastMonth.sessionCount} Sesi',
        deltaText: deltaSessionsText,
        isPositive: deltaSessions >= 0,
      ),
    ];
  }

  // --- YEARLY MAPPERS ---

  static AnalyticsHeroCardData mapYearlyHero(
    YearlyAnalytics yearly, {
    YearlyAnalytics? previousYear,
  }) {
    final totals = yearly.totals;
    final primaryHours = (totals.totalDurationSeconds / 3600.0).toStringAsFixed(
      1,
    );

    String? percentageDeltaText;
    bool isPositiveDelta = true;

    if (previousYear != null && previousYear.totals.totalDurationSeconds > 0) {
      final delta =
          ((totals.totalDurationSeconds -
                  previousYear.totals.totalDurationSeconds) /
              previousYear.totals.totalDurationSeconds) *
          100;
      isPositiveDelta = delta >= 0;
      percentageDeltaText =
          '${isPositiveDelta ? '+' : ''}${delta.toStringAsFixed(0)}%';
    }

    final availableMonths = yearly.months.where((m) => m.isAvailable).length;

    return AnalyticsHeroCardData(
      dateRange: 'Tahun ${yearly.year}',
      primaryValue: primaryHours,
      primaryUnit: 'Jam',
      subtitle: '${totals.activeDays} hari aktif dalam setahun',
      percentageDeltaText: percentageDeltaText,
      isPositiveDelta: isPositiveDelta,
      metrics: [
        AnalyticsMetricItem(
          label: 'Halaman',
          value: '${_formatNumber(totals.totalPagesRead)} Hal',
        ),
        AnalyticsMetricItem(
          label: 'Sesi',
          value: '${_formatNumber(totals.totalSessionsCount)} Sesi',
        ),
        AnalyticsMetricItem(
          label: 'Bulan Aktif',
          value: '$availableMonths Bln',
        ),
      ],
    );
  }

  static List<MonthlyMetricComparison> mapYearlyComparison(
    YearlyAnalytics current,
    YearlyAnalytics previous,
  ) {
    final thisTotals = current.totals;
    final lastTotals = previous.totals;

    final thisDurationText = _formatDurationAdaptive(
      thisTotals.totalDurationSeconds,
    );
    final lastDurationText = _formatDurationAdaptive(
      lastTotals.totalDurationSeconds,
    );
    final deltaSeconds =
        thisTotals.totalDurationSeconds - lastTotals.totalDurationSeconds;
    final deltaDurationText = _formatDeltaDurationAdaptive(deltaSeconds);

    final deltaPages = thisTotals.totalPagesRead - lastTotals.totalPagesRead;
    final deltaPagesText = '${deltaPages >= 0 ? '+' : ''}$deltaPages hal';

    final deltaSessions =
        thisTotals.totalSessionsCount - lastTotals.totalSessionsCount;
    final deltaSessionsText =
        '${deltaSessions >= 0 ? '+' : ''}$deltaSessions sesi';

    return [
      MonthlyMetricComparison(
        label: 'Durasi',
        thisMonthValue: thisDurationText,
        lastMonthValue: lastDurationText,
        deltaText: deltaDurationText,
        isPositive: deltaSeconds >= 0,
      ),
      MonthlyMetricComparison(
        label: 'Halaman',
        thisMonthValue: '${thisTotals.totalPagesRead} Hal',
        lastMonthValue: '${lastTotals.totalPagesRead} Hal',
        deltaText: deltaPagesText,
        isPositive: deltaPages >= 0,
      ),
      MonthlyMetricComparison(
        label: 'Sesi',
        thisMonthValue: '${thisTotals.totalSessionsCount} Sesi',
        lastMonthValue: '${lastTotals.totalSessionsCount} Sesi',
        deltaText: deltaSessionsText,
        isPositive: deltaSessions >= 0,
      ),
    ];
  }

  // --- ALL-TIME MAPPERS ---

  static AnalyticsHeroCardData mapAllTimeHero(AnalyticsData data) {
    final summary = data.summary;
    final totalHours = (summary.totalReadingSeconds / 3600.0).toStringAsFixed(
      1,
    );

    return AnalyticsHeroCardData(
      dateRange: 'Riwayat Sejak Awal',
      primaryValue: totalHours,
      primaryUnit: 'Jam',
      subtitle: 'Akumulasi waktu tilawah di Qurafy',
      metrics: [
        AnalyticsMetricItem(
          label: 'Khatam Selesai',
          value: '${summary.totalKhatamCompleted} Kali',
        ),
        AnalyticsMetricItem(
          label: 'Total Halaman',
          value: '${_formatNumber(summary.totalPagesRead)} Hal',
        ),
        AnalyticsMetricItem(
          label: 'Total Sesi',
          value: '${_formatNumber(summary.totalSessionsCount)} Sesi',
        ),
      ],
    );
  }

  static List<CompletedPlanRecord> mapCompletedPlans(AnalyticsData data) {
    return data.completedPlans.map((plan) {
      return CompletedPlanRecord(
        id: plan.id,
        title: plan.title,
        durationText: '${plan.totalDays} Hari',
        finishedDate: DateFormat(
          'd MMM yyyy',
          'id_ID',
        ).format(plan.completedAt),
        totalMinutes: plan.totalReadingMinutes,
      );
    }).toList();
  }

  // --- HELPERS ---

  static String _formatDurationAdaptive(int seconds) {
    final totalMinutes = (seconds / 60).round();
    if (totalMinutes > 60) {
      final hours = (seconds / 3600.0).toStringAsFixed(1);
      return '$hours Jam';
    }
    return '$totalMinutes mnt';
  }

  static String _formatDeltaDurationAdaptive(int deltaSeconds) {
    final deltaMinutes = (deltaSeconds / 60).round();
    final sign = deltaMinutes >= 0 ? '+' : '';
    if (deltaMinutes.abs() > 60) {
      final hours = (deltaSeconds / 3600.0).toStringAsFixed(1);
      return '$sign$hours Jam';
    }
    return '$sign$deltaMinutes mnt';
  }

  static DateTime _stripTime(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day);

  static String _formatSessionDate(DateTime dt) {
    final localDt = dt.toLocal();
    final now = DateTime.now();
    final today = _stripTime(now);
    final target = _stripTime(localDt);
    final timeStr = DateFormat('HH:mm').format(localDt);

    if (target == today) {
      return 'Hari ini, $timeStr';
    } else if (target == today.subtract(const Duration(days: 1))) {
      return 'Kemarin, $timeStr';
    } else {
      final daysAgo = today.difference(target).inDays;
      if (daysAgo < 7) {
        return '$daysAgo hari lalu, $timeStr';
      }
      return '${DateFormat('d MMM yyyy', 'id_ID').format(localDt)}, $timeStr';
    }
  }

  static String _formatNumber(int number) {
    final formatter = NumberFormat('#,###', 'id_ID');
    return formatter.format(number).replaceAll(',', '.');
  }
}

class AnalyticsHeroCardData {
  final String dateRange;
  final String primaryValue;
  final String primaryUnit;
  final String subtitle;
  final String? percentageDeltaText;
  final bool isPositiveDelta;
  final List<AnalyticsMetricItem> metrics;

  const AnalyticsHeroCardData({
    required this.dateRange,
    required this.primaryValue,
    required this.primaryUnit,
    required this.subtitle,
    this.percentageDeltaText,
    this.isPositiveDelta = true,
    required this.metrics,
  });
}
