import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/feature_keys.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/date_period_tabs.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_comparison.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_data.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_duration.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_speed_insight.dart';
import 'package:qurafy_app/features/analytics/domain/entities/yearly_analytics.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_period.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_summary.dart';
import 'package:qurafy_app/features/analytics/domain/entities/monthly_overview.dart';
import 'package:qurafy_app/features/analytics/domain/entities/recent_session_item.dart';
import 'package:qurafy_app/features/analytics/domain/entities/weekly_overview.dart';
import 'package:qurafy_app/features/analytics/domain/usecases/get_analytics_use_case.dart';
import 'package:qurafy_app/features/analytics/domain/usecases/refresh_analytics_use_case.dart';
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_bloc.dart';
import 'package:qurafy_app/features/analytics/presentation/pages/analytics_page.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/all_time_khatam_journey_card.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/analytics_hero_card.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/analytics_paywall_overlay.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/daily_reading_detail_card.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/qurafy_consistency_calendar.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/reading_bar_chart.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/reading_history_tile.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/streak_card.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/yearly_month_grid.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';

import '../../../khatam/presentation/bloc/fakes/fake_subscription_repository.dart';
import '../../../subscription/helpers/entitlement_test_helpers.dart';

class MockGetAnalyticsUseCase extends Mock implements GetAnalyticsUseCase {}

class MockRefreshAnalyticsUseCase extends Mock
    implements RefreshAnalyticsUseCase {}

