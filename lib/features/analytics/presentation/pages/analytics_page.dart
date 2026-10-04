import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../subscription/presentation/cubit/entitlement_state.dart';
import '../../domain/entities/analytics_data.dart';
import '../../domain/entities/monthly_overview.dart';
import '../bloc/analytics_bloc.dart';
import '../bloc/analytics_dummy_data.dart';
import '../bloc/analytics_event.dart';
import '../bloc/analytics_state.dart';
import '../bloc/analytics_ui_mapper.dart';
import '../widgets/all_time_khatam_journey_card.dart';
import '../widgets/analytics_empty_state.dart';
import '../widgets/analytics_hero_card.dart';
import '../widgets/analytics_paywall_overlay.dart';
import '../widgets/analytics_period_tabs.dart';
import '../widgets/analytics_skeleton.dart';
import '../widgets/day_activity_sheet.dart';
import '../widgets/monthly_breakdown_card.dart';
import '../widgets/monthly_comparison_card.dart';
import '../widgets/monthly_progress_card.dart';
import '../widgets/period_navigator_header.dart';
import '../widgets/qurafy_consistency_calendar.dart';
import '../widgets/reading_bar_chart.dart';
import '../widgets/reading_history_tile.dart';
import '../widgets/streak_card.dart';
import '../widgets/time_distribution_card.dart';
import '../widgets/weekly_comparison_card.dart';

class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          getIt<AnalyticsBloc>()..add(const LoadAnalyticsEvent()),
      child: const _AnalyticsView(),
    );
  }
}

class _AnalyticsView extends StatefulWidget {
  const _AnalyticsView();

  @override
  State<_AnalyticsView> createState() => _AnalyticsViewState();
}

class _AnalyticsViewState extends State<_AnalyticsView> {
  AnalyticsPeriod _selectedPeriod = AnalyticsPeriod.week;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;
    final pageBg = isDark ? colors.paper : const Color(0xFFFAFAFA);

