import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_paywall_bottom_sheet.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../subscription/presentation/cubit/entitlement_state.dart';
import '../../domain/entities/analytics_data.dart';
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
import '../widgets/monthly_breakdown_card.dart';
import '../widgets/period_navigator_header.dart';
import '../widgets/qurafy_consistency_calendar.dart';
import '../widgets/reading_bar_chart.dart';
import '../widgets/reading_history_tile.dart';
import '../widgets/reading_speed_insight_card.dart';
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

    final entitlementState = context.watch<EntitlementCubit>().state;
    final isPro = entitlementState is EntitlementLoaded
        ? entitlementState.entitlement.hasFeature(FeatureKeys.analyticsHistory)
        : entitlementState is EntitlementError
        ? entitlementState.fallback.hasFeature(FeatureKeys.analyticsHistory)
        : false;

    return BlocListener<AnalyticsBloc, AnalyticsState>(
      listenWhen: (previous, current) =>
          current is AnalyticsFailure && current.proRequired,
      listener: (context, state) {
        // Entitlement client basi: server menolak dengan 422
        // ANALYTICS_PRO_REQUIRED. Sinkronkan entitlement lalu tawarkan Pro.
        context.read<EntitlementCubit>().refresh();
        QfPaywallBottomSheet.show(
          context: context,
          featureName: 'Statistik Lengkap',
          description: 'Riwayat dan analisis tilawah tersedia di Qurafy Pro.',
        );
      },
      child: Stack(
        children: [
          Scaffold(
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
              child: !isPro
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: QurafySpacing.space4,
                        vertical: QurafySpacing.space2,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnalyticsPeriodTabs(
                            selectedPeriod: _selectedPeriod,
                            onPeriodChanged: (period) {
                              setState(() => _selectedPeriod = period);
                            },
                          ),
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
                                AnalyticsPeriodTabs(
                                  selectedPeriod: _selectedPeriod,
                                  onPeriodChanged: (period) {
                                    setState(() => _selectedPeriod = period);
                                  },
                                ),
                                const SizedBox(height: QurafySpacing.space4),
                                const AnalyticsSkeleton(),
                              ],
                            ),
                          );
                        }

                        if (state is AnalyticsFailure) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(
                                QurafySpacing.space6,
                              ),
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
                                  AnalyticsPeriodTabs(
                                    selectedPeriod: _selectedPeriod,
                                    onPeriodChanged: (period) {
                                      setState(() => _selectedPeriod = period);
                                    },
                                  ),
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
      ),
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
        ReadingBarChart(points: weeklyPoints),
        const SizedBox(height: QurafySpacing.space3),
        WeeklyComparisonCard(comparisons: comparisons),
        const SizedBox(height: QurafySpacing.space3),
        ReadingSpeedInsightCard(
          averageMinutesPerPage: data.speedInsight.averageMinutesPerPage,
          primeTimeWindow: data.speedInsight.primeTimeWindow,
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
        QurafyConsistencyCalendar(
          monthTitle: 'Kalender Konsistensi',
          streakDays: activeDaysCount,
          targetDays: daysInMonth,
          weeks: calendarWeeks,
        ),
        const SizedBox(height: QurafySpacing.space3),
        MonthlyBreakdownCard(
          monthTitle: 'Rincian Per Minggu',
          fullPeriodRange: hero.dateRange,
          weeks: monthlyWeeks,
        ),
        const SizedBox(height: QurafySpacing.space3),
        ReadingSpeedInsightCard(
          averageMinutesPerPage: data.speedInsight.averageMinutesPerPage,
          primeTimeWindow: data.speedInsight.primeTimeWindow,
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
        ReadingSpeedInsightCard(
          averageMinutesPerPage: data.speedInsight.averageMinutesPerPage,
          primeTimeWindow: data.speedInsight.primeTimeWindow,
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
