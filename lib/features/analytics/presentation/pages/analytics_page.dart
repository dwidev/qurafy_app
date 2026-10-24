import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/date_period_tabs.dart';
import '../../../../core/widgets/period_navigator_header.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../subscription/presentation/cubit/entitlement_state.dart';
import '../../domain/entities/analytics_data.dart';
import '../../domain/entities/analytics_period.dart';
import '../../domain/entities/analytics_duration.dart';
import '../../domain/entities/monthly_overview.dart';
import '../bloc/analytics_bloc.dart';
import '../bloc/analytics_dummy_data.dart';
import '../bloc/analytics_event.dart';
import '../bloc/analytics_state.dart';
import '../bloc/analytics_ui_mapper.dart';
import '../bloc/yearly_analytics_bloc.dart';
import '../bloc/yearly_analytics_event.dart';
import '../bloc/yearly_analytics_state.dart';
import '../utils/period_labels.dart';
import '../widgets/all_time_khatam_journey_card.dart';
import '../widgets/analytics_empty_state.dart';
import '../widgets/analytics_hero_card.dart';
import '../widgets/analytics_paywall_overlay.dart';
import '../widgets/analytics_skeleton.dart';
import '../widgets/day_activity_sheet.dart';
import '../widgets/monthly_breakdown_card.dart';
import '../widgets/monthly_comparison_card.dart';
import '../widgets/monthly_progress_card.dart';
import '../widgets/qurafy_consistency_calendar.dart';
import '../widgets/reading_bar_chart.dart';
import '../widgets/reading_history_tile.dart';
import '../widgets/streak_card.dart';
import '../widgets/time_distribution_card.dart';
import '../widgets/weekly_comparison_card.dart';
import '../widgets/yearly_month_grid.dart';

