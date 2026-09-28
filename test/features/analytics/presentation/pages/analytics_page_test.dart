import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_comparison.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_data.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_speed_insight.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_summary.dart';
import 'package:qurafy_app/features/analytics/domain/entities/monthly_overview.dart';
import 'package:qurafy_app/features/analytics/domain/entities/weekly_overview.dart';
import 'package:qurafy_app/features/analytics/domain/usecases/get_analytics_use_case.dart';
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_bloc.dart';
import 'package:qurafy_app/features/analytics/presentation/pages/analytics_page.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/all_time_khatam_journey_card.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/qurafy_consistency_calendar.dart';

class MockGetAnalyticsUseCase extends Mock implements GetAnalyticsUseCase {}

void main() {
  late MockGetAnalyticsUseCase getAnalytics;

  setUpAll(() {
    registerFallbackValue(const GetAnalyticsParams());
  });

  setUp(() {
    getAnalytics = MockGetAnalyticsUseCase();
    when(() => getAnalytics(any()))
        .thenAnswer((_) async => Right<Failure, AnalyticsData>(_analyticsData));

    // Halaman ini mengambil bloc-nya sendiri dari GetIt, sama seperti di
    // aplikasi. Test ini yang harus menyiapkan grafnya, bukan halaman yang
    // dibuat sadar-test.
    getIt.registerFactory<AnalyticsBloc>(() => AnalyticsBloc(getAnalytics));
  });

  tearDown(() async {
    await getIt.reset();
  });

  testWidgets('renders AnalyticsPage and switches tabs without runtime error', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: QurafyTheme.light, home: const AnalyticsPage()),
    );

    await tester.pumpAndSettle();

    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('Minggu Ini'), findsOneWidget);
    expect(find.text('Bulan Ini'), findsOneWidget);
    expect(find.text('Sepanjang Waktu'), findsOneWidget);

    // Yang diperiksa bentuk widgetnya, bukan salinan teks di dalamnya: test ini
    // menjaga halaman tetap bisa dirender dan tab-nya tetap bertukar, bukan
    // mengunci kalimat yang boleh berubah kapan saja.
    await tester.tap(find.text('Bulan Ini'));
    await tester.pumpAndSettle();
    expect(find.byType(QurafyConsistencyCalendar), findsOneWidget);

    await tester.tap(find.text('Sepanjang Waktu'));
    await tester.pumpAndSettle();
    expect(find.byType(AllTimeKhatamJourneyCard), findsOneWidget);
  });
}

/// Data contoh yang cukup untuk membuat halaman merender isinya. Angkanya
/// sengaja tidak nol: ringkasan yang serba nol membuat halaman memilih keadaan
/// kosong, dan tab-nya tidak akan pernah tersentuh.
final _analyticsData = AnalyticsData(
  summary: const AnalyticsSummary(
    totalReadingSeconds: 3600,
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
      durationSeconds: 3600,
      pagesRead: 12,
      sessionCount: 3,
    ),
    lastWeek: PeriodComparisonMetric(
      durationSeconds: 1800,
      pagesRead: 6,
      sessionCount: 2,
    ),
    thisMonth: PeriodComparisonMetric(
      durationSeconds: 7200,
      pagesRead: 24,
      sessionCount: 6,
    ),
    lastMonth: PeriodComparisonMetric(
      durationSeconds: 5400,
      pagesRead: 18,
      sessionCount: 5,
    ),
  ),
  weeklyOverview: WeeklyOverview(
    weekRange: '1 - 7 Sep',
    totalDurationSeconds: 3600,
    totalPagesRead: 12,
    dailyTargetMinutes: 15,
    bars: [
      WeeklyBarItem(
        day: 'Sen',
        date: DateTime(2026, 9, 1),
        durationMinutes: 20,
        pagesRead: 6,
        isTargetMet: true,
        isToday: false,
      ),
      WeeklyBarItem(
        day: 'Sel',
        date: DateTime(2026, 9, 2),
        durationMinutes: 15,
        pagesRead: 6,
        isTargetMet: true,
        isToday: true,
      ),
    ],
  ),
  monthlyOverview: MonthlyOverview(
    month: 'September',
    year: 2026,
    monthLabel: 'September 2026',
    totalDurationSeconds: 7200,
    totalPagesRead: 24,
    totalVersesRead: 480,
    juzEstimate: 1.2,
    completionPercentage: 40,
    weeksBreakdown: const [
      MonthlyWeekBreakdownItem(
        weekNumber: 1,
        label: 'Minggu 1',
        pagesRead: 12,
        durationMinutes: 60,
        activeDays: 3,
      ),
    ],
    calendar: [
      MonthlyCalendarDayItem(
        date: DateTime(2026, 9, 1),
        dayNumber: 1,
        status: 'completed',
        durationMinutes: 30,
        pagesRead: 6,
      ),
      MonthlyCalendarDayItem(
        date: DateTime(2026, 9, 2),
        dayNumber: 2,
        status: 'today',
        durationMinutes: 30,
        pagesRead: 6,
      ),
    ],
  ),
  recentSessions: const [],
  completedPlans: const [],
);
