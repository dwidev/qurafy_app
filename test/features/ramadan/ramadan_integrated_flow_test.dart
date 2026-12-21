import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/ramadan_brand.dart';
import 'package:qurafy_app/core/design_system/ramadan_ornaments.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/localization/app_language.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/services/system_notification_presenter.dart';
import 'package:qurafy_app/core/widgets/cards/qf_form_card.dart';
import 'package:qurafy_app/core/widgets/chips/qf_pill.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/haid/presentation/bloc/haid_cubit.dart';
import 'package:qurafy_app/features/haid/presentation/bloc/haid_state.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedules_pagination.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam/domain/services/khatam_notification_center.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/cancel_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/create_khatam_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_plan_overview_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_plan_schedules_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/pause_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/regenerate_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/resume_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_plan_cancelled_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_plan_updated_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_schedule_completed_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/watch_session_created_use_case.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';
import 'package:qurafy_app/features/khatam/presentation/pages/create_plan_page.dart';
import 'package:qurafy_app/features/khatam/presentation/pages/khatam_plan_page.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/edit_plan_sheet.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/ramadan_plan_summary_info.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/ramadan_planner_context_banner.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_progress.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/cubit/milestone_cubit.dart';
import 'package:qurafy_app/features/milestone/presentation/cubit/milestone_state.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/ramadan/domain/entities/ramadan_plan_timing.dart';
import 'package:qurafy_app/features/ramadan/presentation/state/ramadan_preview_mode.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';
import 'package:qurafy_app/features/settings/presentation/pages/settings_page.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

class _MockEntitlementCubit extends MockCubit<EntitlementState>
    implements EntitlementCubit {}

class _MockLocaleCubit extends MockCubit<AppLanguage> implements LocaleCubit {}

class _MockMilestoneCubit extends MockCubit<MilestoneState>
    implements MilestoneCubit {}

class _MockHaidCubit extends MockCubit<HaidState> implements HaidCubit {}

class _MockKhatamPlanBloc extends MockBloc<KhatamPlanEvent, KhatamPlanState>
    implements KhatamPlanBloc {}

class _MockGetPlanOverviewUseCase extends Mock
    implements GetPlanOverviewUseCase {}

class _MockGetPlanSchedulesUseCase extends Mock
    implements GetPlanSchedulesUseCase {}

class _MockCreateKhatamPlanUseCase extends Mock
    implements CreateKhatamPlanUseCase {}

class _MockRegeneratePlanUseCase extends Mock
    implements RegeneratePlanUseCase {}

class _MockPausePlanUseCase extends Mock implements PausePlanUseCase {}

class _MockResumePlanUseCase extends Mock implements ResumePlanUseCase {}

class _MockCancelPlanUseCase extends Mock implements CancelPlanUseCase {}

class _MockWatchScheduleCompletedUseCase extends Mock
    implements WatchScheduleCompletedUseCase {}

class _MockWatchPlanCancelledUseCase extends Mock
    implements WatchPlanCancelledUseCase {}

class _MockWatchPlanUpdatedUseCase extends Mock
    implements WatchPlanUpdatedUseCase {}

class _MockWatchSessionCreatedUseCase extends Mock
    implements WatchSessionCreatedUseCase {}

class _MockSystemNotificationPresenter extends Mock
    implements SystemNotificationPresenter {}

class _MockKhatamNotificationCenter extends Mock
    implements KhatamNotificationCenter {}