class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Analytics historis adalah fitur Pro. Jangan dispatch di sini: provider
    // lazy akan menjalankan `create` saat pertama dibaca, dan halaman Free
    // tidak pernah membaca state tersebut — memuat di muka berarti menembak
    // `GET /analytics` sia-sia (ditolak `422 ANALYTICS_PRO_REQUIRED`).
    // Pemuatan dijalankan dari _AnalyticsView hanya saat pengguna berhak.
    return BlocProvider(
      create: (context) => getIt<AnalyticsBloc>(),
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
  DatePeriod _selectedPeriod = DatePeriod.week;
  int _selectedYear = DateTime.now().year;
  int _weekOffset = 0;
  int _selectedMonth = DateTime.now().month;
  int _monthYear = DateTime.now().year;
  late final YearlyAnalyticsBloc _yearlyBloc;

  /// Sekali saja: hindari dispatch berulang tiap kali entitlement berubah.
  bool _didRequestLoad = false;

  @override
  void initState() {
    super.initState();
    _yearlyBloc = getIt<YearlyAnalyticsBloc>();
  }

  bool _hasHistoricalAccess(BuildContext context) {
    return context.read<EntitlementCubit>().state.hasFeature(
      FeatureKeys.analyticsHistory,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Muat data historis hanya untuk pengguna Pro. Free tidak menembak apa pun
    // (`422 ANALYTICS_PRO_REQUIRED` hanya membuang request).
    if (!_didRequestLoad && _hasHistoricalAccess(context)) {
      _didRequestLoad = true;
      // Muatan pertama harus sudah membawa `period`, sama seperti saat
      // berpindah tab. Tanpa ini, kartu distribusi waktu di pembukaan awal
      // memakai angka sepanjang masa padahal tab aktifnya "Mingguan".
      context.read<AnalyticsBloc>().add(LoadAnalyticsEvent(period: _apiPeriod));
    }
  }

  @override
  void dispose() {
    _yearlyBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final pageBg = colors.paper;

    final entitlementState = context.watch<EntitlementCubit>().state;
    final isPro = entitlementState.hasFeature(FeatureKeys.analyticsHistory);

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
                        _buildPeriodSelector(canLoadHistorical: false),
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
                              _buildPeriodSelector(canLoadHistorical: true),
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
                            data.summary.totalReading.seconds == 0 &&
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
                                _buildPeriodSelector(canLoadHistorical: true),
                                const SizedBox(height: QurafySpacing.space3),
                                if (isEmptyData)
                                  const AnalyticsEmptyState()
                                else
                                  Builder(
                                    builder: (context) {
                                      switch (_selectedPeriod) {
                                        case DatePeriod.week:
                                          return _buildWeeklyView(
                                            data,
                                            colors,
                                            typography,
                                          );
                                        case DatePeriod.month:
                                          return _buildMonthlyView(
                                            data,
                                            colors,
                                            typography,
                                          );
                                        case DatePeriod.yearly:
                                          return _buildYearlyView(
                                            context,
                                            data,
                                          );
                                        case DatePeriod.allTime:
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

  /// [canLoadHistorical] = pengguna berhak atas analytics historis (Pro).
  ///
  /// Free tidak boleh menembak `GET /analytics/yearly`: request itu akan
  /// ditolak server (`422 ANALYTICS_PRO_REQUIRED`) dan sia-sia. Tab tetap
  /// tampil agar paywall overlay tetap punya konteks, tetapi tidak memuat apa pun.
  Widget _buildPeriodSelector({required bool canLoadHistorical}) {
    return DatePeriodTabs(
      selectedPeriod: _selectedPeriod,
      onPeriodChanged: (period) {
        if (canLoadHistorical &&
            period == DatePeriod.yearly &&
            _yearlyBloc.state is YearlyAnalyticsInitial) {
          _yearlyBloc.add(LoadYearlyAnalyticsEvent(year: _selectedYear));
        }
        setState(() => _selectedPeriod = period);

        // `period` membatasi rentang hitung speedInsight, jadi berpindah tab
        // berarti angkanya berubah. Tanpa memuat ulang di sini, parameter baru
        // hanya ikut saat kebetulan ada request lain — kartu distribusi waktu
        // akan tetap menampilkan angka dari tab sebelumnya.
        //
        // `_apiPeriod` dibaca setelah `setState`, sehingga nilainya sudah
        // mengikuti tab yang baru dipilih.
        if (canLoadHistorical) {
          context.read<AnalyticsBloc>().add(
            LoadAnalyticsEvent(
              weekOffset: _selectedPeriod == DatePeriod.week
                  ? _weekOffset
                  : null,
              month: _selectedPeriod == DatePeriod.month
                  ? _selectedMonth
                  : null,
              year: _selectedPeriod == DatePeriod.month ? _monthYear : null,
              period: _apiPeriod,
            ),
          );
        }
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
    final weeklyGroupMinutes = AnalyticsUiMapper.mapWeeklyGroupMinutes(data);
    final comparisons = AnalyticsUiMapper.mapWeeklyComparison(data);
    final historyItems = AnalyticsUiMapper.mapRecentSessions(data);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Builder(
          builder: (ctx) {
            final weekStart = startOfWeek(DateTime.now())
                .subtract(Duration(days: _weekOffset * 7));
            // `_weekOffset` adalah offset **kumulatif**: setiap tap cepat harus
            // bergeser satu minggu lagi (bukan memakai nilai snapshot). Maka
            // callback tap & request membaca `_weekOffset` **saat dieksekusi** —
            // tap memutasi offset, request (setelah debounce) mengirim offset
            // final yang sudah terakumulasi.
            return PeriodNavigatorHeader(
              label: weekRangeLabel(weekStart),
              onPreviousTap: () => _applyWeek(_weekOffset + 1),
              onPrevious: () => _requestWeek(ctx, _weekOffset),
              onNextTap: () => _applyWeek(_weekOffset - 1),
              onNext: () => _requestWeek(ctx, _weekOffset),
              isNextDisabled: _weekOffset <= 0,
            );
          },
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
          groupMinutes: weeklyGroupMinutes,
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
          ..._buildHistorySection(historyItems, colors, typography),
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
    final historyItems = AnalyticsUiMapper.mapRecentSessions(data);

    final monthlyOverview = data.monthlyOverview;
    final daysInMonth = monthlyOverview.calendar.length;
    final activeDaysCount = monthlyOverview.calendar
        .where((d) => d.status == 'completed')
        .length;

    // Nilai bulan/tahun prev & next dihitung **sekali** di sini (snapshot dari
    // state saat build). Kedua callback — tap segera & request setelah debounce —
    // wajib memakai nilai yang sama. Jika dihitung ulang di dalam `onPrevious`/
    // `onNext`, nilainya akan salah karena `_applyMonth` sudah memutasi state
    // lebih dulu (double-decrement / double-increment).
    final prevMonth = _selectedMonth == 1 ? 12 : _selectedMonth - 1;
    final prevYear = _selectedMonth == 1 ? _monthYear - 1 : _monthYear;
    final nextMonth = _selectedMonth == 12 ? 1 : _selectedMonth + 1;
    final nextYear = _selectedMonth == 12 ? _monthYear + 1 : _monthYear;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PeriodNavigatorHeader(
          label: monthYearLabel(_selectedMonth, _monthYear),
          onPreviousTap: () => _applyMonth(prevMonth, prevYear),
          onPrevious: () => _requestMonth(context, prevMonth, prevYear),
          onNextTap: () => _applyMonth(nextMonth, nextYear),
          onNext: () => _requestMonth(context, nextMonth, nextYear),
          isNextDisabled:
              _monthYear == DateTime.now().year &&
              _selectedMonth >= DateTime.now().month,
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
                  duration: AnalyticsDuration.zero,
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
        if (historyItems.isNotEmpty) ...[
          const SizedBox(height: QurafySpacing.space4),
          ..._buildHistorySection(historyItems, colors, typography),
        ],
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

  // --- 4. TAHUN INI VIEW ---
  Widget _buildYearlyView(BuildContext context, AnalyticsData data) {
    final currentYear = DateTime.now().year;

    return BlocProvider.value(
      value: _yearlyBloc,
      child: BlocBuilder<YearlyAnalyticsBloc, YearlyAnalyticsState>(
        builder: (context, state) {
          if (state is YearlyAnalyticsLoading ||
              state is YearlyAnalyticsInitial) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
                vertical: QurafySpacing.space2,
              ),
              child: const AnalyticsSkeleton(),
            );
          }

          if (state is YearlyAnalyticsFailure) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(QurafySpacing.space6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.alertCircle,
                      size: 40,
                      color: context.colors.faint,
                    ),
                    const SizedBox(height: QurafySpacing.space3),
                    Text(
                      'Gagal Memuat Statistik Tahunan',
                      style: context.typography.heading.copyWith(
                        fontWeight: FontWeight.bold,
                        color: context.colors.ink,
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space1),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: context.typography.caption.copyWith(
                        color: context.colors.muted,
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space4),
                    QfButton(
                      label: 'Coba Lagi',
                      onPressed: () {
                        context.read<YearlyAnalyticsBloc>().add(
                          LoadYearlyAnalyticsEvent(year: _selectedYear),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is YearlyAnalyticsLoaded) {
            final yearly = state.data;
            final hero = AnalyticsUiMapper.mapYearlyHero(yearly);

            // Sama seperti navigasi bulan: hitung tahun target sekali saja agar
            // callback request (setelah debounce) tidak double-decrement/
            // double-increment setelah `_applyYear` memutasi `_selectedYear`.
            final prevYearValue = _selectedYear - 1;
            final nextYearValue = _selectedYear + 1;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PeriodNavigatorHeader(
                  label: 'Tahun $_selectedYear',
                  onPreviousTap: _selectedYear > 2000
                      ? () => _applyYear(prevYearValue)
                      : null,
                  onPrevious: _selectedYear > 2000
                      ? () => _requestYear(prevYearValue)
                      : null,
                  onNextTap: () => _applyYear(nextYearValue),
                  onNext: () => _requestYear(nextYearValue),
                  isNextDisabled: _selectedYear >= currentYear,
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
                YearlyMonthGrid(
                  months: yearly.months,
                  onMonthTap: (month) {
                    context.read<AnalyticsBloc>().add(
                      LoadAnalyticsEvent(
                        month: month.monthNumber,
                        year: _selectedYear,
                      ),
                    );
                    setState(() {
                      _selectedMonth = month.monthNumber;
                      _monthYear = _selectedYear;
                      _selectedPeriod = DatePeriod.month;
                    });
                  },
                ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  // ── Navigasi periode ─────────────────────────────────────────────────────
  // Debounce kini ditangani oleh [PeriodNavigatorHeader] (widget global). Di
  // sini hanya dua pasang fungsi: `_apply*` (geser label seketika) dan
  // `_request*` (panggil API — dipanggil widget setelah debounce berhenti).

  void _applyYear(int year) => setState(() => _selectedYear = year);
  void _requestYear(int year) =>
      _yearlyBloc.add(LoadYearlyAnalyticsEvent(year: year));

  /// Tab periode UI → rentang hitung `speedInsight` di API (contract §8.1).
  ///
  /// Backend memakai `period` untuk membatasi distribusi waktu dan kecepatan
  /// bacaan ke rentang yang sedang dilihat. Tanpa pemetaan ini, membuka tab
  /// "Mingguan" tetap menampilkan angka sepanjang masa.
  ///
  /// `DatePeriod.allTime` sengaja dipetakan ke [AnalyticsPeriod.all] — eksplisit
  /// "sepanjang waktu", bukan membiarkan parameter kosong, supaya niat tab-nya
  /// benar-benar tersampaikan ke server.
  AnalyticsPeriod get _apiPeriod => switch (_selectedPeriod) {
    DatePeriod.week => AnalyticsPeriod.week,
    DatePeriod.month => AnalyticsPeriod.month,
    DatePeriod.yearly => AnalyticsPeriod.year,
    DatePeriod.allTime => AnalyticsPeriod.all,
  };

  void _applyWeek(int weekOffset) => setState(() => _weekOffset = weekOffset);
  void _requestWeek(BuildContext context, int weekOffset) {
    if (weekOffset < 0) return;
    context.read<AnalyticsBloc>().add(
      LoadAnalyticsEvent(weekOffset: weekOffset, period: _apiPeriod),
    );
  }

  void _applyMonth(int month, int year) {
    setState(() {
      _selectedMonth = month;
      _monthYear = year;
    });
  }

  void _requestMonth(BuildContext context, int month, int year) {
    context.read<AnalyticsBloc>().add(
      LoadAnalyticsEvent(month: month, year: year, period: _apiPeriod),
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

  /// Section "Riwayat Sesi": header dengan ringkasan jumlah pribadi/grup, lalu
  /// daftar kartu. Dipakai tab Mingguan & Bulanan.
  List<Widget> _buildHistorySection(
    List<ReadingHistoryItem> items,
    dynamic colors,
    dynamic typography,
  ) {
    final groupCount = items.where((i) => i.isGroup).length;
    final personalCount = items.length - groupCount;

    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildSectionTitle('RIWAYAT SESI', colors, typography),
          if (groupCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              ),
              child: Text(
                '$personalCount Pribadi · $groupCount Grup',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: QurafySpacing.space2),
      ...items.map(
        (item) => Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: ReadingHistoryTile(item: item),
        ),
      ),
    ];
  }
}