    final entitlementState = context.watch<EntitlementCubit>().state;
    final isPro = entitlementState is EntitlementLoaded
        ? entitlementState.entitlement.hasFeature(FeatureKeys.analyticsHistory)
        : entitlementState is EntitlementError
        ? entitlementState.fallback.hasFeature(FeatureKeys.analyticsHistory)
        : false;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: pageBg,
          appBar: AppBar(
            backgroundColor: pageBg,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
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
            child: !isPro
                ? SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space4,
                      vertical: QurafySpacing.space2,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildPeriodSelector(),
                        const SizedBox(height: QurafySpacing.space3),
                        _buildWeeklyView(
                          AnalyticsDummyData.sample,
                          colors,
                          typography,
                        ),
                        const SizedBox(height: QurafySpacing.space6),
                      ],
                    ),
                  )
                : BlocBuilder<AnalyticsBloc, AnalyticsState>(
                    builder: (context, state) {
                      if (state is AnalyticsLoading ||
                          state is AnalyticsInitial) {
                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: QurafySpacing.space4,
                            vertical: QurafySpacing.space2,
                          ),
                          child: Column(
                            children: [
                              _buildPeriodSelector(),
                              const SizedBox(height: QurafySpacing.space4),
                              const AnalyticsSkeleton(),
                            ],
                          ),
                        );
                      }

                      if (state is AnalyticsFailure) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(QurafySpacing.space6),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  LucideIcons.alertCircle,
                                  size: 40,
                                  color: colors.faint,
                                ),
                                const SizedBox(height: QurafySpacing.space3),
                                Text(
                                  'Gagal Memuat Statistik',
                                  style: typography.heading.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colors.ink,
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space1),
                                Text(
                                  state.message,
                                  textAlign: TextAlign.center,
                                  style: typography.caption.copyWith(
                                    color: colors.muted,
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space4),
                                QfButton(
                                  label: 'Coba Lagi',
                                  onPressed: () {
                                    context.read<AnalyticsBloc>().add(
                                      const LoadAnalyticsEvent(),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      if (state is AnalyticsLoaded) {
                        final data = state.data;
                        final isEmptyData =
                            data.summary.totalReadingSeconds == 0 &&
                            data.summary.totalPagesRead == 0 &&
                            data.recentSessions.isEmpty;

                        return RefreshIndicator(
                          onRefresh: () async {
                            context.read<AnalyticsBloc>().add(
                              const LoadAnalyticsEvent(),
                            );
                          },
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: QurafySpacing.space4,
                              vertical: QurafySpacing.space2,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildPeriodSelector(),
                                const SizedBox(height: QurafySpacing.space3),
                                if (isEmptyData)
                                  const AnalyticsEmptyState()
                                else
                                  Builder(
                                    builder: (context) {
                                      switch (_selectedPeriod) {
                                        case AnalyticsPeriod.week:
                                          return _buildWeeklyView(
                                            data,
                                            colors,
                                            typography,
                                          );
                                        case AnalyticsPeriod.month:
                                          return _buildMonthlyView(
                                            data,
                                            colors,
                                            typography,
                                          );
                                        case AnalyticsPeriod.allTime:
                                          return _buildAllTimeView(
                                            data,
                                            colors,
                                            typography,
                                          );
                                      }
                                    },
                                  ),
                                const SizedBox(height: QurafySpacing.space6),
                              ],
                            ),
                          ),
                        );
                      }

                      return const SizedBox.shrink();
                    },
                  ),
          ),
        ),
        // Overlay full-screen (nutupi AppBar juga) untuk Free tier
        if (!isPro) const AnalyticsPaywallOverlay(),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    return AnalyticsPeriodTabs(
      selectedPeriod: _selectedPeriod,
      onPeriodChanged: (period) {
        setState(() => _selectedPeriod = period);
      },
    );
  }

  // --- 1. MINGGU INI VIEW ---
  Widget _buildWeeklyView(
    AnalyticsData data,
    dynamic colors,
    dynamic typography,
  ) {
    final hero = AnalyticsUiMapper.mapWeeklyHero(data);
    final weeklyPoints = AnalyticsUiMapper.mapWeeklyChart(data);
    final comparisons = AnalyticsUiMapper.mapWeeklyComparison(data);
    final historyItems = AnalyticsUiMapper.mapRecentSessions(data);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PeriodNavigatorHeader(
          label: hero.dateRange,
          onPrevious: () {},
          onNext: () {},
          isNextDisabled: true,
        ),
        AnalyticsHeroCard(
          dateRange: hero.dateRange,
          primaryValue: hero.primaryValue,
          primaryUnit: hero.primaryUnit,
          subtitle: hero.subtitle,
          percentageDeltaText: hero.percentageDeltaText,
          isPositiveDelta: hero.isPositiveDelta,
          metrics: hero.metrics,
        ),
        const SizedBox(height: QurafySpacing.space3),
        StreakCard(
          currentStreak: data.summary.currentStreak,
          longestStreak: data.summary.longestStreak,
        ),
        const SizedBox(height: QurafySpacing.space3),
        ReadingBarChart(
          points: weeklyPoints,
          targetMinutes: data.weeklyOverview.dailyTargetMinutes,
        ),
        const SizedBox(height: QurafySpacing.space3),
        WeeklyComparisonCard(comparisons: comparisons),
        const SizedBox(height: QurafySpacing.space3),
        TimeDistributionCard(
          averageMinutesPerPage: data.speedInsight.averageMinutesPerPage,
          primeTimeWindow: data.speedInsight.primeTimeWindow,
          timeDistribution: data.speedInsight.timeDistribution,
        ),
        if (historyItems.isNotEmpty) ...[
          const SizedBox(height: QurafySpacing.space4),
          _buildSectionTitle('RIWAYAT SESI', colors, typography),
          const SizedBox(height: QurafySpacing.space2),
          ...historyItems.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: ReadingHistoryTile(item: item),
            ),
          ),
        ],
      ],
    );
  }

  // --- 2. BULAN INI VIEW ---
  Widget _buildMonthlyView(
    AnalyticsData data,
    dynamic colors,
    dynamic typography,
  ) {
    final hero = AnalyticsUiMapper.mapMonthlyHero(data);
    final calendarWeeks = AnalyticsUiMapper.mapConsistencyCalendar(data);
    final monthlyWeeks = AnalyticsUiMapper.mapMonthlyBreakdown(data);
    final monthlyComparisons = AnalyticsUiMapper.mapMonthlyComparison(data);

    final monthlyOverview = data.monthlyOverview;
    final daysInMonth = monthlyOverview.calendar.length;
    final activeDaysCount = monthlyOverview.calendar
        .where((d) => d.status == 'completed')
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PeriodNavigatorHeader(
          label: '${monthlyOverview.month} ${monthlyOverview.year}',
          onPrevious: () {},
          onNext: () {},
          isNextDisabled: true,
        ),
        AnalyticsHeroCard(
          dateRange: hero.dateRange,
          primaryValue: hero.primaryValue,
          primaryUnit: hero.primaryUnit,
          subtitle: hero.subtitle,
          percentageDeltaText: hero.percentageDeltaText,
          isPositiveDelta: hero.isPositiveDelta,
          metrics: hero.metrics,
        ),
        const SizedBox(height: QurafySpacing.space3),
        StreakCard(
          currentStreak: data.summary.currentStreak,
          longestStreak: data.summary.longestStreak,
        ),
        const SizedBox(height: QurafySpacing.space3),
        QurafyConsistencyCalendar(
          monthTitle: 'Kalender Konsistensi',
          streakDays: activeDaysCount,
          targetDays: daysInMonth,
          weeks: calendarWeeks,
          onDayTapped: (date) {
            DayActivitySheet.show(
              context,
              date: date,
              calendarDay: monthlyOverview.calendar.firstWhere(
                (d) => d.date.day == date.day && d.date.month == date.month,
                orElse: () => MonthlyCalendarDayItem(
                  date: date,
                  dayNumber: date.day,
                  status: 'upcoming',
                  durationMinutes: 0,
                  pagesRead: 0,
                ),
              ),
              sessions: data.recentSessions
                  .where(
                    (s) =>
                        s.startedAt.day == date.day &&
                        s.startedAt.month == date.month &&
                        s.startedAt.year == date.year,
                  )
                  .toList(),
            );
          },
        ),
        const SizedBox(height: QurafySpacing.space3),
        MonthlyProgressCard(
          completionPercentage: monthlyOverview.completionPercentage,
          totalPagesRead: monthlyOverview.totalPagesRead,
        ),
        const SizedBox(height: QurafySpacing.space3),
        MonthlyBreakdownCard(
          monthTitle: 'Rincian Per Minggu',
          fullPeriodRange: hero.dateRange,
          weeks: monthlyWeeks,
        ),
        const SizedBox(height: QurafySpacing.space3),
        MonthlyComparisonCard(comparisons: monthlyComparisons),
        const SizedBox(height: QurafySpacing.space3),
        TimeDistributionCard(
          averageMinutesPerPage: data.speedInsight.averageMinutesPerPage,
          primeTimeWindow: data.speedInsight.primeTimeWindow,
          timeDistribution: data.speedInsight.timeDistribution,
        ),
      ],
    );
  }

  // --- 3. SEPANJANG WAKTU VIEW ---
  Widget _buildAllTimeView(
    AnalyticsData data,
    dynamic colors,
    dynamic typography,
  ) {
    final hero = AnalyticsUiMapper.mapAllTimeHero(data);
    final completedPlans = AnalyticsUiMapper.mapCompletedPlans(data);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnalyticsHeroCard(
          dateRange: hero.dateRange,
          primaryValue: hero.primaryValue,
          primaryUnit: hero.primaryUnit,
          subtitle: hero.subtitle,
          metrics: hero.metrics,
        ),
        const SizedBox(height: QurafySpacing.space3),
        AllTimeKhatamJourneyCard(
          totalKhatamCount: data.summary.totalKhatamCompleted,
          activePlanDays: data.summary.totalActiveDays,
          totalVersesRead: data.summary.totalVersesRead,
          completedPlans: completedPlans,
        ),
        const SizedBox(height: QurafySpacing.space3),
        StreakCard(
          currentStreak: data.summary.currentStreak,
          longestStreak: data.summary.longestStreak,
        ),
        const SizedBox(height: QurafySpacing.space3),
        TimeDistributionCard(
          averageMinutesPerPage: data.speedInsight.averageMinutesPerPage,
          primeTimeWindow: data.speedInsight.primeTimeWindow,
          timeDistribution: data.speedInsight.timeDistribution,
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