/// Mengonfigurasi viewport uji sempit 320dp dengan rasio piksel 1.0 dan
/// memulihkannya otomatis di akhir test.
void _configureNarrowViewport(
  WidgetTester tester, {
  Size size = const Size(320.0, 800.0),
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Membungkus [child] dengan pembungkus [RamadanPreviewMode] yang identik
/// dengan `main.dart` (tanpa background global; tiap rute memakai
/// [RamadanRouteSurface] buram lewat [RamadanTheme.themeFor]) serta skala teks
/// untuk pengujian 320dp + 1.3x.
Widget _buildRamadanShellApp({
  required Widget child,
  String routeName = '/',
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('id'),
  double textScale = 1.3,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    darkTheme: QurafyTheme.dark,
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    builder: (context, inner) {
      final mq = MediaQuery.of(context);
      final scaled = MediaQuery(
        data: mq.copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner ?? const SizedBox.shrink(),
      );
      return ValueListenableBuilder<bool>(
        valueListenable: RamadanPreviewMode.instance,
        builder: (context, isRamadanPreview, _) {
          if (!isRamadanPreview) {
            return scaled;
          }
          return Theme(
            data: RamadanTheme.themeFor(Theme.of(context)),
            child: scaled,
          );
        },
      );
    },
    home: routeName == '/' ? child : null,
    onGenerateRoute: routeName == '/'
        ? null
        : (_) => MaterialPageRoute<void>(
            settings: RouteSettings(name: routeName),
            builder: (_) => child,
          ),
    onGenerateInitialRoutes: routeName == '/'
        ? null
        : (_) => [
            MaterialPageRoute<void>(
              settings: RouteSettings(name: routeName),
              builder: (_) => child,
            ),
          ],
  );
}

/// Membuat [KhatamPlanBloc] nyata dengan mock usecases dan mengembalikan
/// pasangan bloc serta mock [CreateKhatamPlanUseCase] untuk verifikasi submit.
(KhatamPlanBloc, _MockCreateKhatamPlanUseCase) _buildCreatePlanBloc() {
  final getOverview = _MockGetPlanOverviewUseCase();
  final getSchedules = _MockGetPlanSchedulesUseCase();
  final createPlan = _MockCreateKhatamPlanUseCase();
  final regenerate = _MockRegeneratePlanUseCase();
  final pausePlan = _MockPausePlanUseCase();
  final resumePlan = _MockResumePlanUseCase();
  final cancelPlan = _MockCancelPlanUseCase();
  final watchSchedule = _MockWatchScheduleCompletedUseCase();
  final watchPlanCancelled = _MockWatchPlanCancelledUseCase();
  final watchPlanUpdated = _MockWatchPlanUpdatedUseCase();
  final watchSessionCreated = _MockWatchSessionCreatedUseCase();

  when(() => watchSchedule()).thenAnswer((_) => const Stream.empty());
  when(() => watchPlanCancelled()).thenAnswer((_) => const Stream.empty());
  when(() => watchPlanUpdated()).thenAnswer((_) => const Stream.empty());
  when(() => watchSessionCreated()).thenAnswer((_) => const Stream.empty());
  when(() => getSchedules(any()))
      .thenAnswer((_) async => const Right(KhatamSchedulesPagination.empty()));

  final bloc = KhatamPlanBloc(
    getOverview,
    getSchedules,
    createPlan,
    regenerate,
    pausePlan,
    resumePlan,
    cancelPlan,
    watchSchedule,
    watchPlanCancelled,
    watchPlanUpdated,
    watchSessionCreated,
    _MockSystemNotificationPresenter(),
    _MockKhatamNotificationCenter(),
  );
  return (bloc, createPlan);
}

/// Membuat contoh [KhatamPlanLoaded] aktif untuk pengujian banner konteks di
/// [KhatamPlanPage] dengan rentang tanggal yang dapat disesuaikan.
KhatamPlanLoaded _sampleLoadedPlanState({
  String id = 'plan-1',
  DateTime? startDate,
  DateTime? targetDate,
}) {
  final now = DateTime(2026, 12, 21);
  final resolvedStart = startDate ?? now.subtract(const Duration(days: 5));
  final resolvedTarget = targetDate ?? now.add(const Duration(days: 24));
  final totalDays =
      resolvedTarget.difference(resolvedStart).inDays.clamp(1, 365) + 1;
  final plan = KhatamPlan(
    id: id,
    name: 'Khatam Harian',
    status: 'active',
    targetDays: totalDays,
    startDate: resolvedStart,
    targetDate: resolvedTarget,
    startPosition: const Position(
      page: 1,
      surah: 1,
      verse: 1,
      juz: 1,
      surahNameId: 'Al-Fatihah',
      surahNameArabic: 'الفاتحة',
    ),
  );
  final todaySchedule = KhatamSchedule(
    id: 'sched-1',
    planId: id,
    dayNumber: 6,
    scheduledDate: now,
    status: 'pending',
    startPosition: const Position(
      page: 101,
      surah: 4,
      verse: 141,
      juz: 6,
      surahNameId: 'An-Nisa',
      surahNameArabic: 'النساء',
    ),
    endPosition: const Position(
      page: 120,
      surah: 5,
      verse: 81,
      juz: 6,
      surahNameId: 'Al-Maidah',
      surahNameArabic: 'المائدة',
    ),
    estimatedReading: '25 menit',
  );
  final overview = KhatamOverview(
    plan: plan,
    currentDay: 5,
    totalDays: totalDays,
    completedDays: 5,
    missedDays: 0,
    remainingDays: (totalDays - 5).clamp(0, totalDays),
    totalPages: 604,
    readPages: 100,
    progressPercentage: 16.7,
    status: 'active',
    streakDays: 5,
    todaySchedule: todaySchedule,
    schedules: [todaySchedule],
  );
  return KhatamPlanLoaded(
    plan: plan,
    overview: overview,
    paginatedSchedules: [todaySchedule],
    hasNextPage: false,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    await initializeDateFormatting('en_US');
    Intl.defaultLocale = 'id_ID';
    registerFallbackValue(const GetPlanSchedulesParams(planId: 'plan-1'));
    registerFallbackValue(
      const CreatePlanParams(
        name: 'fallback',
        startDate: '2026-12-21',
        targetDate: '2027-01-19',
        startPosition: Position(
          page: 0,
          surah: 0,
          verse: 0,
          juz: 1,
          surahNameId: '',
          surahNameArabic: '',
        ),
        startSource: 'manual',
      ),
    );
    registerFallbackValue('');
    registerFallbackValue(0);
    registerFallbackValue(false);
    registerFallbackValue(<Map<String, Object>>[]);
  });

  setUp(() {
    RamadanPreviewMode.instance.reset();
    RamadanPlannerContextBanner.resetDismissed();
  });

  tearDown(() {
    RamadanPreviewMode.instance.reset();
    RamadanPlannerContextBanner.resetDismissed();
  });

  group('Toggle Tema Ramadan 1448 H di SettingsPage', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'mengaktifkan dan menonaktifkan RamadanPreviewMode + latar putih/gelap default serta aksen ornamen tanpa overflow pada ${brightness.name} 320dp 1.3x',
        (tester) async {
          _configureNarrowViewport(tester);

          final authBloc = _MockAuthBloc();
          final settingsBloc = _MockSettingsBloc();
          final entitlementCubit = _MockEntitlementCubit();
          final localeCubit = _MockLocaleCubit();
          final milestoneCubit = _MockMilestoneCubit();

          whenListen(
            authBloc,
            const Stream<AuthState>.empty(),
            initialState: const Authenticated(
              user: User(
                id: 'u-1',
                firebaseUid: 'fb-1',
                name: 'Fahmi',
                email: 'fahmi@qurafy.app',
              ),
            ),
          );
          whenListen(
            settingsBloc,
            const Stream<SettingsState>.empty(),
            initialState: const SettingsLoaded(UserSettings(userId: 'u-1')),
          );
          whenListen(
            entitlementCubit,
            const Stream<EntitlementState>.empty(),
            initialState: const EntitlementInitial(),
          );
          when(() => entitlementCubit.newlyUnlockedCodes)
              .thenAnswer((_) => const Stream<List<String>>.empty());
          whenListen(
            localeCubit,
            const Stream<AppLanguage>.empty(),
            initialState: AppLanguage.id,
          );
          whenListen(
            milestoneCubit,
            const Stream<MilestoneState>.empty(),
            initialState: const MilestoneLoaded(MilestoneProgress()),
          );

          addTearDown(() async {
            await authBloc.close();
            await settingsBloc.close();
            await entitlementCubit.close();
            await localeCubit.close();
            await milestoneCubit.close();
          });

          await tester.pumpWidget(
            MultiBlocProvider(
              providers: [
                BlocProvider<AuthBloc>.value(value: authBloc),
                BlocProvider<SettingsBloc>.value(value: settingsBloc),
                BlocProvider<EntitlementCubit>.value(value: entitlementCubit),
                BlocProvider<LocaleCubit>.value(value: localeCubit),
                BlocProvider<MilestoneCubit>.value(value: milestoneCubit),
              ],
              child: _buildRamadanShellApp(
                routeName: AppRouter.settingsPath,
                brightness: brightness,
                child: const SettingsPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final switchFinder = find.byKey(
            const ValueKey('settings_ramadan_theme_switch'),
          );
          await tester.scrollUntilVisible(
            switchFinder,
            240.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(find.text('Tema Ramadan 1448 H'), findsOneWidget);
          expect(
            find.text('Pratinjau tema Ramadan di seluruh aplikasi'),
            findsOneWidget,
          );
          expect(RamadanPreviewMode.instance.isEnabled, isFalse);
          expect(find.byKey(RamadanLanternStarAccent.accentKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(
            find.byKey(const ValueKey('ramadan_page_corner_ornament')),
            findsNothing,
          );

          BuildContext settingsContext() =>
              tester.element(find.byType(SettingsPage));

          expect(RamadanThemeMarker.isActiveIn(settingsContext()), isFalse);
          expect(tester.takeException(), isNull);

          await tester.tap(switchFinder);
          await tester.pumpAndSettle();

          final expectedColors = brightness == Brightness.dark
              ? QurafyColors.dark
              : QurafyColors.light;
          expect(RamadanPreviewMode.instance.isEnabled, isTrue);
          expect(RamadanThemeMarker.isActiveIn(settingsContext()), isTrue);
          expect(
            Theme.of(settingsContext()).extension<QurafyColors>(),
            same(expectedColors),
          );
          expect(
            find.byKey(RamadanLanternStarAccent.accentKey),
            findsOneWidget,
          );
          expect(find.byKey(RamadanRouteSurface.baseColorKey), findsOneWidget);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);
          expect(
            find.byKey(RamadanRouteSurface.topOrnamentKey),
            findsOneWidget,
          );
          expect(
            find.byKey(
              RamadanTopOrnament.keyForVariant(
                RamadanTopOrnamentVariant.settings,
              ),
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(
              RamadanTopOrnament.keyForVariant(RamadanTopOrnamentVariant.home),
            ),
            findsNothing,
          );
          final settingsOrnamentRect = tester.getRect(
            find.byKey(RamadanRouteSurface.topOrnamentKey),
          );
          expect(settingsOrnamentRect.left, greaterThanOrEqualTo(0.0));
          expect(settingsOrnamentRect.left, lessThanOrEqualTo(40.0));
          expect(settingsOrnamentRect.right, lessThanOrEqualTo(120.0));
          expect(
            settingsOrnamentRect.top,
            greaterThanOrEqualTo(kToolbarHeight),
          );
          expect(
            settingsOrnamentRect.bottom,
            lessThanOrEqualTo(kToolbarHeight + 80.0),
          );
          expect(
            find.byKey(const ValueKey('ramadan_page_corner_ornament')),
            findsNothing,
          );
          expect(find.byType(SettingsPage), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(switchFinder);
          await tester.pumpAndSettle();

          expect(RamadanPreviewMode.instance.isEnabled, isFalse);
          expect(RamadanThemeMarker.isActiveIn(settingsContext()), isFalse);
          expect(find.byKey(RamadanLanternStarAccent.accentKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Integrasi CreatePlanPage Ringkasan dengan konteks Ramadan', () {
    testWidgets(
      'di luar pratinjau dan bukan ramadanFlow, Ringkasan CreatePlanPage sama persis tanpa info maupun ornamen Ramadan',
      (tester) async {
        _configureNarrowViewport(tester);
        final (planBloc, _) = _buildCreatePlanBloc();
        final localeCubit = _MockLocaleCubit();
        whenListen(
          localeCubit,
          const Stream<AppLanguage>.empty(),
          initialState: AppLanguage.id,
        );
        addTearDown(() async {
          await planBloc.close();
          await localeCubit.close();
        });

        await tester.pumpWidget(
          BlocProvider<LocaleCubit>.value(
            value: localeCubit,
            child: _buildRamadanShellApp(
              child: CreatePlanPage(khatamPlanBloc: planBloc),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final summaryCardFinder = find.byKey(
          const ValueKey('khatam_create_summary_card'),
        );
        await tester.scrollUntilVisible(
          summaryCardFinder,
          240.0,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(summaryCardFinder, findsOneWidget);
        expect(find.byKey(RamadanPlanSummaryInfo.dynamicInfoKey), findsNothing);
        expect(
          find.byKey(RamadanPlanSummaryInfo.timingDuringKey),
          findsNothing,
        );
        expect(find.byKey(RamadanPlanSummaryInfo.timingAfterKey), findsNothing);
        expect(find.byKey(RamadanPlanSummaryInfo.timingNoneKey), findsNothing);
        expect(find.byKey(RamadanPlanSummaryInfo.badgeKey), findsNothing);
        expect(find.byKey(RamadanLanternStarAccent.accentKey), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'RamadanPlanSummaryInfo inline merender status during, after, dan none otomatis tanpa overflow pada ${brightness.name} 320dp 1.3x',
        (tester) async {
          _configureNarrowViewport(tester);
          RamadanPreviewMode.instance.setEnabled(true);

          await tester.pumpWidget(
            _buildRamadanShellApp(
              brightness: brightness,
              child: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: QfFormCard(
                    title: 'Ringkasan',
                    children: [
                      RamadanPlanSummaryInfo(
                        startDate: DateTime(2027, 2, 10),
                        targetDate: DateTime(2027, 2, 24),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(RamadanPlanSummaryInfo.dynamicInfoKey),
            findsOneWidget,
          );
          expect(
            find.byKey(RamadanPlanSummaryInfo.timingDuringKey),
            findsOneWidget,
          );
          expect(
            find.byKey(RamadanLanternStarAccent.accentKey),
            findsOneWidget,
          );
          expect(find.text('Khatam saat Ramadan'), findsOneWidget);
          expect(find.text('Kamu akan khatam saat Ramadan.'), findsOneWidget);

          final duringBadgeFinder = find.byKey(RamadanPlanSummaryInfo.badgeKey);
          expect(duringBadgeFinder, findsOneWidget);
          expect(
            find.descendant(
              of: duringBadgeFinder,
              matching: find.text('Khatam Ramadan 1448 H'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: duringBadgeFinder,
              matching: find.textContaining('2027'),
            ),
            findsNothing,
          );
          final duringTrophy = tester.widget<TrophyBadge>(
            find.descendant(
              of: duringBadgeFinder,
              matching: find.byType(TrophyBadge),
            ),
          );
          expect(duringTrophy.shape, TrophyShape.ketupatKhatam);
          expect(duringTrophy.achieved, isTrue);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _buildRamadanShellApp(
              brightness: brightness,
              child: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: QfFormCard(
                    title: 'Ringkasan',
                    children: [
                      RamadanPlanSummaryInfo(
                        startDate: DateTime(2027, 2, 8),
                        targetDate: DateTime(2027, 5, 8),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(RamadanPlanSummaryInfo.timingAfterKey),
            findsOneWidget,
          );
          expect(find.text('Khatam setelah Ramadan'), findsOneWidget);
          expect(
            find.text(
              'Khatam setelah Ramadan, tetapi kamu tetap membangun kebiasaan di Ramadan dan mendapatkan lencana Ramadan 1448 H.',
            ),
            findsOneWidget,
          );

          final afterBadgeFinder = find.byKey(RamadanPlanSummaryInfo.badgeKey);
          expect(afterBadgeFinder, findsOneWidget);
          expect(
            find.descendant(
              of: afterBadgeFinder,
              matching: find.text('Ramadan 1448 H'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: afterBadgeFinder,
              matching: find.textContaining('2027'),
            ),
            findsNothing,
          );
          final afterTrophy = tester.widget<TrophyBadge>(
            find.descendant(
              of: afterBadgeFinder,
              matching: find.byType(TrophyBadge),
            ),
          );
          expect(afterTrophy.shape, TrophyShape.ketupat);
          expect(afterTrophy.achieved, isTrue);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _buildRamadanShellApp(
              brightness: brightness,
              child: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: QfFormCard(
                    title: 'Ringkasan',
                    children: [
                      RamadanPlanSummaryInfo(
                        startDate: DateTime(2027, 3, 15),
                        targetDate: DateTime(2027, 4, 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(RamadanPlanSummaryInfo.timingNoneKey),
            findsOneWidget,
          );
          expect(find.text('Di luar Ramadan'), findsOneWidget);
          expect(find.byKey(RamadanPlanSummaryInfo.badgeKey), findsNothing);
          expect(find.byType(TrophyBadge), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'CreatePlanPage melebur info timing Ramadan di dalam kartu Ringkasan, reaktif terhadap durasi & template, dan submit tetap jalan pada ${brightness.name} 320dp 1.3x',
        (tester) async {
          _configureNarrowViewport(tester);
          RamadanPreviewMode.instance.setEnabled(true);

          final (planBloc, createPlanUseCase) = _buildCreatePlanBloc();
          final localeCubit = _MockLocaleCubit();
          whenListen(
            localeCubit,
            const Stream<AppLanguage>.empty(),
            initialState: AppLanguage.id,
          );
          final fakeLoaded = _sampleLoadedPlanState();
          when(() => createPlanUseCase(any())).thenAnswer(
            (_) async => Right((
              plan: fakeLoaded.plan,
              schedules: fakeLoaded.paginatedSchedules,
              firstPlanNotification: null,
            )),
          );
          addTearDown(() async {
            await planBloc.close();
            await localeCubit.close();
          });

          await tester.pumpWidget(
            BlocProvider<LocaleCubit>.value(
              value: localeCubit,
              child: _buildRamadanShellApp(
                brightness: brightness,
                child: CreatePlanPage(
                  khatamPlanBloc: planBloc,
                  initialRamadanFlow: true,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('ramadan_plan_option_during')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey('ramadan_plan_option_after')),
            findsNothing,
          );

          final summaryCardFinder = find.byKey(
            const ValueKey('khatam_create_summary_card'),
          );
          await tester.scrollUntilVisible(
            summaryCardFinder,
            240.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(
            find.descendant(
              of: summaryCardFinder,
              matching: find.byKey(RamadanPlanSummaryInfo.dynamicInfoKey),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: summaryCardFinder,
              matching: find.byKey(RamadanPlanSummaryInfo.timingDuringKey),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: summaryCardFinder,
              matching: find.byKey(RamadanLanternStarAccent.accentKey),
            ),
            findsOneWidget,
          );
          expect(find.text('Khatam saat Ramadan'), findsOneWidget);
          expect(find.text('Khatam Ramadan 1448 H'), findsOneWidget);

          final initialTrophy = tester.widget<TrophyBadge>(
            find.descendant(
              of: find.byKey(RamadanPlanSummaryInfo.badgeKey),
              matching: find.byType(TrophyBadge),
            ),
          );
          expect(initialTrophy.shape, TrophyShape.ketupatKhatam);
          expect(initialTrophy.achieved, isTrue);

          final pill90 = find.widgetWithText(QfPill, '90 hari');
          await tester.scrollUntilVisible(
            pill90,
            -220.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(pill90);
          await tester.pumpAndSettle();

          await tester.scrollUntilVisible(
            find.byKey(RamadanPlanSummaryInfo.dynamicInfoKey),
            240.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(
            find.descendant(
              of: summaryCardFinder,
              matching: find.byKey(RamadanPlanSummaryInfo.timingAfterKey),
            ),
            findsOneWidget,
          );
          expect(find.text('Khatam setelah Ramadan'), findsOneWidget);
          expect(
            find.text(
              'Khatam setelah Ramadan, tetapi kamu tetap membangun kebiasaan di Ramadan dan mendapatkan lencana Ramadan 1448 H.',
            ),
            findsOneWidget,
          );
          expect(find.text('Ramadan 1448 H'), findsOneWidget);
          final afterTrophy = tester.widget<TrophyBadge>(
            find.descendant(
              of: find.byKey(RamadanPlanSummaryInfo.badgeKey),
              matching: find.byType(TrophyBadge),
            ),
          );
          expect(afterTrophy.shape, TrophyShape.ketupat);
          expect(afterTrophy.achieved, isTrue);

          final template30 = find.text('Khatam Sebulan');
          await tester.scrollUntilVisible(
            template30,
            -240.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(template30);
          await tester.pumpAndSettle();

          await tester.scrollUntilVisible(
            find.byKey(RamadanPlanSummaryInfo.dynamicInfoKey),
            240.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(
            find.descendant(
              of: summaryCardFinder,
              matching: find.byKey(RamadanPlanSummaryInfo.timingDuringKey),
            ),
            findsOneWidget,
          );
          expect(find.text('Khatam Ramadan 1448 H'), findsOneWidget);

          final submitFinder = find.text('Buat Rencana Khatam');
          await tester.scrollUntilVisible(
            submitFinder,
            240.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(submitFinder, findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(submitFinder);
          await tester.pump();

          verify(() => createPlanUseCase(any())).called(1);
        },
      );
    }

    testWidgets(
      'mengubah tanggal mulai ke luar Ramadan lewat date picker otomatis mengubah status di Ringkasan ke netral tanpa badge',
      (tester) async {
        _configureNarrowViewport(tester, size: const Size(420.0, 900.0));
        final (planBloc, _) = _buildCreatePlanBloc();
        final localeCubit = _MockLocaleCubit();
        whenListen(
          localeCubit,
          const Stream<AppLanguage>.empty(),
          initialState: AppLanguage.id,
        );
        addTearDown(() async {
          await planBloc.close();
          await localeCubit.close();
        });

        await tester.pumpWidget(
          BlocProvider<LocaleCubit>.value(
            value: localeCubit,
            child: _buildRamadanShellApp(
              textScale: 1.0,
              child: CreatePlanPage(
                khatamPlanBloc: planBloc,
                initialRamadanFlow: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final summaryCardFinder = find.byKey(
          const ValueKey('khatam_create_summary_card'),
        );
        await tester.scrollUntilVisible(
          summaryCardFinder,
          240.0,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: summaryCardFinder,
            matching: find.byKey(RamadanPlanSummaryInfo.timingDuringKey),
          ),
          findsOneWidget,
        );
        expect(find.byKey(RamadanPlanSummaryInfo.badgeKey), findsOneWidget);
        expect(find.byKey(RamadanLanternStarAccent.accentKey), findsNothing);

        final startField = find.text('Mulai membaca');
        await tester.scrollUntilVisible(
          startField,
          -220.0,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(startField);
        await tester.pumpAndSettle();

        final nextMonthButton = find.byTooltip('Bulan berikutnya');
        expect(nextMonthButton, findsOneWidget);
        await tester.tap(nextMonthButton);
        await tester.pumpAndSettle();
        await tester.tap(nextMonthButton);
        await tester.pumpAndSettle();

        await tester.tap(find.text('15').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('OKE'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(RamadanPlanSummaryInfo.dynamicInfoKey),
          240.0,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: summaryCardFinder,
            matching: find.byKey(RamadanPlanSummaryInfo.timingNoneKey),
          ),
          findsOneWidget,
        );
        expect(find.text('Di luar Ramadan'), findsOneWidget);
        expect(find.byKey(RamadanPlanSummaryInfo.badgeKey), findsNothing);
        expect(find.byType(TrophyBadge), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'saat RamadanPreviewMode aktif tanpa ramadanFlow, Ringkasan memuat status Ramadan mengikuti tanggal form aktual',
      (tester) async {
        _configureNarrowViewport(tester);
        RamadanPreviewMode.instance.setEnabled(true);

        final (planBloc, _) = _buildCreatePlanBloc();
        final localeCubit = _MockLocaleCubit();
        whenListen(
          localeCubit,
          const Stream<AppLanguage>.empty(),
          initialState: AppLanguage.id,
        );
        addTearDown(() async {
          await planBloc.close();
          await localeCubit.close();
        });

        await tester.pumpWidget(
          BlocProvider<LocaleCubit>.value(
            value: localeCubit,
            child: _buildRamadanShellApp(
              child: CreatePlanPage(khatamPlanBloc: planBloc),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final target = today.add(const Duration(days: 29));
        final expectedTiming = RamadanPlanTiming.resolve(
          startDate: today,
          targetDate: target,
        );
        final expectedKey = switch (expectedTiming) {
          RamadanPlanTiming.duringRamadan =>
            RamadanPlanSummaryInfo.timingDuringKey,
          RamadanPlanTiming.afterRamadan =>
            RamadanPlanSummaryInfo.timingAfterKey,
          RamadanPlanTiming.none => RamadanPlanSummaryInfo.timingNoneKey,
        };

        final summaryCardFinder = find.byKey(
          const ValueKey('khatam_create_summary_card'),
        );
        await tester.scrollUntilVisible(
          summaryCardFinder,
          240.0,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: summaryCardFinder,
            matching: find.byKey(RamadanPlanSummaryInfo.dynamicInfoKey),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: summaryCardFinder,
            matching: find.byKey(expectedKey),
          ),
          findsOneWidget,
        );
        if (expectedTiming == RamadanPlanTiming.none) {
          expect(find.byKey(RamadanPlanSummaryInfo.badgeKey), findsNothing);
          expect(find.byType(TrophyBadge), findsNothing);
        }
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('RamadanPlannerContextBanner di KhatamPlanPage', () {
    testWidgets(
      'empty state tidak menampilkan banner konteks Ramadan baik saat preview nonaktif maupun aktif, sementara pola latar geometris global mengikuti mode preview',
      (tester) async {
        _configureNarrowViewport(tester);

        final planBloc = _MockKhatamPlanBloc();
        final haidCubit = _MockHaidCubit();
        final localeCubit = _MockLocaleCubit();

        whenListen(
          planBloc,
          const Stream<KhatamPlanState>.empty(),
          initialState: KhatamPlanEmpty(),
        );
        whenListen(
          haidCubit,
          const Stream<HaidState>.empty(),
          initialState: const HaidState(),
        );
        whenListen(
          localeCubit,
          const Stream<AppLanguage>.empty(),
          initialState: AppLanguage.id,
        );
        addTearDown(() async {
          await planBloc.close();
          await haidCubit.close();
          await localeCubit.close();
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<KhatamPlanBloc>.value(value: planBloc),
              BlocProvider<HaidCubit>.value(value: haidCubit),
              BlocProvider<LocaleCubit>.value(value: localeCubit),
            ],
            child: _buildRamadanShellApp(
              routeName: AppRouter.planPath,
              child: const KhatamPlanPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(RamadanPlannerContextBanner.bannerKey), findsNothing);
        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsNothing,
        );
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsNothing,
        );
        expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
        expect(
          find.byKey(const ValueKey('ramadan_page_corner_ornament')),
          findsNothing,
        );
        final archiveRectOff = tester.getRect(find.byIcon(LucideIcons.archive));

        RamadanPreviewMode.instance.setEnabled(true);
        await tester.pumpAndSettle();

        expect(find.byKey(RamadanPlannerContextBanner.bannerKey), findsNothing);
        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsNothing,
        );
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsNothing,
        );
        expect(find.byKey(RamadanRouteSurface.baseColorKey), findsOneWidget);
        expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);
        expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsOneWidget);
        expect(
          find.byKey(
            RamadanTopOrnament.keyForVariant(RamadanTopOrnamentVariant.planner),
          ),
          findsOneWidget,
        );
        final emptyOrnamentRect = tester.getRect(
          find.byKey(RamadanRouteSurface.topOrnamentKey),
        );
        final archiveRectOn = tester.getRect(find.byIcon(LucideIcons.archive));
        final emptyAppBarRect = tester.getRect(find.byType(AppBar));
        expect(emptyOrnamentRect.left, greaterThanOrEqualTo(0.0));
        expect(emptyOrnamentRect.left, lessThanOrEqualTo(40.0));
        expect(emptyOrnamentRect.right, lessThanOrEqualTo(120.0));
        expect(emptyOrnamentRect.top, greaterThanOrEqualTo(kToolbarHeight));
        expect(
          emptyOrnamentRect.bottom,
          lessThanOrEqualTo(kToolbarHeight + 80.0),
        );
        expect(archiveRectOn, archiveRectOff);
        expect(emptyOrnamentRect.overlaps(emptyAppBarRect), isFalse);
        expect(emptyOrnamentRect.overlaps(archiveRectOn), isFalse);
        expect(
          find.byKey(const ValueKey('ramadan_page_corner_ornament')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);

        RamadanPreviewMode.instance.setEnabled(false);
        await tester.pumpAndSettle();

        expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
        expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'loaded plan dengan timing none di luar Ramadan tidak menampilkan banner',
      (tester) async {
        _configureNarrowViewport(tester, size: const Size(540.0, 900.0));
        RamadanPreviewMode.instance.setEnabled(true);

        final planBloc = _MockKhatamPlanBloc();
        final haidCubit = _MockHaidCubit();
        final localeCubit = _MockLocaleCubit();

        whenListen(
          planBloc,
          const Stream<KhatamPlanState>.empty(),
          initialState: _sampleLoadedPlanState(
            startDate: DateTime(2027, 3, 15),
            targetDate: DateTime(2027, 4, 13),
          ),
        );
        whenListen(
          haidCubit,
          const Stream<HaidState>.empty(),
          initialState: const HaidState(),
        );
        whenListen(
          localeCubit,
          const Stream<AppLanguage>.empty(),
          initialState: AppLanguage.id,
        );
        addTearDown(() async {
          await planBloc.close();
          await haidCubit.close();
          await localeCubit.close();
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<KhatamPlanBloc>.value(value: planBloc),
              BlocProvider<HaidCubit>.value(value: haidCubit),
              BlocProvider<LocaleCubit>.value(value: localeCubit),
            ],
            child: _buildRamadanShellApp(
              textScale: 1.0,
              child: const KhatamPlanPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(RamadanPlannerContextBanner.bannerKey), findsNothing);
        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsNothing,
        );
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsNothing,
        );
        expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'RamadanPlannerContextBanner duringRamadan & afterRamadan bebas overflow, CTA & tombol tutup >=48dp, dan tap/scroll mulus pada ${brightness.name} 320dp 1.3x',
        (tester) async {
          _configureNarrowViewport(tester);
          RamadanPreviewMode.instance.setEnabled(true);

          final scrollController = ScrollController();
          addTearDown(scrollController.dispose);

          final duringPlan = KhatamPlan(
            id: 'plan-320-during',
            name: 'Khatam Ramadan',
            startDate: DateTime(2027, 2, 8),
            targetDate: DateTime(2027, 3, 9),
          );
          final afterPlan = KhatamPlan(
            id: 'plan-320-after',
            name: 'Khatam Panjang',
            startDate: DateTime(2027, 2, 8),
            targetDate: DateTime(2027, 4, 15),
          );
          var adjustTapped = 0;

          await tester.pumpWidget(
            _buildRamadanShellApp(
              brightness: brightness,
              child: Scaffold(
                body: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16.0),
                  children: [
                    RamadanPlannerContextBanner(plan: duringPlan),
                    const SizedBox(height: 16.0),
                    RamadanPlannerContextBanner(
                      plan: afterPlan,
                      onAdjustPlan: () => adjustTapped++,
                    ),
                    const SizedBox(height: 600.0),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final duringFinder = find.byKey(
            RamadanPlannerContextBanner.duringBannerKey,
          );
          final closeFinder = find.byKey(
            RamadanPlannerContextBanner.closeButtonKey,
          );
          final afterFinder = find.byKey(
            RamadanPlannerContextBanner.afterBannerKey,
          );
          final ctaFinder = find.byKey(
            RamadanPlannerContextBanner.adjustCtaKey,
          );

          expect(duringFinder, findsOneWidget);
          expect(closeFinder, findsOneWidget);
          expect(tester.getSize(closeFinder).width, greaterThanOrEqualTo(48.0));
          expect(
            tester.getSize(closeFinder).height,
            greaterThanOrEqualTo(48.0),
          );
          expect(
            find.text('Alhamdulillah, targetmu akan khatam di bulan Ramadan'),
            findsOneWidget,
          );
          expect(
            find.text(
              'Jaga ritme tilawahmu — satu halaman hari ini tetap berarti. Semoga istiqamah sampai 30 juz.',
            ),
            findsOneWidget,
          );
          expect(find.text('Target khatam: 9 Mar 2027'), findsOneWidget);

          final duringBadgeCard = find.descendant(
            of: duringFinder,
            matching: find.byKey(RamadanPlannerContextBanner.khatamBadgeKey),
          );
          expect(duringBadgeCard, findsOneWidget);
          expect(
            find.descendant(
              of: duringBadgeCard,
              matching: find.text('Khatam Ramadan 1448 H'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: duringBadgeCard,
              matching: find.textContaining('2027'),
            ),
            findsNothing,
          );
          final duringTrophyFinder = find.descendant(
            of: duringBadgeCard,
            matching: find.byType(TrophyBadge),
          );
          final duringTrophy = tester.widget<TrophyBadge>(duringTrophyFinder);
          expect(duringTrophy.shape, TrophyShape.ketupatKhatam);
          expect(duringTrophy.achieved, isTrue);
          expect(duringTrophy.size, greaterThanOrEqualTo(44.0));
          expect(
            tester.getSize(duringTrophyFinder).width,
            greaterThanOrEqualTo(44.0),
          );

          expect(afterFinder, findsOneWidget);
          expect(find.text('Khatammu masih setelah Ramadan'), findsOneWidget);
          expect(
            find.text(
              'Atur ulang agar khatam di akhir Ramadan, atau tetap bangun kebiasaan tilawah di Ramadan dan raih lencana Ramadan 1448 H.',
            ),
            findsOneWidget,
          );
          expect(
            find.text(
              'Target sekarang 15 Apr 2027 · akhir Ramadan 10 Mar 2027',
            ),
            findsOneWidget,
          );
          final afterPresenceCard = find.descendant(
            of: afterFinder,
            matching: find.byKey(RamadanPlannerContextBanner.presenceBadgeKey),
          );
          final afterKhatamCard = find.descendant(
            of: afterFinder,
            matching: find.byKey(RamadanPlannerContextBanner.khatamBadgeKey),
          );
          expect(afterPresenceCard, findsOneWidget);
          expect(afterKhatamCard, findsOneWidget);
          expect(
            find.descendant(
              of: afterPresenceCard,
              matching: find.text('Ramadan 1448 H'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: afterKhatamCard,
              matching: find.text('Khatam Ramadan 1448 H'),
            ),
            findsOneWidget,
          );
          final afterPresenceTrophy = tester.widget<TrophyBadge>(
            find.descendant(
              of: afterPresenceCard,
              matching: find.byType(TrophyBadge),
            ),
          );
          final afterKhatamTrophy = tester.widget<TrophyBadge>(
            find.descendant(
              of: afterKhatamCard,
              matching: find.byType(TrophyBadge),
            ),
          );
          expect(afterPresenceTrophy.shape, TrophyShape.ketupat);
          expect(afterPresenceTrophy.achieved, isTrue);
          expect(afterPresenceTrophy.size, greaterThanOrEqualTo(44.0));
          expect(afterKhatamTrophy.shape, TrophyShape.ketupatKhatam);
          expect(afterKhatamTrophy.achieved, isTrue);
          expect(afterKhatamTrophy.size, greaterThanOrEqualTo(44.0));
          expect(find.text('Atur ulang ke Ramadan'), findsOneWidget);
          expect(find.text('RAMADAN 1448 H'), findsNWidgets(2));
          expect(
            find.byKey(RamadanBannerIllustration.illustrationKey),
            findsNothing,
          );
          expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(closeFinder);
          await tester.pumpAndSettle();
          expect(duringFinder, findsNothing);

          RamadanPlannerContextBanner.resetDismissed();
          await tester.pumpAndSettle();
          expect(duringFinder, findsOneWidget);

          await tester.scrollUntilVisible(
            ctaFinder,
            160.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(tester.getSize(ctaFinder).height, greaterThanOrEqualTo(48.0));
          await tester.tap(ctaFinder);
          await tester.pumpAndSettle();
          expect(adjustTapped, 1);
          expect(scrollController.offset, greaterThan(0.0));
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'duringRamadan di KhatamPlanPage menampilkan banner Alhamdulillah + tanggal + badge + ilustrasi + tombol close menyembunyikan dan resetDismissed memunculkan lagi pada ${brightness.name}',
        (tester) async {
          _configureNarrowViewport(tester, size: const Size(540.0, 900.0));
          RamadanPreviewMode.instance.setEnabled(true);

          final planBloc = _MockKhatamPlanBloc();
          final haidCubit = _MockHaidCubit();
          final localeCubit = _MockLocaleCubit();

          whenListen(
            planBloc,
            const Stream<KhatamPlanState>.empty(),
            initialState: _sampleLoadedPlanState(
              id: 'plan-during',
              startDate: DateTime(2027, 2, 8),
              targetDate: DateTime(2027, 3, 9),
            ),
          );
          whenListen(
            haidCubit,
            const Stream<HaidState>.empty(),
            initialState: const HaidState(),
          );
          whenListen(
            localeCubit,
            const Stream<AppLanguage>.empty(),
            initialState: AppLanguage.id,
          );
          addTearDown(() async {
            await planBloc.close();
            await haidCubit.close();
            await localeCubit.close();
          });

          await tester.pumpWidget(
            MultiBlocProvider(
              providers: [
                BlocProvider<KhatamPlanBloc>.value(value: planBloc),
                BlocProvider<HaidCubit>.value(value: haidCubit),
                BlocProvider<LocaleCubit>.value(value: localeCubit),
              ],
              child: _buildRamadanShellApp(
                routeName: AppRouter.planPath,
                brightness: brightness,
                textScale: 1.0,
                child: const KhatamPlanPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final duringFinder = find.byKey(
            RamadanPlannerContextBanner.duringBannerKey,
          );
          final closeFinder = find.byKey(
            RamadanPlannerContextBanner.closeButtonKey,
          );

          expect(duringFinder, findsOneWidget);
          expect(
            find.byKey(RamadanPlannerContextBanner.afterBannerKey),
            findsNothing,
          );
          expect(
            find.byKey(RamadanPlannerContextBanner.adjustCtaKey),
            findsNothing,
          );
          expect(
            find.text('Alhamdulillah, targetmu akan khatam di bulan Ramadan'),
            findsOneWidget,
          );
          expect(
            find.text(
              'Jaga ritme tilawahmu — satu halaman hari ini tetap berarti. Semoga istiqamah sampai 30 juz.',
            ),
            findsOneWidget,
          );
          expect(find.text('Target khatam: 9 Mar 2027'), findsOneWidget);
          expect(find.text('Khatam Ramadan 1448 H'), findsOneWidget);
          expect(
            find.descendant(
              of: duringFinder,
              matching: find.byKey(RamadanPlannerContextBanner.khatamBadgeKey),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: duringFinder,
              matching: find.text('RAMADAN 1448 H'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: duringFinder,
              matching: find.byKey(RamadanBannerIllustration.illustrationKey),
            ),
            findsNothing,
          );
          expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);

          final duringBadgeFinder = find.descendant(
            of: duringFinder,
            matching: find.byType(TrophyBadge),
          );
          final duringBadge = tester.widget<TrophyBadge>(duringBadgeFinder);
          expect(duringBadge.shape, TrophyShape.ketupatKhatam);
          expect(duringBadge.achieved, isTrue);
          expect(duringBadge.size, greaterThanOrEqualTo(44.0));
          expect(
            tester.getSize(duringBadgeFinder).width,
            greaterThanOrEqualTo(44.0),
          );

          expect(closeFinder, findsOneWidget);
          expect(tester.getSize(closeFinder).width, greaterThanOrEqualTo(48.0));
          expect(
            tester.getSize(closeFinder).height,
            greaterThanOrEqualTo(48.0),
          );
          expect(find.byTooltip('Tutup'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(closeFinder);
          await tester.pumpAndSettle();

          expect(duringFinder, findsNothing);
          expect(
            find.byKey(RamadanPlannerContextBanner.bannerKey),
            findsNothing,
          );
          expect(tester.takeException(), isNull);

          RamadanPlannerContextBanner.resetDismissed();
          await tester.pumpAndSettle();

          expect(duringFinder, findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'afterRamadan di KhatamPlanPage menampilkan subteks penyemangat + ringkasan 1 baris + dua TrophyBadge besar + ilustrasi + pill CTA >=48dp membuka EditPlanSheet pada ${brightness.name}',
        (tester) async {
          _configureNarrowViewport(tester, size: const Size(540.0, 900.0));
          RamadanPreviewMode.instance.setEnabled(true);

          final planBloc = _MockKhatamPlanBloc();
          final haidCubit = _MockHaidCubit();
          final localeCubit = _MockLocaleCubit();

          whenListen(
            planBloc,
            const Stream<KhatamPlanState>.empty(),
            initialState: _sampleLoadedPlanState(
              id: 'plan-after',
              startDate: DateTime(2027, 2, 8),
              targetDate: DateTime(2027, 4, 15),
            ),
          );
          whenListen(
            haidCubit,
            const Stream<HaidState>.empty(),
            initialState: const HaidState(),
          );
          whenListen(
            localeCubit,
            const Stream<AppLanguage>.empty(),
            initialState: AppLanguage.id,
          );
          addTearDown(() async {
            await planBloc.close();
            await haidCubit.close();
            await localeCubit.close();
          });

          await tester.pumpWidget(
            MultiBlocProvider(
              providers: [
                BlocProvider<KhatamPlanBloc>.value(value: planBloc),
                BlocProvider<HaidCubit>.value(value: haidCubit),
                BlocProvider<LocaleCubit>.value(value: localeCubit),
              ],
              child: _buildRamadanShellApp(
                routeName: AppRouter.planPath,
                brightness: brightness,
                textScale: 1.0,
                child: const KhatamPlanPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final afterFinder = find.byKey(
            RamadanPlannerContextBanner.afterBannerKey,
          );
          final ctaFinder = find.byKey(
            RamadanPlannerContextBanner.adjustCtaKey,
          );

          expect(afterFinder, findsOneWidget);
          expect(
            find.byKey(RamadanPlannerContextBanner.duringBannerKey),
            findsNothing,
          );
          expect(
            find.byKey(RamadanPlannerContextBanner.closeButtonKey),
            findsNothing,
          );
          expect(find.text('Khatammu masih setelah Ramadan'), findsOneWidget);
          expect(
            find.text(
              'Atur ulang agar khatam di akhir Ramadan, atau tetap bangun kebiasaan tilawah di Ramadan dan raih lencana Ramadan 1448 H.',
            ),
            findsOneWidget,
          );
          expect(
            find.text(
              'Target sekarang 15 Apr 2027 · akhir Ramadan 10 Mar 2027',
            ),
            findsOneWidget,
          );
          expect(find.text('Ramadan 1448 H'), findsOneWidget);
          expect(find.text('Khatam Ramadan 1448 H'), findsOneWidget);
          expect(find.text('Atur ulang ke Ramadan'), findsOneWidget);
          expect(
            find.descendant(
              of: afterFinder,
              matching: find.text('RAMADAN 1448 H'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: afterFinder,
              matching: find.byKey(RamadanBannerIllustration.illustrationKey),
            ),
            findsNothing,
          );
          expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);

          final presenceBadgeFinder = find.descendant(
            of: find.descendant(
              of: afterFinder,
              matching: find.byKey(
                RamadanPlannerContextBanner.presenceBadgeKey,
              ),
            ),
            matching: find.byType(TrophyBadge),
          );
          final khatamBadgeFinder = find.descendant(
            of: find.descendant(
              of: afterFinder,
              matching: find.byKey(RamadanPlannerContextBanner.khatamBadgeKey),
            ),
            matching: find.byType(TrophyBadge),
          );
          final badges = tester
              .widgetList<TrophyBadge>(
                find.descendant(
                  of: afterFinder,
                  matching: find.byType(TrophyBadge),
                ),
              )
              .toList();
          expect(badges.length, 2);
          final presenceTrophy = tester.widget<TrophyBadge>(
            presenceBadgeFinder,
          );
          final khatamTrophy = tester.widget<TrophyBadge>(khatamBadgeFinder);
          expect(presenceTrophy.shape, TrophyShape.ketupat);
          expect(presenceTrophy.achieved, isTrue);
          expect(presenceTrophy.size, greaterThanOrEqualTo(44.0));
          expect(
            tester.getSize(presenceBadgeFinder).width,
            greaterThanOrEqualTo(44.0),
          );
          expect(khatamTrophy.shape, TrophyShape.ketupatKhatam);
          expect(khatamTrophy.achieved, isTrue);
          expect(khatamTrophy.size, greaterThanOrEqualTo(44.0));
          expect(
            tester.getSize(khatamBadgeFinder).width,
            greaterThanOrEqualTo(44.0),
          );

          expect(ctaFinder, findsOneWidget);
          expect(tester.getSize(ctaFinder).height, greaterThanOrEqualTo(48.0));
          expect(tester.takeException(), isNull);

          await tester.scrollUntilVisible(
            ctaFinder,
            120.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(ctaFinder);
          await tester.pumpAndSettle();

          expect(find.byType(EditPlanSheet), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'perubahan targetDate plan mengubah kondisi banner (after -> during -> dismiss -> targetDate baru muncul lagi) dan callback fallback membuka create plan Ramadan',
      (tester) async {
        _configureNarrowViewport(tester, size: const Size(400.0, 860.0));
        RamadanPreviewMode.instance.setEnabled(true);

        var customAdjusted = 0;
        final afterPlan = KhatamPlan(
          id: 'plan-dynamic',
          name: 'Khatam Dinamis',
          startDate: DateTime(2027, 2, 8),
          targetDate: DateTime(2027, 4, 20),
        );
        final duringPlanA = afterPlan.copyWith(
          targetDate: DateTime(2027, 3, 10),
        );
        final duringPlanB = afterPlan.copyWith(
          targetDate: DateTime(2027, 3, 5),
        );
        final outsidePlan = afterPlan.copyWith(
          startDate: DateTime(2027, 3, 20),
          targetDate: DateTime(2027, 4, 20),
        );

        await tester.pumpWidget(
          _buildRamadanShellApp(
            textScale: 1.0,
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: RamadanPlannerContextBanner(
                  plan: afterPlan,
                  onAdjustPlan: () => customAdjusted++,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsOneWidget,
        );
        await tester.tap(find.byKey(RamadanPlannerContextBanner.adjustCtaKey));
        await tester.pumpAndSettle();
        expect(customAdjusted, 1);

        await tester.pumpWidget(
          _buildRamadanShellApp(
            textScale: 1.0,
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: RamadanPlannerContextBanner(plan: duringPlanA),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsOneWidget,
        );
        expect(find.text('Target khatam: 10 Mar 2027'), findsOneWidget);

        await tester.tap(
          find.byKey(RamadanPlannerContextBanner.closeButtonKey),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsNothing,
        );

        await tester.pumpWidget(
          _buildRamadanShellApp(
            textScale: 1.0,
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: RamadanPlannerContextBanner(plan: duringPlanB),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsOneWidget,
        );
        expect(find.text('Target khatam: 5 Mar 2027'), findsOneWidget);

        await tester.pumpWidget(
          _buildRamadanShellApp(
            textScale: 1.0,
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: RamadanPlannerContextBanner(plan: outsidePlan),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(RamadanPlannerContextBanner.bannerKey), findsNothing);

        final fallbackPlanBloc = _MockKhatamPlanBloc();
        whenListen(
          fallbackPlanBloc,
          const Stream<KhatamPlanState>.empty(),
          initialState: KhatamPlanEmpty(),
        );
        String? navigatedLocation;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: RamadanPlannerContextBanner(plan: afterPlan),
                ),
              ),
            ),
            GoRoute(
              path: AppRouter.createPlanPath,
              builder: (context, state) {
                navigatedLocation = state.uri.toString();
                return const Scaffold(body: Text('CREATE_RAMADAN_DEST'));
              },
            ),
          ],
        );
        addTearDown(() async {
          router.dispose();
          await fallbackPlanBloc.close();
        });

        await tester.pumpWidget(
          BlocProvider<KhatamPlanBloc>.value(
            value: fallbackPlanBloc,
            child: MaterialApp.router(
              routerConfig: router,
              locale: const Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: RamadanTheme.themeFor(QurafyTheme.light),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(RamadanPlannerContextBanner.adjustCtaKey));
        await tester.pumpAndSettle();

        expect(find.text('CREATE_RAMADAN_DEST'), findsOneWidget);
        expect(navigatedLocation, '${AppRouter.createPlanPath}?ramadan=1');
      },
    );

    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'KhatamPlanPage aktif dengan 3 ikon AppBar mempertahankan posisi normal tanpa geser, ornamen kiri berada di bawah AppBar, dan menu aksi dapat di-tap pada ${brightness.name}',
        (tester) async {
          _configureNarrowViewport(tester, size: const Size(540.0, 900.0));

          final planBloc = _MockKhatamPlanBloc();
          final haidCubit = _MockHaidCubit();
          final localeCubit = _MockLocaleCubit();

          whenListen(
            planBloc,
            const Stream<KhatamPlanState>.empty(),
            initialState: _sampleLoadedPlanState(
              id: 'plan-320-actions',
              startDate: DateTime(2027, 2, 8),
              targetDate: DateTime(2027, 3, 9),
            ),
          );
          whenListen(
            haidCubit,
            const Stream<HaidState>.empty(),
            initialState: const HaidState(),
          );
          whenListen(
            localeCubit,
            const Stream<AppLanguage>.empty(),
            initialState: AppLanguage.id,
          );
          addTearDown(() async {
            await planBloc.close();
            await haidCubit.close();
            await localeCubit.close();
          });

          await tester.pumpWidget(
            MultiBlocProvider(
              providers: [
                BlocProvider<KhatamPlanBloc>.value(value: planBloc),
                BlocProvider<HaidCubit>.value(value: haidCubit),
                BlocProvider<LocaleCubit>.value(value: localeCubit),
              ],
              child: _buildRamadanShellApp(
                routeName: AppRouter.planPath,
                brightness: brightness,
                textScale: 1.0,
                child: const KhatamPlanPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final calendarActionFinder = find.byIcon(LucideIcons.calendarDays);
          final archiveActionFinder = find.byIcon(LucideIcons.archive);
          final moreActionFinder = find.byIcon(LucideIcons.moreVertical);
          expect(calendarActionFinder, findsOneWidget);
          expect(archiveActionFinder, findsOneWidget);
          expect(moreActionFinder, findsOneWidget);

          final calendarRectOff = tester.getRect(calendarActionFinder);
          final archiveRectOff = tester.getRect(archiveActionFinder);
          final moreRectOff = tester.getRect(moreActionFinder);

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          final ornamentFinder = find.byKey(RamadanRouteSurface.topOrnamentKey);
          expect(ornamentFinder, findsOneWidget);
          expect(
            find.byKey(
              RamadanTopOrnament.keyForVariant(
                RamadanTopOrnamentVariant.planner,
              ),
            ),
            findsOneWidget,
          );
          final ornamentRect = tester.getRect(ornamentFinder);
          final appBarRect = tester.getRect(find.byType(AppBar));
          expect(ornamentRect.left, greaterThanOrEqualTo(0.0));
          expect(ornamentRect.left, lessThanOrEqualTo(40.0));
          expect(ornamentRect.right, lessThanOrEqualTo(120.0));
          expect(ornamentRect.top, greaterThanOrEqualTo(kToolbarHeight));
          expect(ornamentRect.bottom, lessThanOrEqualTo(kToolbarHeight + 80.0));

          final calendarRectOn = tester.getRect(calendarActionFinder);
          final archiveRectOn = tester.getRect(archiveActionFinder);
          final moreRectOn = tester.getRect(moreActionFinder);
          expect(calendarRectOn, calendarRectOff);
          expect(archiveRectOn, archiveRectOff);
          expect(moreRectOn, moreRectOff);
          expect(ornamentRect.overlaps(appBarRect), isFalse);
          expect(ornamentRect.overlaps(calendarRectOn), isFalse);
          expect(ornamentRect.overlaps(archiveRectOn), isFalse);
          expect(ornamentRect.overlaps(moreRectOn), isFalse);
          expect(tester.takeException(), isNull);

          await tester.tap(moreActionFinder);
          await tester.pumpAndSettle();
          expect(find.text('Ubah target selesai'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
