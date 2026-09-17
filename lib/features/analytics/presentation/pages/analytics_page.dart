import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../widgets/all_time_khatam_journey_card.dart';
import '../widgets/analytics_hero_card.dart';
import '../widgets/analytics_period_tabs.dart';
import '../widgets/monthly_breakdown_card.dart';
import '../widgets/qurafy_consistency_calendar.dart';
import '../widgets/reading_bar_chart.dart';
import '../widgets/reading_history_tile.dart';
import '../widgets/reading_speed_insight_card.dart';
import '../widgets/weekly_comparison_card.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  AnalyticsPeriod _selectedPeriod = AnalyticsPeriod.week;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Statistik',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space4,
            vertical: QurafySpacing.space2,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Period Tabs
              AnalyticsPeriodTabs(
                selectedPeriod: _selectedPeriod,
                onPeriodChanged: (period) {
                  setState(() => _selectedPeriod = period);
                },
              ),
              const SizedBox(height: QurafySpacing.space4),

              // Tab Views
              if (_selectedPeriod == AnalyticsPeriod.week)
                _buildWeeklyView(colors, typography)
              else if (_selectedPeriod == AnalyticsPeriod.month)
                _buildMonthlyView(colors, typography)
              else
                _buildAllTimeView(colors, typography),

              const SizedBox(height: QurafySpacing.space6),
            ],
          ),
        ),
      ),
    );
  }

  // --- 1. MINGGU INI VIEW ---
  Widget _buildWeeklyView(dynamic colors, dynamic typography) {
    final weeklyData = [
      const DailyReadingPoint(dayLabel: 'Sen', minutesRead: 25, versesRead: 30),
      const DailyReadingPoint(dayLabel: 'Sel', minutesRead: 40, versesRead: 50),
      const DailyReadingPoint(dayLabel: 'Rab', minutesRead: 15, versesRead: 20),
      const DailyReadingPoint(dayLabel: 'Kam', minutesRead: 35, versesRead: 42),
      const DailyReadingPoint(dayLabel: 'Jum', minutesRead: 60, versesRead: 75),
      const DailyReadingPoint(dayLabel: 'Sab', minutesRead: 20, versesRead: 25),
      const DailyReadingPoint(
        dayLabel: 'Aha',
        minutesRead: 45,
        versesRead: 55,
        isToday: true,
      ),
    ];

    final weeklyHistory = [
      const ReadingHistoryItem(
        title: 'Target Khatam Ramadhan #1',
        dateText: 'Hari ini, 06:15 WIB',
        durationMinutes: 45,
        pagesOrVerses: 'Hal 120 - 130',
        isCompleted: true,
      ),
      const ReadingHistoryItem(
        title: 'Membaca Mandiri (Al-Kahf)',
        dateText: 'Kemarin, 19:30 WIB',
        durationMinutes: 20,
        pagesOrVerses: '110 Ayat',
        isCompleted: true,
      ),
      const ReadingHistoryItem(
        title: 'Target Khatam Ramadhan #1',
        dateText: '2 hari lalu, 05:45 WIB',
        durationMinutes: 35,
        pagesOrVerses: 'Hal 110 - 120',
        isCompleted: true,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AnalyticsHeroCard(
          dateRange: '15 - 21 September 2026',
          primaryValue: '4.3',
          primaryUnit: 'Jam',
          subtitle: 'Total waktu tilawah minggu ini',
          percentageDeltaText: '+15%',
          isPositiveDelta: true,
          metrics: [
            AnalyticsMetricItem(label: 'Halaman', value: '70 Hal'),
            AnalyticsMetricItem(label: 'Sesi', value: '9 Sesi'),
            AnalyticsMetricItem(label: 'Konsistensi', value: '7 Hari'),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        ReadingBarChart(points: weeklyData),
        const SizedBox(height: QurafySpacing.space3),
        const WeeklyComparisonCard(
          comparisons: [
            WeeklyMetricComparison(
              label: 'Durasi',
              thisWeekValue: '4.3 Jam',
              lastWeekValue: '3.7 Jam',
              deltaText: '+35 mnt',
            ),
            WeeklyMetricComparison(
              label: 'Halaman',
              thisWeekValue: '70 Hal',
              lastWeekValue: '60 Hal',
              deltaText: '+10 hal',
            ),
            WeeklyMetricComparison(
              label: 'Sesi',
              thisWeekValue: '9 Sesi',
              lastWeekValue: '7 Sesi',
              deltaText: '+2 sesi',
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        const ReadingSpeedInsightCard(
          averageMinutesPerPage: 3.5,
          primeTimeWindow: 'Ba\'da Subuh',
        ),
        const SizedBox(height: QurafySpacing.space4),
        _buildSectionTitle('RIWAYAT SESI', colors, typography),
        const SizedBox(height: QurafySpacing.space2),
        ...weeklyHistory.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: ReadingHistoryTile(item: item),
          ),
        ),
      ],
    );
  }

  // --- 2. BULAN INI VIEW ---
  Widget _buildMonthlyView(dynamic colors, dynamic typography) {
    final calendarWeeks = [
      // Week 1 (Aug 31 - Sep 6)
      [
        const CalendarDayData(
          dayNumber: 31,
          state: CalendarDayState.upcoming,
          isCurrentMonth: false,
        ),
        const CalendarDayData(dayNumber: 1, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 2, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 3, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 4, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 5, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 6, state: CalendarDayState.completed),
      ],
      // Week 2 (Sep 7 - 13)
      [
        const CalendarDayData(dayNumber: 7, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 8, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 9, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 10, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 11, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 12, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 13, state: CalendarDayState.completed),
      ],
      // Week 3 (Sep 14 - 20)
      [
        const CalendarDayData(dayNumber: 14, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 15, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 16, state: CalendarDayState.completed),
        const CalendarDayData(dayNumber: 17, state: CalendarDayState.today),
        const CalendarDayData(dayNumber: 18, state: CalendarDayState.upcoming),
        const CalendarDayData(dayNumber: 19, state: CalendarDayState.upcoming),
        const CalendarDayData(dayNumber: 20, state: CalendarDayState.upcoming),
      ],
      // Week 4 (Sep 21 - 27)
      [
        const CalendarDayData(dayNumber: 21, state: CalendarDayState.upcoming),
        const CalendarDayData(dayNumber: 22, state: CalendarDayState.upcoming),
        const CalendarDayData(dayNumber: 23, state: CalendarDayState.upcoming),
        const CalendarDayData(dayNumber: 24, state: CalendarDayState.upcoming),
        const CalendarDayData(dayNumber: 25, state: CalendarDayState.upcoming),
        const CalendarDayData(dayNumber: 26, state: CalendarDayState.upcoming),
        const CalendarDayData(dayNumber: 27, state: CalendarDayState.upcoming),
      ],
      // Week 5 (Sep 28 - Oct 4)
      [
        const CalendarDayData(dayNumber: 28, state: CalendarDayState.upcoming),
        const CalendarDayData(dayNumber: 29, state: CalendarDayState.upcoming),
        const CalendarDayData(dayNumber: 30, state: CalendarDayState.upcoming),
        const CalendarDayData(
          dayNumber: 1,
          state: CalendarDayState.upcoming,
          isCurrentMonth: false,
        ),
        const CalendarDayData(
          dayNumber: 2,
          state: CalendarDayState.upcoming,
          isCurrentMonth: false,
        ),
        const CalendarDayData(
          dayNumber: 3,
          state: CalendarDayState.upcoming,
          isCurrentMonth: false,
        ),
        const CalendarDayData(
          dayNumber: 4,
          state: CalendarDayState.upcoming,
          isCurrentMonth: false,
        ),
      ],
    ];

    final monthlyWeeks = [
      const MonthWeekStat(
        weekLabel: 'Minggu 1',
        dateRange: '1 - 7 Sep',
        minutesRead: 240,
        pagesRead: 70,
        targetCompletionRate: 1.0,
      ),
      const MonthWeekStat(
        weekLabel: 'Minggu 2',
        dateRange: '8 - 14 Sep',
        minutesRead: 210,
        pagesRead: 60,
        targetCompletionRate: 0.85,
      ),
      const MonthWeekStat(
        weekLabel: 'Minggu 3',
        dateRange: '15 - 21 Sep',
        minutesRead: 260,
        pagesRead: 75,
        targetCompletionRate: 1.0,
      ),
      const MonthWeekStat(
        weekLabel: 'Minggu 4',
        dateRange: '22 - 28 Sep',
        minutesRead: 180,
        pagesRead: 50,
        targetCompletionRate: 0.75,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AnalyticsHeroCard(
          dateRange: '1 - 30 September 2026',
          primaryValue: '18.5',
          primaryUnit: 'Jam',
          subtitle: 'Total tilawah September (24 hari aktif)',
          percentageDeltaText: '+22%',
          isPositiveDelta: true,
          metrics: [
            AnalyticsMetricItem(label: 'Halaman', value: '255 Hal'),
            AnalyticsMetricItem(label: 'Juz', value: '12.5 Juz'),
            AnalyticsMetricItem(label: 'Tingkat Selesai', value: '92%'),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        QurafyConsistencyCalendar(
          monthTitle: 'Kalender Konsistensi',
          streakDays: 16,
          targetDays: 24,
          weeks: calendarWeeks,
        ),
        const SizedBox(height: QurafySpacing.space3),
        MonthlyBreakdownCard(
          monthTitle: 'Rincian Per Minggu',
          fullPeriodRange: '1 - 30 September 2026',
          weeks: monthlyWeeks,
        ),
        const SizedBox(height: QurafySpacing.space3),
        const ReadingSpeedInsightCard(
          averageMinutesPerPage: 3.8,
          primeTimeWindow: 'Subuh & Maghrib',
        ),
      ],
    );
  }

  // --- 3. SEPANJANG WAKTU VIEW ---
  Widget _buildAllTimeView(dynamic colors, dynamic typography) {
    final completedPlans = [
      const CompletedPlanRecord(
        title: 'Target Khatam Ramadhan 1447H',
        durationText: '30 Hari',
        finishedDate: '28 Mar 2026',
        totalMinutes: 28,
      ),
      const CompletedPlanRecord(
        title: 'Target Khatam Syawal 1447H',
        durationText: '60 Hari',
        finishedDate: '27 Mei 2026',
        totalMinutes: 32,
      ),
      const CompletedPlanRecord(
        title: 'Tilawah Harian Juz Amma',
        durationText: '14 Hari',
        finishedDate: '15 Jul 2026',
        totalMinutes: 12,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AnalyticsHeroCard(
          dateRange: 'Maret - September 2026',
          primaryValue: '72.0',
          primaryUnit: 'Jam',
          subtitle: 'Akumulasi waktu tilawah di Qurafy',
          metrics: [
            AnalyticsMetricItem(label: 'Khatam Selesai', value: '3 Kali'),
            AnalyticsMetricItem(label: 'Total Halaman', value: '1.812 Hal'),
            AnalyticsMetricItem(label: 'Total Sesi', value: '148 Sesi'),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        AllTimeKhatamJourneyCard(
          totalKhatamCount: 3,
          activePlanDays: 104,
          completedPlans: completedPlans,
        ),
        const SizedBox(height: QurafySpacing.space3),
        const ReadingSpeedInsightCard(
          averageMinutesPerPage: 3.6,
          primeTimeWindow: 'Ba\'da Subuh',
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, dynamic colors, dynamic typography) {
    return Text(
      title,
      style: typography.caption.copyWith(
        color: colors.faint,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.8,
      ),
    );
  }
}
