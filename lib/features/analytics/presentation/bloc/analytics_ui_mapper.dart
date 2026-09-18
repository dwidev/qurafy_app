import 'package:intl/intl.dart';

import '../../domain/entities/analytics_data.dart';
import '../widgets/all_time_khatam_journey_card.dart';
import '../widgets/analytics_hero_card.dart';
import '../widgets/monthly_breakdown_card.dart';
import '../widgets/qurafy_consistency_calendar.dart';
import '../widgets/reading_bar_chart.dart';
import '../widgets/reading_history_tile.dart';
import '../widgets/weekly_comparison_card.dart';

class AnalyticsUiMapper {
  const AnalyticsUiMapper._();

  // --- WEEKLY MAPPERS ---

  static AnalyticsHeroCardData mapWeeklyHero(AnalyticsData data) {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));
    final dateRange =
        '${DateFormat('d', 'id_ID').format(startOfWeek)} - ${DateFormat('d MMMM yyyy', 'id_ID').format(endOfWeek)}';

    final thisWeekSeconds = data.comparison.thisWeek.durationSeconds;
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

    // Active days count in this week
    final dailyMap = {for (final s in data.dailyStats) _stripTime(s.date): s};
    int consistencyDays = 0;
    for (int i = 0; i < 7; i++) {
      final day = _stripTime(startOfWeek.add(Duration(days: i)));
      if (dailyMap.containsKey(day) && dailyMap[day]!.pagesRead > 0) {
        consistencyDays++;
      }
    }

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
          value: '${data.comparison.thisWeek.pagesRead} Hal',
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
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final dailyMap = {for (final s in data.dailyStats) _stripTime(s.date): s};

    final labels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Aha'];
    final points = <DailyReadingPoint>[];

    for (int i = 0; i < 7; i++) {
      final d = startOfWeek.add(Duration(days: i));
      final stripped = _stripTime(d);
      final stat = dailyMap[stripped];
      final isToday = _stripTime(now) == stripped;

      points.add(
        DailyReadingPoint(
          dayLabel: labels[i],
          minutesRead: stat != null ? (stat.durationSeconds / 60).round() : 0,
          versesRead: stat?.versesRead ?? 0,
          isToday: isToday,
        ),
      );
    }

    return points;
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
      ),
      WeeklyMetricComparison(
        label: 'Halaman',
        thisWeekValue: '${thisWeek.pagesRead} Hal',
        lastWeekValue: '${lastWeek.pagesRead} Hal',
        deltaText: deltaPagesText,
      ),
      WeeklyMetricComparison(
        label: 'Sesi',
        thisWeekValue: '${thisWeek.sessionCount} Sesi',
        lastWeekValue: '${lastWeek.sessionCount} Sesi',
        deltaText: deltaSessionsText,
      ),
    ];
  }

  static List<ReadingHistoryItem> mapRecentSessions(AnalyticsData data) {
    return data.recentSessions.map((session) {
      final durationMins = (session.durationSeconds / 60).round();
      final dateText = _formatSessionDate(session.startedAt);

      String pagesOrVerses;
      if (session.startPosition != null && session.endPosition != null) {
        final startP = session.startPosition!.page ?? 0;
        final endP = session.endPosition!.page ?? 0;
        pagesOrVerses = startP == endP ? 'Hal $startP' : 'Hal $startP - $endP';
      } else if (session.pagesRead > 0) {
        pagesOrVerses = '${session.pagesRead} Halaman';
      } else {
        pagesOrVerses = '${session.versesRead} Ayat';
      }

      return ReadingHistoryItem(
        title: session.title,
        dateText: dateText,
        durationMinutes: durationMins,
        pagesOrVerses: pagesOrVerses,
        isCompleted: session.isCompleted,
      );
    }).toList();
  }

  // --- MONTHLY MAPPERS ---

  static AnalyticsHeroCardData mapMonthlyHero(AnalyticsData data) {
    final now = DateTime.now();
    final endOfMonth = DateTime(now.year, now.month + 1, 0);
    final dateRange =
        '1 - ${endOfMonth.day} ${DateFormat('MMMM yyyy', 'id_ID').format(now)}';

    int monthlySeconds = 0;
    int monthlyPages = 0;

    for (final stat in data.dailyStats) {
      if (stat.date.year == now.year && stat.date.month == now.month) {
        monthlySeconds += stat.durationSeconds;
        monthlyPages += stat.pagesRead;
      }
    }

    final primaryHours = (monthlySeconds / 3600.0).toStringAsFixed(1);
    final juzEstimate = (monthlyPages / 20.0).toStringAsFixed(1);
    const totalTargetPages = 604;
    final completionPercent = ((monthlyPages / totalTargetPages) * 100)
        .clamp(0, 100)
        .round();

    return AnalyticsHeroCardData(
      dateRange: dateRange,
      primaryValue: primaryHours,
      primaryUnit: 'Jam',
      subtitle: 'Total waktu tilawah bulan ini',
      metrics: [
        AnalyticsMetricItem(label: 'Halaman', value: '$monthlyPages Hal'),
        AnalyticsMetricItem(label: 'Juz', value: '$juzEstimate Juz'),
        AnalyticsMetricItem(
          label: 'Tingkat Selesai',
          value: '$completionPercent%',
        ),
      ],
    );
  }

  static List<List<CalendarDayData>> mapConsistencyCalendar(
    AnalyticsData data,
  ) {
    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    final lastDayOfMonth = DateTime(now.year, now.month + 1, 0);

    final dailyMap = {for (final s in data.dailyStats) _stripTime(s.date): s};
    final todayStripped = _stripTime(now);

    int leadDays = (firstDayOfMonth.weekday - DateTime.monday) % 7;
    DateTime currentCursor = firstDayOfMonth.subtract(Duration(days: leadDays));

    final weeks = <List<CalendarDayData>>[];

    while (currentCursor.isBefore(lastDayOfMonth) ||
        weeks.isEmpty ||
        currentCursor.weekday != DateTime.monday) {
      final weekDays = <CalendarDayData>[];
      for (int i = 0; i < 7; i++) {
        final stripped = _stripTime(currentCursor);
        final isCurrentMonth = currentCursor.month == now.month;
        final stat = dailyMap[stripped];
        final hasActivity = (stat != null && stat.pagesRead > 0);

        CalendarDayState state;
        if (stripped == todayStripped) {
          state = CalendarDayState.today;
        } else if (stripped.isAfter(todayStripped)) {
          state = CalendarDayState.upcoming;
        } else if (hasActivity) {
          state = CalendarDayState.completed;
        } else {
          state = CalendarDayState.missed;
        }

        weekDays.add(
          CalendarDayData(
            dayNumber: currentCursor.day,
            date: stripped,
            state: state,
            isCurrentMonth: isCurrentMonth,
            hasActivity: hasActivity,
          ),
        );
        currentCursor = currentCursor.add(const Duration(days: 1));
      }
      weeks.add(weekDays);
      if (currentCursor.month != now.month &&
          currentCursor.weekday == DateTime.monday) {
        break;
      }
    }

    return weeks;
  }

  static List<MonthWeekStat> mapMonthlyBreakdown(AnalyticsData data) {
    final now = DateTime.now();
    final totalDaysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final dailyMap = {for (final s in data.dailyStats) _stripTime(s.date): s};
    final monthShort = DateFormat('MMM', 'id_ID').format(now);

    final weeks = <MonthWeekStat>[];
    for (int w = 0; w < 4; w++) {
      final startDay = w * 7 + 1;
      final endDay = (w == 3) ? totalDaysInMonth : (w + 1) * 7;
      final daysInThisBucket = endDay - startDay + 1;

      int minutes = 0;
      int pages = 0;
      int activeDays = 0;

      for (int d = startDay; d <= endDay; d++) {
        final date = DateTime(now.year, now.month, d);
        final stat = dailyMap[date];
        if (stat != null) {
          minutes += (stat.durationSeconds / 60).round();
          pages += stat.pagesRead;
          if (stat.pagesRead > 0) activeDays++;
        }
      }

      weeks.add(
        MonthWeekStat(
          weekLabel: 'Minggu ${w + 1}',
          dateRange: '$startDay - $endDay $monthShort',
          minutesRead: minutes,
          pagesRead: pages,
          targetCompletionRate: daysInThisBucket > 0
              ? activeDays / daysInThisBucket.toDouble()
              : 0.0,
        ),
      );
    }

    return weeks;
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
