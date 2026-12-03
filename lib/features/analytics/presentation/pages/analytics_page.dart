import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/date_period_tabs.dart';
import '../../../../core/widgets/period_navigator_header.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../subscription/presentation/cubit/entitlement_state.dart';
import '../../domain/entities/analytics_data.dart';
import '../../domain/entities/analytics_period.dart';
import '../../domain/entities/analytics_duration.dart';
import '../../domain/entities/monthly_overview.dart';
import '../../domain/entities/weekly_overview.dart';
import '../bloc/analytics_bloc.dart';
import '../bloc/analytics_dummy_data.dart';
import '../bloc/analytics_event.dart';
import '../bloc/analytics_state.dart';
import '../bloc/analytics_ui_mapper.dart';
import '../utils/period_labels.dart';
import '../widgets/all_time_khatam_journey_card.dart';
import '../widgets/analytics_empty_state.dart';
import '../widgets/analytics_hero_card.dart';
import '../widgets/analytics_paywall_overlay.dart';
import '../widgets/analytics_skeleton.dart';
import '../widgets/daily_reading_detail_card.dart';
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

  /// Indeks batang grafik mingguan yang sedang dipilih (diketuk pengguna).
  ///
  /// `null` = tak ada yang dipilih, sehingga kartu rincian harian tidak
  /// dirender. Disimpan di sini (bukan di dalam chart) supaya kartu rincian
  /// bisa diletakkan **di bawah** grafik sebagai bagian dari alur halaman.
  int? _selectedBarIndex;

  /// Sekali saja: hindari dispatch berulang tiap kali entitlement berubah.
  bool _didRequestLoad = false;

  @override
  void initState() {
    super.initState();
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
              l10n.analyticsPageTitle,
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
                          AnalyticsDummyData.sample(context.l10n),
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
                                  l10n.analyticsLoadFailedTitle,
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
                                  label: l10n.commonRetry,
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
                              RefreshAnalyticsEvent(
                                weekOffset: _selectedPeriod == DatePeriod.week
                                    ? _weekOffset
                                    : null,
                                month: _selectedPeriod == DatePeriod.month
                                    ? _selectedMonth
                                    : null,
                                year: switch (_selectedPeriod) {
                                  DatePeriod.month => _monthYear,
                                  DatePeriod.yearly => _selectedYear,
                                  _ => null,
                                },
                                period: _apiPeriod,
                              ),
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
                                          return _buildWeeklyView(data);
                                        case DatePeriod.month:
                                          return _buildMonthlyView(data);
                                        case DatePeriod.yearly:
                                          return _buildYearlyView(
                                            context,
                                            data,
                                          );
                                        case DatePeriod.allTime:
                                          return _buildAllTimeView(data);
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
        setState(() {
          _selectedPeriod = period;
          // Rincian hari terpilih hanya bermakna pada grafik mingguan. Pindah
          // tab membuat grafiknya berganti, jadi pilihan lama harus dilepas —
          // kalau tidak, rincian "hari ini" bisa menggantung di tab Bulanan.
          _selectedBarIndex = null;
        });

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
              year: switch (_selectedPeriod) {
                DatePeriod.month => _monthYear,
                DatePeriod.yearly => _selectedYear,
                _ => null,
              },
              period: _apiPeriod,
            ),
          );
        }
      },
    );
  }

  /// Indeks batang terpilih yang masih menunjuk hari yang ada pada data
  /// **sekarang**.
  ///
  /// Indeks disimpan di state halaman, sedangkan jumlah batang bisa berubah
  /// ketika pekan berganti. Tanpa pemeriksaan ini, pilihan lama bisa menunjuk
  /// di luar jangkauan dan rincian menampilkan hari yang salah — atau melempar.
  int? _validBarIndex(AnalyticsData data) {
    final count = data.weekly?.bars.length ?? 0;
    final index = _selectedBarIndex;
    if (index == null || index < 0 || index >= count) return null;
    return index;
  }

  /// Kartu rincian untuk batang ke-[index].
  ///
  /// Angka diambil langsung dari [WeeklyBarItem] (bukan dari grafik), supaya
  /// menit pribadi dan grup di sini persis sama dengan yang dikirim server.
  Widget _buildSelectedDayDetail(AnalyticsData data, int index) {
    final bars = data.weekly?.bars ?? const <WeeklyBarItem>[];
    if (index < 0 || index >= bars.length) return const SizedBox.shrink();
    final bar = bars[index];

    return DailyReadingDetailCard(
      date: bar.date,
      personalMinutes: bar.duration.minutes,
      groupMinutes: bar.groupDuration.minutes,
      personalPages: bar.pagesRead,
      groupPages: bar.groupPagesRead,
      targetMinutes: data.weekly?.dailyTargetMinutes ?? 0,
      isTargetMet: bar.isTargetMet,
      isToday: bar.isToday,
    );
  }

  // --- 1. MINGGU INI VIEW ---
  Widget _buildWeeklyView(AnalyticsData data) {
    final l10n = context.l10n;
    final hero = AnalyticsUiMapper.mapWeeklyHero(data, l10n);
    final weeklyPoints = AnalyticsUiMapper.mapWeeklyChart(data, l10n);
    final weeklyGroupMinutes = AnalyticsUiMapper.mapWeeklyGroupMinutes(data);
    final comparisons = AnalyticsUiMapper.mapWeeklyComparison(data, l10n);
    final historyItems = AnalyticsUiMapper.mapRecentSessions(data, l10n);
    final metrics = AnalyticsUiMapper.mapWeeklyMetrics(data, l10n);
    final weekly = data.weekly;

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
              label: weekRangeLabel(weekStart, l10n.localeName),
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
          metrics: metrics,
        ),
        const SizedBox(height: QurafySpacing.space5),
        StreakCard(
          currentStreak: data.summary.currentStreak,
          longestStreak: data.summary.longestStreak,
        ),
        const SizedBox(height: QurafySpacing.space5),
        ReadingBarChart(
          points: weeklyPoints,
          targetMinutes: data.dailyTargetMinutes ?? 0,
          groupMinutes: weeklyGroupMinutes,
          // Batang bisa diketuk untuk membuka rincian hari itu. Pilihan
          // dipertahankan hanya selama indeksnya masih valid — setelah pindah
          // pekan, jumlah batang bisa berubah dan indeks lama menunjuk hari
          // yang salah.
          selectedIndex: _validBarIndex(data),
          onBarTap: (i) => setState(() {
            // Ketuk batang yang sama sekali lagi untuk menutup rincian.
            // Dibandingkan dengan `_selectedBarIndex` langsung — bukan hasil
            // `_validBarIndex`, yang sudah membaca state lama dan bisa
            // mengembalikan `null` ketika data belum cocok.
            _selectedBarIndex = _selectedBarIndex == i ? null : i;
          }),
          // Rincian dirender **di dalam** kartu grafik (di bawah garis target),
          // bukan sebagai kartu terpisah di bawahnya — satu permukaan, satu
          // alur baca.
          detail: switch (_validBarIndex(data)) {
            final index? => _buildSelectedDayDetail(data, index),
            null => null,
          },
        ),
        // Hari yang benar-benar mencapai target, sebagai deret penanda. Angka
        // ini sudah dikirim server (`isTargetMet`) tapi sebelumnya terbuang.
        if (weekly != null && weekly.dailyTargetMinutes > 0) ...[
          const SizedBox(height: QurafySpacing.space3),
          _buildTargetMetRow(weekly),
        ],
        const SizedBox(height: QurafySpacing.space5),
        WeeklyComparisonCard(comparisons: comparisons),
        const SizedBox(height: QurafySpacing.space5),
        TimeDistributionCard(
          averageMinutesPerPage: data.speedInsight.averageMinutesPerPage,
          primeTimeWindow: data.speedInsight.primeTimeWindow,
          timeDistribution: data.speedInsight.timeDistribution,
        ),
        if (historyItems.isNotEmpty) ...[
          const SizedBox(height: QurafySpacing.space5),
          ..._buildHistorySection(historyItems),
        ],
      ],
    );
  }

  /// Deret penanda hari yang mencapai target harian.
  ///
  /// Server mengirim `isTargetMet` per hari, tetapi grafik hanya menggambar
  /// garis target — tidak terlihat hari mana yang benar-benar melewatinya.
  /// Baris ini menutup celah itu tanpa menambah kartu baru.
  Widget _buildTargetMetRow(WeeklyOverview weekly) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Row(
        children: [
          for (final bar in weekly.bars) ...[
            Expanded(
              child: Center(
                child: Icon(
                  bar.isTargetMet ? LucideIcons.check : LucideIcons.minus,
                  size: 12,
                  color: bar.isTargetMet ? colors.accent : colors.faint,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- 2. BULAN INI VIEW ---
  Widget _buildMonthlyView(AnalyticsData data) {
    final l10n = context.l10n;
    final hero = AnalyticsUiMapper.mapMonthlyHero(data, l10n);
    final calendarWeeks = AnalyticsUiMapper.mapConsistencyCalendar(data);
    final monthlyWeeks = AnalyticsUiMapper.mapMonthlyBreakdown(data, l10n);
    final monthlyComparisons = AnalyticsUiMapper.mapMonthlyComparison(
      data,
      l10n,
    );
    final historyItems = AnalyticsUiMapper.mapRecentSessions(data, l10n);
    final metrics = AnalyticsUiMapper.mapMonthlyMetrics(data, l10n);

    final monthly = data.monthly;
    final calendar = monthly?.calendar ?? const <MonthlyCalendarDayItem>[];
    final daysInMonth = calendar.length;

    final prevMonth = _selectedMonth == 1 ? 12 : _selectedMonth - 1;
    final prevYear = _selectedMonth == 1 ? _monthYear - 1 : _monthYear;
    final nextMonth = _selectedMonth == 12 ? 1 : _selectedMonth + 1;
    final nextYear = _selectedMonth == 12 ? _monthYear + 1 : _monthYear;

    final now = DateTime.now();
    final isCurrentMonth =
        _monthYear == now.year && _selectedMonth >= now.month;

    // Data server masih milik bulan lama → kalender sedang memuat bulan baru.
    final serverMonth = int.tryParse(monthly?.month ?? '') ?? _selectedMonth;
    final serverYear = monthly?.year ?? _monthYear;
    final isCalendarLoading =
        serverMonth != _selectedMonth || serverYear != _monthYear;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PeriodNavigatorHeader(
          label: monthYearLabel(_selectedMonth, _monthYear, l10n.localeName),
          previousTooltip: l10n.analyticsPreviousMonthTooltip,
          nextTooltip: l10n.analyticsNextMonthTooltip,
          isNextDisabled: isCurrentMonth,
          onPreviousTap: () => _applyMonth(prevMonth, prevYear),
          onPrevious: () => _requestMonth(context, prevMonth, prevYear),
          onNextTap: isCurrentMonth
              ? null
              : () => _applyMonth(nextMonth, nextYear),
          onNext: isCurrentMonth
              ? null
              : () => _requestMonth(context, nextMonth, nextYear),
        ),
        AnalyticsHeroCard(
          dateRange: hero.dateRange,
          primaryValue: hero.primaryValue,
          primaryUnit: hero.primaryUnit,
          subtitle: hero.subtitle,
          percentageDeltaText: hero.percentageDeltaText,
          isPositiveDelta: hero.isPositiveDelta,
          metrics: metrics,
        ),
        const SizedBox(height: QurafySpacing.space5),
        StreakCard(
          currentStreak: data.summary.currentStreak,
          longestStreak: data.summary.longestStreak,
        ),
        const SizedBox(height: QurafySpacing.space5),
        QurafyConsistencyCalendar(
          monthTitle: monthYearLabel(
            _selectedMonth,
            _monthYear,
            l10n.localeName,
          ),
          streakDays: monthly?.completionPercentage ?? 0,
          targetDays: daysInMonth,
          weeks: calendarWeeks,
          isLoading: isCalendarLoading,
          onDayTapped: (date) {
            DayActivitySheet.show(
              context,
              date: date,
              calendarDay: calendar.firstWhere(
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
        const SizedBox(height: QurafySpacing.space5),
        MonthlyProgressCard(
          completionPercentage: monthly?.completionPercentage ?? 0,
          totalPagesRead: monthly?.totalPagesRead ?? 0,
        ),
        const SizedBox(height: QurafySpacing.space5),
        MonthlyBreakdownCard(
          monthTitle: l10n.analyticsWeeklyBreakdownTitle,
          fullPeriodRange: hero.dateRange,
          weeks: monthlyWeeks,
        ),
        const SizedBox(height: QurafySpacing.space5),
        MonthlyComparisonCard(comparisons: monthlyComparisons),
        const SizedBox(height: QurafySpacing.space5),
        TimeDistributionCard(
          averageMinutesPerPage: data.speedInsight.averageMinutesPerPage,
          primeTimeWindow: data.speedInsight.primeTimeWindow,
          timeDistribution: data.speedInsight.timeDistribution,
        ),
        if (historyItems.isNotEmpty) ...[
          const SizedBox(height: QurafySpacing.space5),
          ..._buildHistorySection(historyItems),
        ],
      ],
    );
  }

  // --- 3. SEPANJANG WAKTU VIEW ---
  Widget _buildAllTimeView(AnalyticsData data) {
    final l10n = context.l10n;
    final hero = AnalyticsUiMapper.mapAllTimeHero(data, l10n);
    final completedPlans = AnalyticsUiMapper.mapCompletedPlans(data, l10n);
    final metrics = AnalyticsUiMapper.mapAllTimeMetrics(data, l10n);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnalyticsHeroCard(
          dateRange: hero.dateRange,
          primaryValue: hero.primaryValue,
          primaryUnit: hero.primaryUnit,
          subtitle: hero.subtitle,
          metrics: metrics,
        ),
        const SizedBox(height: QurafySpacing.space5),
        StreakCard(
          currentStreak: data.summary.currentStreak,
          longestStreak: data.summary.longestStreak,
        ),
        const SizedBox(height: QurafySpacing.space5),
        AllTimeKhatamJourneyCard(
          totalKhatamCount: data.summary.totalKhatamCompleted,
          activePlanDays: data.summary.totalActiveDays,
          totalVersesRead: data.summary.totalVersesRead,
          completedPlans: completedPlans,
        ),
        const SizedBox(height: QurafySpacing.space5),
        TimeDistributionCard(
          averageMinutesPerPage: data.speedInsight.averageMinutesPerPage,
          primeTimeWindow: data.speedInsight.primeTimeWindow,
          timeDistribution: data.speedInsight.timeDistribution,
        ),
      ],
    );
  }

  // --- 4. TAHUN INI VIEW ---
  //
  // Tab tahunan memakai endpoint yang sama dengan tab lain (contract §8.1,
  // `period=year`): server mengirim `overview.yearly` berisi 12 bucket bulan
  // **dan** `speedInsight` untuk tahun itu. Endpoint `/analytics/yearly` sudah
  // dihapus, jadi `YearlyAnalyticsBloc` pun tidak dipakai lagi — datanya sudah
  // ikut di payload `AnalyticsBloc` yang sama.
  Widget _buildYearlyView(BuildContext context, AnalyticsData data) {
    final currentYear = DateTime.now().year;
    final yearly = data.yearly;

    // `overview.yearly` selalu ada saat `period=year`. Bila tidak (mis. server
    // belum menyesuaikan), tampilkan keadaan kosong alih-alih melempar.
    if (yearly == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(QurafySpacing.space6),
          child: Text(
            context.l10n.analyticsYearlyUnavailable,
            textAlign: TextAlign.center,
            style: context.typography.caption.copyWith(
              color: context.colors.muted,
            ),
          ),
        ),
      );
    }

    final l10n = context.l10n;
    final hero = AnalyticsUiMapper.mapYearlyHero(yearly, l10n);
    final metrics = AnalyticsUiMapper.mapYearlyMetrics(data, l10n);

    // Sama seperti navigasi bulan: hitung tahun target sekali saja agar callback
    // request (setelah debounce) tidak double-decrement/double-increment setelah
    // `_applyYear` memutasi `_selectedYear`.
    final prevYearValue = _selectedYear - 1;
    final nextYearValue = _selectedYear + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PeriodNavigatorHeader(
          label: l10n.analyticsYearLabel('$_selectedYear'),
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
          metrics: metrics,
        ),
        const SizedBox(height: QurafySpacing.space5),
        StreakCard(
          currentStreak: data.summary.currentStreak,
          longestStreak: data.summary.longestStreak,
        ),
        const SizedBox(height: QurafySpacing.space5),
        YearlyMonthGrid(
          months: yearly.months,
          onMonthTap: (month) {
            context.read<AnalyticsBloc>().add(
              LoadAnalyticsEvent(
                month: month.monthNumber,
                year: _selectedYear,
                period: AnalyticsPeriod.month,
              ),
            );
            setState(() {
              _selectedMonth = month.monthNumber;
              _monthYear = _selectedYear;
              _selectedPeriod = DatePeriod.month;
            });
          },
        ),
        const SizedBox(height: QurafySpacing.space5),
        // Distribusi waktu tahun ini. Nilainya sudah dibatasi ke rentang tahun
        // oleh server (`period=year`), sama seperti tab lain.
        TimeDistributionCard(
          averageMinutesPerPage: data.speedInsight.averageMinutesPerPage,
          primeTimeWindow: data.speedInsight.primeTimeWindow,
          timeDistribution: data.speedInsight.timeDistribution,
        ),
      ],
    );
  }

  // ── Navigasi periode ─────────────────────────────────────────────────────
  // Debounce kini ditangani oleh [PeriodNavigatorHeader] (widget global). Di
  // sini hanya dua pasang fungsi: `_apply*` (geser label seketika) dan
  // `_request*` (panggil API — dipanggil widget setelah debounce berhenti).

  void _applyYear(int year) {
    setState(() {
      _selectedYear = year;
      _selectedBarIndex = null;
    });
  }

  /// Tab tahunan memakai endpoint yang sama (`period=year`), jadi request-nya
  /// ikut `AnalyticsBloc`.
  void _requestYear(int year) {
    setState(() {
      _selectedYear = year;
      _selectedBarIndex = null;
    });
    if (!mounted) return;
    context.read<AnalyticsBloc>().add(
      LoadAnalyticsEvent(year: year, period: AnalyticsPeriod.year),
    );
  }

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

  void _applyWeek(int weekOffset) {
    setState(() {
      _weekOffset = weekOffset;
      // Rincian hari terpilih direset setiap pekan berganti.
      //
      // Indeks batang menunjuk **posisi** hari dalam pekan, bukan tanggalnya.
      // Tanpa reset, pindah pekan membuat rincian tetap terbuka dan menunjuk
      // hari yang sama sekali berbeda — "Selasa pekan lalu" tetap tertulis
      // tanggal pekan lama sementara grafiknya sudah pekan baru. Lebih buruk:
      // pengguna menyangka angka itu milik bar yang sedang dilihatnya.
      _selectedBarIndex = null;
    });
  }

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
      _selectedBarIndex = null;
    });
  }

  void _requestMonth(BuildContext context, int month, int year) {
    context.read<AnalyticsBloc>().add(
      LoadAnalyticsEvent(month: month, year: year, period: _apiPeriod),
    );
  }

  /// Section "Riwayat Sesi": header dengan ringkasan jumlah pribadi/grup, lalu
  /// daftar kartu. Dipakai tab Mingguan & Bulanan.
  List<Widget> _buildHistorySection(List<ReadingHistoryItem> items) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final groupCount = items.where((i) => i.isGroup).length;
    final personalCount = items.length - groupCount;

    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          QfSectionLabel(l10n.analyticsSessionHistoryTitle),
          if (groupCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              ),
              child: Text(
                l10n.analyticsSessionScopeSummary(personalCount, groupCount),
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
          child: ReadingHistoryTile(
            item: item,
            onShare: readingHistoryShareAction(context, item),
          ),
        ),
      ),
    ];
  }
}