void main() {
  late MockGetAnalyticsUseCase getAnalytics;
  late MockRefreshAnalyticsUseCase refreshAnalytics;
  late FakeSubscriptionRepository fakeSubscriptionRepository;

  setUpAll(() async {
    // Mapper riwayat memformat tanggal dengan locale id_ID.
    await initializeDateFormatting('id_ID');
    registerFallbackValue(const GetAnalyticsParams());
    registerFallbackValue(NoParams());
  });

  setUp(() {
    getAnalytics = MockGetAnalyticsUseCase();
    refreshAnalytics = MockRefreshAnalyticsUseCase();
    // Sejak kontrak baru, satu endpoint melayani semua tab dan server memilih
    // cabang `overview` sesuai `period`. Mock meniru perilaku itu supaya tab
    // yang diminta benar-benar menerima cabangnya.
    when(() => getAnalytics(any())).thenAnswer((inv) async {
      final params = inv.positionalArguments.first as GetAnalyticsParams;
      return Right<Failure, AnalyticsData>(switch (params.period) {
        AnalyticsPeriod.year => _yearlyAnalyticsData,
        AnalyticsPeriod.all => _allTimeAnalyticsData,
        _ => _analyticsData,
      });
    });

    // `EntitlementCubit` membaca status lewat `ResolveEntitlementUseCase`, yang
    // memakai repository — bukan use case lama. Jadi Pro/Free disetel di sini.
    fakeSubscriptionRepository = FakeSubscriptionRepository(
      entitlement: const Entitlement(
        tier: SubscriptionTier.pro,
        status: SubscriptionStatus.active,
        features: [FeatureKeys.analyticsHistory],
      ),
    );

    when(() => refreshAnalytics(any())).thenAnswer((inv) async {
      final params = inv.positionalArguments.first as GetAnalyticsParams;
      return Right<Failure, AnalyticsData>(switch (params.period) {
        AnalyticsPeriod.year => _yearlyAnalyticsData,
        AnalyticsPeriod.all => _allTimeAnalyticsData,
        _ => _analyticsData,
      });
    });

    getIt.registerFactory<AnalyticsBloc>(
      () => AnalyticsBloc(getAnalytics, refreshAnalytics),
    );
    getIt.registerFactory<EntitlementCubit>(
      () => buildEntitlementCubit(fakeSubscriptionRepository),
    );
  });

  tearDown(() async {
    await getIt.reset();
  });

  testWidgets('renders AnalyticsPage and switches tabs without runtime error', (
    tester,
  ) async {
    final entitlementCubit = getIt<EntitlementCubit>()..start(language: 'id');

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,

        theme: QurafyTheme.light,
        home: BlocProvider<EntitlementCubit>.value(
          value: entitlementCubit,
          child: const AnalyticsPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('Mingguan'), findsOneWidget);
    expect(find.text('Bulanan'), findsOneWidget);
    expect(find.text('Tahunan'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);

    await tester.tap(find.text('Bulanan'));
    await tester.pumpAndSettle();
    expect(find.byType(QurafyConsistencyCalendar), findsOneWidget);

    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    expect(find.byType(AllTimeKhatamJourneyCard), findsOneWidget);
  });

  testWidgets(
    'shows yearly hero, streak, month grid and yearly comparison on Tahunan tab',
    (tester) async {
      final entitlementCubit = getIt<EntitlementCubit>()..start(language: 'id');

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,

          theme: QurafyTheme.light,
          home: BlocProvider<EntitlementCubit>.value(
            value: entitlementCubit,
            child: const AnalyticsPage(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Tahunan'));
      await tester.pumpAndSettle();

      expect(find.text('Tahun 2026'), findsWidgets);
      expect(find.byType(AnalyticsHeroCard), findsOneWidget);
      expect(find.byType(StreakCard), findsOneWidget);
      expect(find.byType(YearlyMonthGrid), findsOneWidget);
      // Nama bulan bisa muncul dua kali: pada grafik 12 bulan dan pada
      // metrik 'Bulan tersibuk'. Jadi cukup pastikan keduanya ada.
      expect(find.text('Januari'), findsWidgets);
      expect(find.text('Desember'), findsWidgets);

      await tester.ensureVisible(find.text('Oktober'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oktober'));
      await tester.pumpAndSettle();

      expect(find.byType(QurafyConsistencyCalendar), findsOneWidget);
    },
  );

  testWidgets(
    'riwayat sesi tampil di Mingguan & Bulanan, dengan pembeda pribadi/grup',
    (tester) async {
      final entitlementCubit = getIt<EntitlementCubit>()..start(language: 'id');

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,

          theme: QurafyTheme.light,
          home: BlocProvider<EntitlementCubit>.value(
            value: entitlementCubit,
            child: const AnalyticsPage(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tab Mingguan: section riwayat + dua kartu (personal & grup).
      expect(find.text('Riwayat sesi'), findsOneWidget);
      expect(find.byType(ReadingHistoryTile), findsNWidgets(2));
      expect(find.text('Target Khatam Ramadhan #1'), findsOneWidget);
      // Judul kartu grup + badge scope-nya ("Khatam Bareng" muncul 2x).
      expect(find.text('Khatam Bareng'), findsNWidgets(2));
      // Badge pembeda scope: kartu personal berlabel "Pribadi".
      expect(find.text('Pribadi'), findsWidgets);
      // Ringkasan jumlah pada header section.
      expect(find.text('1 Pribadi · 1 Grup'), findsOneWidget);

      // Pindah ke Bulanan → section riwayat tetap ada.
      await tester.tap(find.text('Bulanan'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Riwayat sesi'));
      await tester.pumpAndSettle();
      expect(find.text('Riwayat sesi'), findsOneWidget);
      expect(find.byType(ReadingHistoryTile), findsNWidgets(2));
    },
  );

  testWidgets(
    'Free user does not hit analytics API and sees the paywall overlay',
    (tester) async {
      // Free: tanpa feature analyticsHistory.
      fakeSubscriptionRepository.entitlement = const Entitlement(
        tier: SubscriptionTier.free,
        status: SubscriptionStatus.none,
        features: [],
      );

      final entitlementCubit = getIt<EntitlementCubit>()..start(language: 'id');

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,

          theme: QurafyTheme.light,
          home: BlocProvider<EntitlementCubit>.value(
            value: entitlementCubit,
            child: const AnalyticsPage(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Overlay paywall tampil, dan tidak ada request analytics sama sekali
      // (historis = Pro, gated server `422 ANALYTICS_PRO_REQUIRED`).
      expect(find.byType(AnalyticsPaywallOverlay), findsOneWidget);
      final medalFinder = find.descendant(
        of: find.byType(AnalyticsPaywallOverlay),
        matching: find.byType(QfProMedalBadge),
      );
      expect(medalFinder, findsOneWidget);
      final trophyFinder = find.descendant(
        of: medalFinder,
        matching: find.byType(TrophyBadge),
      );
      expect(trophyFinder, findsOneWidget);
      final trophy = tester.widget<TrophyBadge>(trophyFinder);
      expect(trophy.shape, TrophyShape.sovereign);
      expect(trophy.tier, TrophyTier.legendary);
      expect(trophy.achieved, isTrue);
      expect(trophy.icon, LucideIcons.crown);
      expect(trophy.size, 30.0);
      verifyNever(() => getAnalytics(any()));
    },
  );

  /// Membuka halaman Statistik pada tab Mingguan.
  Future<void> pumpWeekly(WidgetTester tester) async {
    final entitlementCubit = getIt<EntitlementCubit>()..start(language: 'id');
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,

        theme: QurafyTheme.light,
        home: BlocProvider<EntitlementCubit>.value(
          value: entitlementCubit,
          child: const AnalyticsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Menggulung sampai label menit [label] terlihat, lalu mengetuknya.
  ///
  /// Grafik mingguan berada jauh di bawah hero & streak, jadi di viewport test
  /// labelnya di luar layar dan **tidak bisa di-hit-test** — `tester.tap` akan
  /// diam-diam tidak memicu apa pun bila widget-nya offscreen.
  Future<void> tapMinuteLabel(WidgetTester tester, String label) async {
    final finder = find.text(label);
    await tester.scrollUntilVisible(
      finder,
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      finder.hitTestable(),
      findsOneWidget,
      reason: 'label $label harus terlihat agar bisa diketuk',
    );
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('ketuk batang mingguan → rincian pribadi & grup hari itu', (
    tester,
  ) async {
    await pumpWeekly(tester);

    // Sebelum diketuk, rincian belum ada.
    expect(find.byType(DailyReadingDetailCard), findsNothing);

    // Ketuk label menit batang "Sel" (15 pribadi + 25 grup = 40m). Seluruh
    // slot kini menangkap ketukan — dulu hanya area batang, sehingga angka
    // menit yang wajar diketuk orang justru tidak merespons.
    await tapMinuteLabel(tester, '40m');

    // Rincian muncul dengan angka pribadi & grup yang terpisah.
    expect(find.byType(DailyReadingDetailCard), findsOneWidget);
    expect(find.text('Pribadi'), findsWidgets);
    expect(find.text('Grup'), findsWidgets);
    expect(find.text('15'), findsOneWidget); // menit pribadi
    expect(find.text('25'), findsOneWidget); // menit grup
    expect(find.text('Total 40 menit'), findsOneWidget);
    // Tanggal lengkap hari terpilih ikut disebut.
    expect(find.textContaining('September 2026'), findsWidgets);

    expect(tester.takeException(), isNull);
  });

  testWidgets('rincian tampil DI DALAM kartu grafik', (tester) async {
    await pumpWeekly(tester);
    await tapMinuteLabel(tester, '40m');

    // Rincian berada di dalam ReadingBarChart, bukan kartu terpisah di
    // bawahnya: satu permukaan, satu alur baca.
    expect(
      find.descendant(
        of: find.byType(ReadingBarChart),
        matching: find.byType(DailyReadingDetailCard),
      ),
      findsOneWidget,
    );
  });

  testWidgets('ketuk batang yang sama lagi → rincian tertutup', (tester) async {
    await pumpWeekly(tester);

    await tapMinuteLabel(tester, '40m');
    expect(find.byType(DailyReadingDetailCard), findsOneWidget);

    // Ketuk lagi di label yang sama → pilihan dilepas.
    await tester.tap(find.text('40m').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(DailyReadingDetailCard), findsNothing);
  });

  testWidgets('rincian hari tanpa bacaan menampilkan "tanpa bacaan"', (
    tester,
  ) async {
    await pumpWeekly(tester);

    // Bar "Sen": 20 menit pribadi, grup 0 → labelnya "20m".
    await tapMinuteLabel(tester, '20m');

    expect(find.byType(DailyReadingDetailCard), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('tanpa bacaan'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  // Panah pekan: `chevronLeft` = pekan sebelumnya, `chevronRight` = pekan
  // berikutnya (dinonaktifkan pada pekan berjalan).
  final prevWeek = find.byIcon(LucideIcons.chevronLeft);
  final nextWeek = find.byIcon(LucideIcons.chevronRight);

  /// Menggulung halaman kembali ke atas agar header navigasi pekan terlihat.
  ///
  /// `tapMinuteLabel` sudah menggulung jauh ke bawah; tanpa kembali ke atas,
  /// panah pekan berada di luar viewport dan tap-nya tidak memicu apa pun.
  Future<void> scrollToTop(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.byType(DatePeriodTabs),
      -300.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('geser ke pekan sebelumnya → rincian ter-reset', (tester) async {
    await pumpWeekly(tester);
    await tapMinuteLabel(tester, '40m');
    expect(find.byType(DailyReadingDetailCard), findsOneWidget);

    await scrollToTop(tester);
    await tester.tap(prevWeek.first);
    await tester.pumpAndSettle();

    // Indeks batang menunjuk posisi, bukan tanggal. Tanpa reset, rincian akan
    // tetap terbuka dan menampilkan tanggal pekan lama di atas grafik pekan
    // baru — angka yang tidak lagi cocok dengan batang mana pun.
    expect(find.byType(DailyReadingDetailCard), findsNothing);

    expect(tester.takeException(), isNull);
  });

  testWidgets('kembali ke pekan berjalan → rincian tetap ter-reset', (
    tester,
  ) async {
    await pumpWeekly(tester);
    await tapMinuteLabel(tester, '40m');
    expect(find.byType(DailyReadingDetailCard), findsOneWidget);

    await scrollToTop(tester);
    await tester.tap(prevWeek.first);
    await tester.pumpAndSettle();
    expect(find.byType(DailyReadingDetailCard), findsNothing);

    // Maju lagi ke pekan berjalan: pilihan tidak "hidup kembali".
    await tester.tap(nextWeek.first);
    await tester.pumpAndSettle();
    expect(find.byType(DailyReadingDetailCard), findsNothing);
  });

  testWidgets('pindah tab periode → rincian ter-reset', (tester) async {
    await pumpWeekly(tester);
    await tapMinuteLabel(tester, '40m');
    expect(find.byType(DailyReadingDetailCard), findsOneWidget);

    await scrollToTop(tester);
    await tester.tap(find.text('Bulanan').first);
    await tester.pumpAndSettle();

    // Rincian hanya bermakna di grafik mingguan.
    expect(find.byType(DailyReadingDetailCard), findsNothing);
  });
}

final _analyticsData = AnalyticsData(
  overviewType: 'weekly',
  summary: const AnalyticsSummary(
    totalReading: AnalyticsDuration(seconds: 3600, minutes: 60, hours: 1),
    totalPagesRead: 12,
    totalVersesRead: 240,
    totalSessionsCount: 3,
    totalKhatamCompleted: 1,
    totalActiveDays: 4,
    currentStreak: 2,
    longestStreak: 5,
  ),
  speedInsight: const AnalyticsSpeedInsight(
    averageMinutesPerPage: 2.5,
    primeTimeWindow: '05:00 - 07:00',
    timeDistribution: TimeDistribution(
      subuh: 30,
      dhuha: 10,
      dzuhur: 20,
      ashar: 15,
      maghrib: 15,
      isya: 5,
      night: 5,
    ),
  ),
  comparison: const AnalyticsComparison(
    thisWeek: PeriodComparisonMetric(
      duration: AnalyticsDuration(seconds: 3600, minutes: 60, hours: 1),
      pagesRead: 12,
      sessionCount: 3,
    ),
    lastWeek: PeriodComparisonMetric(
      duration: AnalyticsDuration(seconds: 1800, minutes: 30, hours: 0.5),
      pagesRead: 6,
      sessionCount: 2,
    ),
    thisMonth: PeriodComparisonMetric(
      duration: AnalyticsDuration(seconds: 7200, minutes: 120, hours: 2),
      pagesRead: 24,
      sessionCount: 6,
    ),
    lastMonth: PeriodComparisonMetric(
      duration: AnalyticsDuration(seconds: 5400, minutes: 90, hours: 1.5),
      pagesRead: 18,
      sessionCount: 5,
    ),
  ),
  weekly: WeeklyOverview(
    weekRange: '1 - 7 Sep',
    totalDuration: const AnalyticsDuration(
      seconds: 3600,
      minutes: 60,
      hours: 1,
    ),
    totalPagesRead: 12,
    dailyTargetMinutes: 15,
    bars: [
      WeeklyBarItem(
        day: 'Sen',
        date: DateTime(2026, 9, 1),
        duration: const AnalyticsDuration(
          seconds: 1200,
          minutes: 20,
          hours: 0.3,
        ),
        pagesRead: 6,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: 'Sel',
        date: DateTime(2026, 9, 2),
        duration: const AnalyticsDuration(
          seconds: 900,
          minutes: 15,
          hours: 0.3,
        ),
        // Segmen grup sengaja diisi agar pemisahan pribadi vs grup pada kartu
        // rincian harian bisa diuji dengan angka yang berbeda.
        groupDuration: const AnalyticsDuration(
          seconds: 1500,
          minutes: 25,
          hours: 0.4,
        ),
        pagesRead: 6,
        groupPagesRead: 4,
        isTargetMet: true,
        isToday: true,
      ),
    ],
  ),
  monthly: MonthlyOverview(
    month: 'September',
    year: 2026,
    monthLabel: 'September 2026',
    totalDuration: const AnalyticsDuration(
      seconds: 7200,
      minutes: 120,
      hours: 2,
    ),
    totalPagesRead: 24,
    totalVersesRead: 480,
    juzEstimate: 1.2,
    completionPercentage: 40,
    weeksBreakdown: const [
      MonthlyWeekBreakdownItem(
        weekNumber: 1,
        label: 'Minggu 1',
        pagesRead: 12,
        duration: AnalyticsDuration(seconds: 3600, minutes: 60, hours: 1),
        activeDays: 3,
      ),
    ],
    calendar: [
      MonthlyCalendarDayItem(
        date: DateTime(2026, 9, 1),
        dayNumber: 1,
        status: 'completed',
        duration: const AnalyticsDuration(
          seconds: 1800,
          minutes: 30,
          hours: 0.5,
        ),
        pagesRead: 6,
      ),
      MonthlyCalendarDayItem(
        date: DateTime(2026, 9, 2),
        dayNumber: 2,
        status: 'today',
        duration: const AnalyticsDuration(
          seconds: 1800,
          minutes: 30,
          hours: 0.5,
        ),
        pagesRead: 6,
      ),
    ],
  ),
  recentSessions: [
    RecentSessionItem(
      id: 's-personal',
      scope: RecentSessionScope.personal,
      title: 'Target Khatam Ramadhan #1',
      dayNumber: 12,
      startedAt: DateTime(2026, 9, 2, 6, 15),
      endedAt: DateTime(2026, 9, 2, 7, 0),
      duration: const AnalyticsDuration(seconds: 2700, minutes: 45, hours: 0.8),
      startPosition: const Position(
        page: 120,
        surah: 5,
        verse: 82,
        juz: 7,
        surahNameId: "Al-Ma'idah",
        surahNameArabic: 'المائدة',
      ),
      endPosition: const Position(
        page: 130,
        surah: 6,
        verse: 35,
        juz: 7,
        surahNameId: "Al-An'am",
        surahNameArabic: 'الأنعام',
      ),
      pagesRead: 10,
      versesRead: 55,
      isCompleted: true,
    ),
    RecentSessionItem(
      id: 's-group',
      scope: RecentSessionScope.group,
      title: 'Khatam Bareng',
      dayNumber: 0,
      startedAt: DateTime(2026, 9, 1, 20, 5),
      endedAt: DateTime(2026, 9, 1, 20, 35),
      duration: const AnalyticsDuration(seconds: 1800, minutes: 30, hours: 0.5),
      pagesRead: 6,
      versesRead: 46,
      isCompleted: true,
    ),
  ],
  completedPlans: const [],
);

/// Cabang `overview.yearly` untuk tab Tahunan (contract §8.2): 12 bucket bulan
/// plus `speedInsight` tahun itu. `comparison`, `recentSessions`, dan
/// `completedPlans` tidak dikirim pada tab ini.
final _yearlyAnalyticsData = AnalyticsData(
  overviewType: 'yearly',
  summary: _analyticsData.summary,
  speedInsight: _analyticsData.speedInsight,
  yearly: YearlyAnalytics(
    year: 2026,
    totals: const YearlyTotals(
      totalDuration: AnalyticsDuration(
        seconds: 86400,
        minutes: 1440,
        hours: 24,
      ),
      totalPagesRead: 240,
      totalSessionsCount: 120,
      activeDays: 96,
    ),
    months: List.generate(12, (index) {
      final monthNumber = index + 1;
      return YearlyMonthBucket(
        monthNumber: monthNumber,
        month: _monthNames[index],
        isAvailable: monthNumber <= 10,
        totalDuration: const AnalyticsDuration(
          seconds: 3600,
          minutes: 60,
          hours: 1,
        ),
        totalPagesRead: 20,
        totalSessionsCount: 5,
        activeDays: 4,
      );
    }),
  ),
);

/// Cabang `all`: tanpa rincian rentang, hanya `completedPlans`.
final _allTimeAnalyticsData = AnalyticsData(
  overviewType: 'allTime',
  summary: _analyticsData.summary,
  speedInsight: _analyticsData.speedInsight,
  completedPlans: _analyticsData.completedPlans,
);

const _monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];
