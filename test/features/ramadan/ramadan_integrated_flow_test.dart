import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' hide State;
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
            findsNothing,
          );
          expect(find.byKey(RamadanRouteSurface.baseColorKey), findsOneWidget);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);
          expect(find.byKey(const ValueKey('ramadan_twinkle_backdrop')), findsNothing);
          expect(
            find.byKey(RamadanRouteSurface.topOrnamentKey),
            findsNothing,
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
          expect(find.byKey(const ValueKey('ramadan_twinkle_backdrop')), findsNothing);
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
            findsNothing,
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
            findsNothing,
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

  group('RamadanPlannerContextBanner overlay di KhatamPlanPage', () {
    Future<void> pumpPlannerPage(
      WidgetTester tester, {
      required String id,
      required DateTime startDate,
      required DateTime targetDate,
      Brightness brightness = Brightness.light,
    }) async {
      final planBloc = _MockKhatamPlanBloc();
      final haidCubit = _MockHaidCubit();
      final localeCubit = _MockLocaleCubit();
      whenListen(
        planBloc,
        const Stream<KhatamPlanState>.empty(),
        initialState: _sampleLoadedPlanState(
          id: id,
          startDate: startDate,
          targetDate: targetDate,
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
    }

    testWidgets(
      'empty state tidak menampilkan overlay Ramadan baik saat preview nonaktif maupun aktif',
      (tester) async {
        _configureNarrowViewport(tester);
        final planBloc = _MockKhatamPlanBloc();
        final haidCubit = _MockHaidCubit();
        final localeCubit = _MockLocaleCubit();
        whenListen(
          planBloc,
          const Stream<KhatamPlanState>.empty(),
          initialState: const KhatamPlanEmpty(),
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
              textScale: 1.0,
              child: const KhatamPlanPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsNothing,
        );
        RamadanPreviewMode.instance.setEnabled(true);
        await tester.pumpAndSettle();
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsNothing,
        );
        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'plan khatam di bulan Ramadan menampilkan overlay dengan 2 lencana horizontal besar, switch dummy ganti varian, dan tombol mulai perjalanan menutup permanen',
      (tester) async {
        _configureNarrowViewport(tester, size: const Size(540.0, 900.0));
        RamadanPreviewMode.instance.setEnabled(true);
        RamadanPlannerContextBanner.resetDismissed();

        await pumpPlannerPage(
          tester,
          id: 'plan-overlay-during',
          startDate: DateTime(2027, 2, 8),
          targetDate: DateTime(2027, 3, 9),
        );

        final duringFinder = find.byKey(
          RamadanPlannerContextBanner.duringBannerKey,
        );
        expect(duringFinder, findsOneWidget);
        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsNothing,
        );
        expect(find.text('Dapatkan lencana eksklusif Ramadan 2027'), findsOneWidget);
        expect(find.text('Khatam saat Ramadan'), findsOneWidget);
        expect(
          find.text(
            'Alhamdulillah, lanjutan khatammu akan khatam di Ramadan',
          ),
          findsOneWidget,
        );
        expect(find.text('Mulai perjalanan'), findsOneWidget);
        expect(
          find.byKey(RamadanPlannerContextBanner.closeButtonKey),
          findsOneWidget,
        );
        expect(
          find.byKey(RamadanPlannerContextBanner.dummySwitchKey),
          findsOneWidget,
        );
        expect(
          find.byKey(RamadanPlannerContextBanner.startJourneyKey),
          findsOneWidget,
        );

        final presenceFinder = find.byKey(
          RamadanPlannerContextBanner.presenceBadgeKey,
        );
        final khatamFinder = find.byKey(
          RamadanPlannerContextBanner.khatamBadgeKey,
        );
        expect(presenceFinder, findsOneWidget);
        expect(khatamFinder, findsOneWidget);
        final presenceRect = tester.getRect(presenceFinder);
        final khatamRect = tester.getRect(khatamFinder);
        expect(presenceRect.left, lessThan(khatamRect.left));
        expect((presenceRect.top - khatamRect.top).abs(), lessThan(1.0));
        expect(presenceRect.width, greaterThanOrEqualTo(88.0));
        expect(khatamRect.width, greaterThanOrEqualTo(88.0));
        final rowCenter = (presenceRect.left + khatamRect.right) / 2;
        expect((rowCenter - 270.0).abs(), lessThanOrEqualTo(12.0));
        final trophySizes = tester
            .widgetList<TrophyBadge>(
              find.descendant(
                of: duringFinder,
                matching: find.byType(TrophyBadge),
              ),
            )
            .map((t) => t.size)
            .toList();
        expect(trophySizes.length, 2);
        expect(trophySizes.every((size) => size >= 80.0), isTrue);

        await tester.tap(
          find.byKey(RamadanPlannerContextBanner.dummySwitchKey),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsOneWidget,
        );
        expect(duringFinder, findsNothing);
        expect(find.text('Khatam setelah Ramadan'), findsOneWidget);
        expect(
          find.text(
            'Target khatammu saat ini masih lewat dari Ramadan. Lebih baik atur ulang agar khatam pas di akhir Ramadan.',
          ),
          findsOneWidget,
        );
        expect(presenceFinder, findsOneWidget);
        expect(khatamFinder, findsOneWidget);

        await tester.tap(
          find.byKey(RamadanPlannerContextBanner.dummySwitchKey),
        );
        await tester.pumpAndSettle();
        expect(duringFinder, findsOneWidget);

        await tester.tap(
          find.byKey(RamadanPlannerContextBanner.startJourneyKey),
        );
        await tester.pumpAndSettle();
        expect(duringFinder, findsNothing);
        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'plan khatam lewat Ramadan menampilkan overlay 1 lencana, switch dummy ganti ke varian Ramadan, dan tombol close menutup permanen',
      (tester) async {
        _configureNarrowViewport(tester, size: const Size(540.0, 900.0));
        RamadanPreviewMode.instance.setEnabled(true);
        RamadanPlannerContextBanner.resetDismissed();

        await pumpPlannerPage(
          tester,
          id: 'plan-overlay-after',
          startDate: DateTime(2027, 2, 8),
          targetDate: DateTime(2027, 4, 15),
        );

        final afterFinder = find.byKey(
          RamadanPlannerContextBanner.afterBannerKey,
        );
        expect(afterFinder, findsOneWidget);
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsNothing,
        );
        expect(find.text('Dapatkan lencana eksklusif Ramadan 2027'), findsOneWidget);
        expect(find.text('Khatam setelah Ramadan'), findsOneWidget);
        expect(
          find.text(
            'Target khatammu saat ini masih lewat dari Ramadan. Lebih baik atur ulang agar khatam pas di akhir Ramadan.',
          ),
          findsOneWidget,
        );
        expect(find.text('Mulai perjalanan'), findsOneWidget);
        expect(find.text('Atur ulang khatam'), findsOneWidget);
        expect(
          find.byKey(RamadanPlannerContextBanner.adjustKhatamKey),
          findsOneWidget,
        );
        expect(
          find.byKey(RamadanPlannerContextBanner.presenceBadgeKey),
          findsOneWidget,
        );
        expect(
          find.byKey(RamadanPlannerContextBanner.khatamBadgeKey),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: afterFinder,
            matching: find.byType(TrophyBadge),
          ),
          findsNWidgets(2),
        );

        await tester.tap(
          find.byKey(RamadanPlannerContextBanner.dummySwitchKey),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsOneWidget,
        );
        expect(afterFinder, findsNothing);
        expect(
          find.byKey(RamadanPlannerContextBanner.khatamBadgeKey),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(RamadanPlannerContextBanner.closeButtonKey),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsNothing,
        );
        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'overlay tidak muncul lagi setelah ditutup, resetDismissed memunculkannya lagi, dan aksi AppBar tetap normal',
      (tester) async {
        _configureNarrowViewport(tester, size: const Size(540.0, 900.0));
        RamadanPlannerContextBanner.resetDismissed();
        RamadanPreviewMode.instance.setEnabled(false);

        await pumpPlannerPage(
          tester,
          id: 'plan-overlay-persist',
          startDate: DateTime(2027, 2, 8),
          targetDate: DateTime(2027, 3, 9),
        );

        final calendarAction = find.byIcon(LucideIcons.calendarDays);
        final archiveAction = find.byIcon(LucideIcons.archive);
        final moreAction = find.byIcon(LucideIcons.moreVertical);
        expect(calendarAction, findsOneWidget);
        expect(archiveAction, findsOneWidget);
        expect(moreAction, findsOneWidget);
        final archiveRectOff = tester.getRect(archiveAction);

        RamadanPreviewMode.instance.setEnabled(true);
        await tester.pumpAndSettle();
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(RamadanPlannerContextBanner.startJourneyKey),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsNothing,
        );

        final archiveRectOn = tester.getRect(archiveAction);
        expect(archiveRectOn, archiveRectOff);
        await tester.tap(moreAction);
        await tester.pumpAndSettle();
        expect(find.text('Ubah target selesai'), findsOneWidget);
        await tester.tapAt(const Offset(10.0, 10.0));
        await tester.pumpAndSettle();

        RamadanPreviewMode.instance.setEnabled(false);
        await tester.pumpAndSettle();
        RamadanPreviewMode.instance.setEnabled(true);
        await tester.pumpAndSettle();
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsNothing,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        RamadanPreviewMode.instance.setEnabled(false);
        RamadanPlannerContextBanner.resetDismissed();
        await pumpPlannerPage(
          tester,
          id: 'plan-overlay-persist',
          startDate: DateTime(2027, 2, 8),
          targetDate: DateTime(2027, 3, 9),
        );
        RamadanPreviewMode.instance.setEnabled(true);
        await tester.pumpAndSettle();
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'tombol Atur ulang khatam membuka halaman kalender di overlay: kalender dibatasi sampai H-1 akhir Ramadan, bisa pilih tanggal, kembali, dan simpan',
      (tester) async {
        _configureNarrowViewport(tester, size: const Size(540.0, 900.0));
        RamadanPreviewMode.instance.setEnabled(true);
        RamadanPlannerContextBanner.resetDismissed();

        await pumpPlannerPage(
          tester,
          id: 'plan-overlay-calendar',
          startDate: DateTime(2027, 2, 8),
          targetDate: DateTime(2027, 4, 15),
        );

        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(RamadanPlannerContextBanner.adjustKhatamKey),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('ramadan_planner_adjust_page')),
          findsOneWidget,
        );
        expect(find.text('Atur ulang target'), findsOneWidget);
        expect(find.text('Maret 2027'), findsOneWidget);
        expect(find.text('Ringkasan target'), findsOneWidget);
        expect(find.text('Target harian'), findsOneWidget);
        expect(find.textContaining('halaman/hari'), findsOneWidget);
        expect(find.text('Jika dibagi 2 sesi'), findsOneWidget);
        expect(find.textContaining('halaman/sesi'), findsOneWidget);

        final maxAllowedDay = find.byKey(
          const ValueKey('ramadan_planner_calendar_day_2027-03-09'),
        );
        final afterMaxDay = find.byKey(
          const ValueKey('ramadan_planner_calendar_day_2027-03-10'),
        );
        expect(maxAllowedDay, findsOneWidget);
        expect(afterMaxDay, findsOneWidget);
        expect(tester.widget<InkResponse>(afterMaxDay).onTap, isNull);

        final pickedDay = find.byKey(
          const ValueKey('ramadan_planner_calendar_day_2027-03-05'),
        );
        await tester.ensureVisible(pickedDay);
        await tester.tap(pickedDay);
        await tester.pumpAndSettle();
        expect(find.text('Target khatam: 5 Mar 2027'), findsOneWidget);

        await tester.tap(
          find.byKey(RamadanPlannerContextBanner.backButtonKey),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(RamadanPlannerContextBanner.adjustKhatamKey),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('ramadan_planner_calendar_day_2027-03-05')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(RamadanPlannerContextBanner.saveTargetKey),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(RamadanPlannerContextBanner.afterBannerKey),
          findsNothing,
        );
        expect(
          find.byKey(RamadanPlannerContextBanner.duringBannerKey),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
