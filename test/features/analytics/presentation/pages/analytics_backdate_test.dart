import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:fpdart/fpdart.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/feature_keys.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_comparison.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_data.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_duration.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_speed_insight.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_summary.dart';
import 'package:qurafy_app/features/analytics/domain/entities/monthly_overview.dart';
import 'package:qurafy_app/features/analytics/domain/entities/weekly_overview.dart';
import 'package:qurafy_app/features/analytics/domain/usecases/get_analytics_use_case.dart';
import 'package:qurafy_app/features/analytics/domain/usecases/refresh_analytics_use_case.dart';
import 'package:qurafy_app/features/analytics/presentation/bloc/analytics_bloc.dart';
import 'package:qurafy_app/features/analytics/presentation/pages/analytics_page.dart';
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

  setUpAll(() {
    registerFallbackValue(const GetAnalyticsParams());
    registerFallbackValue(NoParams());
  });

  setUp(() {
    getAnalytics = MockGetAnalyticsUseCase();
    refreshAnalytics = MockRefreshAnalyticsUseCase();
    when(() => getAnalytics(any()))
        .thenAnswer((_) async => Right<Failure, AnalyticsData>(_analyticsData));
    when(() => refreshAnalytics(any()))
        .thenAnswer((_) async => Right<Failure, AnalyticsData>(_analyticsData));

    // Status Pro disetel di repository: `EntitlementCubit` kini membaca lewat
    // `ResolveEntitlementUseCase`, bukan use case lama.
    getIt.registerFactory(() => AnalyticsBloc(getAnalytics, refreshAnalytics));
    getIt.registerFactory<EntitlementCubit>(
      () => buildEntitlementCubit(
        FakeSubscriptionRepository(
          entitlement: const Entitlement(
            tier: SubscriptionTier.pro,
            status: SubscriptionStatus.active,
            features: [FeatureKeys.analyticsHistory],
          ),
        ),
      ),
    );
  });

  tearDown(() async {
    await getIt.reset();
  });

  testWidgets('weekly backdate sends debounced weekOffset after rapid taps', (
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

    final prevIcon = find.byIcon(LucideIcons.chevronLeft);
    expect(prevIcon, findsOneWidget);

    clearInteractions(getAnalytics);

    await tester.tap(prevIcon);
    await tester.tap(prevIcon);
    await tester.pump();

    verifyNever(() => getAnalytics(any()));

    await tester.pump(const Duration(milliseconds: 450));

    final captured = verify(() => getAnalytics(captureAny())).captured;
    expect(captured, hasLength(1));
    expect(captured.single, isA<GetAnalyticsParams>());
    expect((captured.single as GetAnalyticsParams).weekOffset, 2);
  });

  testWidgets('next button is disabled at weekOffset 0', (tester) async {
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

    final nextButton = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(LucideIcons.chevronRight),
        matching: find.byType(IconButton),
      ),
    );
    expect(nextButton.onPressed, isNull);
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
        pagesRead: 6,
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
  recentSessions: const [],
  completedPlans: const [],
);
