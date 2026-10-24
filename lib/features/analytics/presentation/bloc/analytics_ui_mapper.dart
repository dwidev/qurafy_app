import 'package:intl/intl.dart';

import '../../domain/entities/analytics_data.dart';
import '../../domain/entities/analytics_duration.dart';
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

  /// Hero kosong untuk cabang `overview` yang tidak terkirim. Dipakai agar
  /// pemanggil tidak perlu null-check berlapis; kartunya tetap tampil dengan
  /// angka nol, bukan melempar.
  static AnalyticsHeroCardData _emptyHero() {
    return const AnalyticsHeroCardData(
      dateRange: '',
      primaryValue: '0',
      primaryUnit: 'Jam',
      subtitle: '',
      metrics: [],
    );
  }

  // --- WEEKLY MAPPERS ---

  static AnalyticsHeroCardData mapWeeklyHero(AnalyticsData data) {
    // Tab mingguan selalu membawa cabang `overview.weekly`; bila tidak ada
    // (mis. dipanggil dari tab lain), kembalikan hero kosong alih-alih
    // melempar — UI tetap tenang.
    final weeklyOverview = data.weekly;
    if (weeklyOverview == null) return _emptyHero();
    final dateRange = weeklyOverview.weekRange;

    // Pakai `hours` langsung dari backend (contract §8.1) — tanpa konversi.
    final thisWeekSeconds = weeklyOverview.totalDuration.seconds;
    final lastWeekSeconds = data.comparison?.lastWeek.duration.seconds ?? 0;
    final primaryHours = weeklyOverview.totalDuration.hours.toStringAsFixed(1);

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
        .where((b) => b.pagesRead > 0 || b.duration.minutes > 0)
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
          value: '${data.comparison?.thisWeek.sessionCount ?? 0} Sesi',
        ),
        AnalyticsMetricItem(
          label: 'Konsistensi',
          value: '$consistencyDays Hari',
        ),
      ],
    );
  }

  static List<DailyReadingPoint> mapWeeklyChart(AnalyticsData data) {
    return (data.weekly?.bars ?? const [])
        .map(
          (bar) => DailyReadingPoint(
            dayLabel: bar.day,
            minutesRead: bar.duration.minutes,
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
    return (data.weekly?.bars ?? const [])
        .map((bar) => bar.groupDuration.minutes)
        .toList();
  }

  static List<WeeklyMetricComparison> mapWeeklyComparison(AnalyticsData data) {
    // `comparison` hanya ada di tab week & month; tab lain tidak punya
    // pembanding, jadi kartunya tidak dirender.
    final comparison = data.comparison;
    if (comparison == null) return const [];
    final thisWeek = comparison.thisWeek;
    final lastWeek = comparison.lastWeek;

    final thisDurationText = _formatDurationAdaptive(thisWeek.duration);
    final lastDurationText = _formatDurationAdaptive(lastWeek.duration);
    final deltaSeconds = thisWeek.duration.seconds - lastWeek.duration.seconds;
    final deltaDurationText = _formatDeltaDurationAdaptive(
      thisWeek.duration,
      lastWeek.duration,
    );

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
        durationMinutes: session.duration.minutes,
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
    final monthlyOverview = data.monthly;
    if (monthlyOverview == null) return _emptyHero();
    final dateRange = monthlyOverview.monthLabel;
    final totalSeconds = monthlyOverview.totalDuration.seconds;
    final primaryHours = monthlyOverview.totalDuration.hours.toStringAsFixed(1);

    final lastMonthSeconds = data.comparison?.lastMonth.duration.seconds ?? 0;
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
    // Kalender hanya ada di cabang bulanan; tab lain tidak punya kalender.
    final calendarDays = data.monthly?.calendar;
    if (calendarDays == null) return const [];

    if (calendarDays.isEmpty) return [];

    final firstDate = calendarDays.first.date;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final days = <CalendarDayData>[];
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
        // `partial` = ada bacaan tapi target harian belum tercapai (contract
        // §8.1). Tanpa cabang ini nilainya jatuh ke `default` dan hari yang
        // sebenarnya ada tilawahnya ikut tampil sebagai hari gagal.
        case 'partial':
          state = CalendarDayState.partial;
          break;
        case 'missed':
        default:
          state = CalendarDayState.missed;
          break;
      }

      // "Hari ini" ditentukan **tanggal nyata**, bukan hanya sinyal server.
      // API kadang tak mengirim status `'today'` (data dummy pun tidak), dan
      // tanpa ini lingkaran "hari ini" tak pernah muncul. Tetap hormati
      // `paused` (jeda) & `upcoming` (belum lewat) dari server.
      final isToday =
          calItem.date.year == today.year &&
          calItem.date.month == today.month &&
          calItem.date.day == today.day;
      if (isToday &&
          state != CalendarDayState.paused &&
          state != CalendarDayState.upcoming) {
        state = CalendarDayState.today;
      }

      days.add(
        CalendarDayData(
          dayNumber: calItem.dayNumber,
          date: calItem.date,
          state: state,
          isCurrentMonth: true,
          hasActivity: calItem.pagesRead > 0 || calItem.duration.minutes > 0,
        ),
      );
    }

    // Grid dibangun oleh helper bersama (dipakai juga kalender grup), agar
    // aturan kolom & padding cuma ada di satu tempat.
    return buildCalendarWeeks(
      month: firstDate,
      days: days,
      leadingBlanks: leadingBlanksForMondayStart(firstDate),
    );
  }

  static List<MonthWeekStat> mapMonthlyBreakdown(AnalyticsData data) {
    return (data.monthly?.weeksBreakdown ?? const []).map((item) {
      return MonthWeekStat(
        weekLabel: 'Minggu ${item.weekNumber}',
        dateRange: item.label,
        minutesRead: item.duration.minutes,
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
    // Sama seperti tab mingguan: tanpa `comparison` tidak ada yang dibandingkan.
    final comparison = data.comparison;
    if (comparison == null) return const [];
    final thisMonth = comparison.thisMonth;
    final lastMonth = comparison.lastMonth;

    final thisDurationText = _formatDurationAdaptive(thisMonth.duration);
    final lastDurationText = _formatDurationAdaptive(lastMonth.duration);
    final deltaSeconds =
        thisMonth.duration.seconds - lastMonth.duration.seconds;
    final deltaDurationText = _formatDeltaDurationAdaptive(
      thisMonth.duration,
      lastMonth.duration,
    );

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
    final primaryHours = totals.totalDuration.hours.toStringAsFixed(1);

    String? percentageDeltaText;
    bool isPositiveDelta = true;

    if (previousYear != null && previousYear.totals.totalDuration.seconds > 0) {
      final delta =
          ((totals.totalDuration.seconds -
                  previousYear.totals.totalDuration.seconds) /
              previousYear.totals.totalDuration.seconds) *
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

    final thisDurationText = _formatDurationAdaptive(thisTotals.totalDuration);
    final lastDurationText = _formatDurationAdaptive(lastTotals.totalDuration);
    final deltaSeconds =
        thisTotals.totalDuration.seconds - lastTotals.totalDuration.seconds;
    final deltaDurationText = _formatDeltaDurationAdaptive(
      thisTotals.totalDuration,
      lastTotals.totalDuration,
    );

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
    final totalHours = summary.totalReading.hours.toStringAsFixed(1);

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
        totalMinutes: plan.totalReading.minutes,
        totalHours: plan.totalReading.hours,
      );
    }).toList();
  }

  // --- HELPERS ---

  static String _formatDurationAdaptive(AnalyticsDuration duration) {
    if (duration.minutes > 60) {
      return '${duration.hours.toStringAsFixed(1)} Jam';
    }
    return '${duration.minutes} mnt';
  }

  static String _formatDeltaDurationAdaptive(
    AnalyticsDuration thisDuration,
    AnalyticsDuration lastDuration,
  ) {
    final deltaMinutes = thisDuration.minutes - lastDuration.minutes;
    final deltaHours = thisDuration.hours - lastDuration.hours;
    final sign = deltaMinutes >= 0 ? '+' : '';
    if (deltaMinutes.abs() > 60) {
      return '$sign${deltaHours.toStringAsFixed(1)} Jam';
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
