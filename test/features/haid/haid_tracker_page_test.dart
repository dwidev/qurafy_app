import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/cards/qf_plan_surface.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import 'package:qurafy_app/features/haid/domain/entities/haid_pause.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_summary.dart';
import 'package:qurafy_app/features/haid/presentation/services/haid_notification_center.dart';
import 'package:qurafy_app/features/haid/domain/usecases/end_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/create_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/delete_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/activate_haid_tracker_use_case.dart';
import 'package:qurafy_app/features/settings/domain/usecases/get_settings_use_case.dart';
import 'package:qurafy_app/features/settings/domain/usecases/update_settings_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/get_haid_periods_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/get_haid_summary_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/update_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/presentation/bloc/haid_cubit.dart';
import 'package:qurafy_app/features/haid/presentation/pages/haid_tracker_page.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';
import 'package:qurafy_app/features/haid/presentation/widgets/haid_home_banner.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/features/haid/presentation/widgets/haid_prompt_overlay.dart';
import 'package:qurafy_app/features/haid/presentation/widgets/haid_quran_notice.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import 'fake_haid_repository.dart';

class _MockHaidNotificationCenter extends Mock
    implements HaidNotificationCenter {}

class _MockKhatamPlanBloc extends Mock implements KhatamPlanBloc {}

HaidCubit createHaidCubit(FakeHaidRepository repository) {
  final notificationCenter = _MockHaidNotificationCenter();
  when(() => notificationCenter.endedEarly(language: any(named: 'language')))
      .thenAnswer((_) async {});
  return HaidCubit(
    GetHaidPeriodsUseCase(repository),
    GetHaidSummaryUseCase(repository),
    CreateHaidPeriodUseCase(repository),
    UpdateHaidPeriodUseCase(repository),
    DeleteHaidPeriodUseCase(repository),
    ActivateHaidTrackerUseCase(
      GetSettingsUseCase(FakeHaidSettingsRepository()),
      UpdateSettingsUseCase(FakeHaidSettingsRepository()),
      CreateHaidPeriodUseCase(repository),
    ),
    EndHaidPeriodUseCase(repository),
    notificationCenter,
  );
}

Widget _wrap(
  Widget child, {
  double textScale = 1.0,
  bool disableAnimations = false,
  bool dark = false,
  Locale locale = const Locale('id'),
  KhatamPlanBloc? planBloc,
}) {
  return MultiBlocProvider(
    providers: [
      if (planBloc != null) BlocProvider<KhatamPlanBloc>.value(value: planBloc),
      BlocProvider<SettingsBloc>(
        create: (_) {
          final fakeSettings = FakeHaidSettingsRepository();
          return SettingsBloc(
            GetSettingsUseCase(fakeSettings),
            UpdateSettingsUseCase(fakeSettings),
          )..add(LoadSettingsEvent());
        },
      ),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: dark ? QurafyTheme.dark : QurafyTheme.light,
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: inner!,
      ),
      home: child,
    ),
  );
}

void main() {
  late FakeHaidRepository repository;
  late HaidCubit cubit;

  setUp(() async {
    repository = FakeHaidRepository();
    final now = DateTime.now();
    repository.seedCompleted(
      now.subtract(const Duration(days: 38)),
      now.subtract(const Duration(days: 33)),
    );
    repository.seedCompleted(
      now.subtract(const Duration(days: 10)),
      now.subtract(const Duration(days: 5)),
    );
    final today = DateTime(now.year, now.month, now.day);
    repository.summary = HaidSummary(
      completedPeriods: 2,
      averageCycleDays: 28,
      averagePeriodDays: 6,
      predictedStartFrom: today.add(const Duration(days: 18)),
      predictedStartTo: today.add(const Duration(days: 22)),
    );
    cubit = createHaidCubit(repository);
    cubit.applySettings(enabled: true, quranNoticeEnabled: true);
    await cubit.load();
  });

  tearDown(() => cubit.close());

  group('HaidTrackerPage', () {
    testWidgets(
      'inactive state uses neutral Qurafy surfaces with concise start button, calendar, and chronicle cards',
      (tester) async {
        await tester.pumpWidget(_wrap(HaidTrackerPage(cubit: cubit)));
        await tester.pumpAndSettle();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, QurafyColors.light.paper);

        final heroSurface = tester.widget<QfSurfaceCard>(
          find.byType(QfSurfaceCard).first,
        );
        expect(heroSurface.gradient, isNull);
        expect(heroSurface.border, isNull);

        expect(find.text('Tidak sedang haid'), findsOneWidget);
        expect(find.text('Mulai haid'), findsOneWidget);
        expect(find.text('Durasi haid'), findsOneWidget);
        expect(find.text('Kalender siklus'), findsOneWidget);
        expect(
          find.textContaining('Perkiraan haid berikutnya'),
          findsOneWidget,
        );
        expect(find.byType(QfPlanSurface), findsNothing);
        expect(find.byType(Switch), findsNothing);

        await tester.scrollUntilVisible(find.text('Catatan siklus'), 150.0);
        expect(find.text('Catatan siklus'), findsOneWidget);
        expect(find.text('2 tercatat'), findsOneWidget);
        expect(find.text('Jarak 28 hari'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Notifikasi & bacaan'),
          150.0,
        );
        expect(find.textContaining('Data siklus disimpan'), findsNothing);
        expect(find.textContaining('tersinkronisasi'), findsNothing);
        expect(
          find.textContaining('hanya disimpan di perangkat'),
          findsNothing,
        );
      },
    );

    testWidgets('failed load shows error state with working retry', (
      tester,
    ) async {
      final failingRepository = FakeHaidRepository()..fail = true;
      final failingCubit = createHaidCubit(failingRepository)
        ..applySettings(enabled: true, quranNoticeEnabled: true);
      addTearDown(failingCubit.close);

      await tester.pumpWidget(_wrap(HaidTrackerPage(cubit: failingCubit)));
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat data haid'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);

      failingRepository.fail = false;
      failingRepository.seedCompleted(
        DateTime.now().subtract(const Duration(days: 10)),
        DateTime.now().subtract(const Duration(days: 5)),
      );
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat data haid'), findsNothing);
      expect(find.text('Tidak sedang haid'), findsOneWidget);
    });

    testWidgets(
      'starting period switches to Qurafy dark QfPlanSurface hero, pause tags, and concise end button',
      (tester) async {
        await tester.pumpWidget(_wrap(HaidTrackerPage(cubit: cubit)));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mulai haid'));
        await tester.pumpAndSettle();

        expect(find.byType(QfPlanSurface), findsOneWidget);
        expect(
          find.byKey(const ValueKey('haid_active_plan_surface')),
          findsOneWidget,
        );
        expect(find.text('Sedang haid'), findsOneWidget);
        expect(find.text('Jeda aktif'), findsOneWidget);
        expect(find.text('Hari ke-1'), findsOneWidget);
        expect(find.text('Salat dijeda'), findsOneWidget);
        expect(find.text('Khatam dijeda'), findsOneWidget);
        expect(find.text('Selesai haid'), findsOneWidget);
        expect(find.text('Mulai dicatat'), findsOneWidget);
      },
    );

    testWidgets(
      'ending period returns to light hero and appends chronicle card',
      (tester) async {
        repository.seedActive(DateTime.now().subtract(const Duration(days: 2)));
        await cubit.load();
        await tester.pumpWidget(_wrap(HaidTrackerPage(cubit: cubit)));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Selesai haid'));
        await tester.pumpAndSettle();
        expect(find.text('Atur target khatam'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('haid_finish_option_keep')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('haid_finish_confirm_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey('haid_finish_confirm_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(QfPlanSurface), findsNothing);
        expect(
          find.byKey(const ValueKey('haid_active_plan_surface')),
          findsNothing,
        );
        expect(find.text('Tidak sedang haid'), findsOneWidget);

        await tester.scrollUntilVisible(find.text('3 tercatat'), 150.0);
        expect(find.text('3 hari'), findsOneWidget);
        expect(find.text('3 tercatat'), findsOneWidget);
      },
    );

    testWidgets(
      'mulai dan selesai haid di hari yang sama membatalkan periode tanpa dialog target',
      (tester) async {
        await tester.pumpWidget(_wrap(HaidTrackerPage(cubit: cubit)));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mulai haid'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Selesai haid'));
        await tester.pumpAndSettle();

        expect(find.text('Atur target khatam'), findsNothing);
        expect(find.text('Tidak sedang haid'), findsOneWidget);
        expect(repository.periods, hasLength(2));
        expect(repository.events.contains('delete'), isTrue);
        expect(repository.events.contains('end'), isFalse);
      },
    );

    testWidgets(
      'tanpa rencana khatam aktif, selesai haid langsung tanpa dialog atur target',
      (tester) async {
        repository.seedActive(DateTime.now().subtract(const Duration(days: 2)));
        await cubit.load();
        final planBloc = _MockKhatamPlanBloc();
        when(() => planBloc.state).thenReturn(const KhatamPlanEmpty());
        when(() => planBloc.stream).thenAnswer((_) => const Stream.empty());

        await tester.pumpWidget(
          _wrap(HaidTrackerPage(cubit: cubit), planBloc: planBloc),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Selesai haid'));
        await tester.pumpAndSettle();

        expect(find.text('Atur target khatam'), findsNothing);
        expect(find.text('Tidak sedang haid'), findsOneWidget);
        expect(repository.lastPlanAdjustment, HaidPlanAdjustment.keep);
        expect(cubit.state.isActive, isFalse);
      },
    );

    testWidgets(
      'calendar navigates months and offers return-to-today control',
      (tester) async {
        await tester.pumpWidget(_wrap(HaidTrackerPage(cubit: cubit)));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(find.text('Kalender siklus'), 150.0);
        expect(find.byType(TextButton), findsNothing);

        await tester.tap(find.byTooltip('Bulan berikutnya'));
        await tester.pumpAndSettle();

        expect(find.widgetWithText(TextButton, 'Hari ini'), findsOneWidget);

        await tester.tap(find.widgetWithText(TextButton, 'Hari ini'));
        await tester.pumpAndSettle();

        expect(find.byType(TextButton), findsNothing);
      },
    );

    testWidgets(
      'preferences sheet uses green brand active switches and updates summary',
      (tester) async {
        await tester.pumpWidget(_wrap(HaidTrackerPage(cubit: cubit)));
        await tester.pumpAndSettle();

        expect(cubit.state.quranNoticeEnabled, isTrue);

        await tester.scrollUntilVisible(
          find.text('Notifikasi & bacaan'),
          180.0,
        );
        expect(find.text('Pemberitahuan bacaan aktif'), findsOneWidget);

        await tester.tap(find.text('Notifikasi & bacaan'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Data siklus disimpan'), findsNothing);
        expect(find.textContaining('tersinkronisasi'), findsNothing);

        final firstSwitch = tester.widget<Switch>(find.byType(Switch).first);
        expect(
          firstSwitch.trackColor?.resolve({WidgetState.selected}),
          QurafyColors.light.accent,
        );
        expect(
          firstSwitch.thumbColor?.resolve({WidgetState.selected}),
          QurafyColors.light.onAccent,
        );

        expect(
          find.byKey(const ValueKey('haid_pref_reminders_switch')),
          findsNothing,
        );
        expect(find.text('Ingatkan haid berikutnya'), findsNothing);

        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        expect(find.text('Pemberitahuan bacaan aktif'), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly in dark mode across inactive and active states',
      (tester) async {
        await tester.pumpWidget(
          _wrap(HaidTrackerPage(cubit: cubit), dark: true),
        );
        await tester.pumpAndSettle();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, QurafyColors.dark.paper);
        expect(tester.takeException(), isNull);
        expect(find.text('Tidak sedang haid'), findsOneWidget);

        await tester.tap(find.text('Mulai haid'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(QfPlanSurface), findsOneWidget);
        expect(
          find.byKey(const ValueKey('haid_active_plan_surface')),
          findsOneWidget,
        );
        expect(find.text('Sedang haid'), findsOneWidget);
      },
    );

    testWidgets('renders localized concise labels in English locale', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(HaidTrackerPage(cubit: cubit), locale: const Locale('en')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cycle tracker'), findsOneWidget);
      expect(find.text('Not on your cycle'), findsOneWidget);
      expect(find.text('Start period'), findsOneWidget);
      expect(find.text('Cycle calendar'), findsOneWidget);

      await tester.tap(find.text('Start period'));
      await tester.pumpAndSettle();

      expect(find.text('End period'), findsOneWidget);
    });

    testWidgets(
      'holds at 320dp with 1.3x text scale and reduced motion in both states',
      (tester) async {
        tester.view.physicalSize = const Size(320.0 * 2, 568.0 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _wrap(
            HaidTrackerPage(cubit: cubit),
            textScale: 1.3,
            disableAnimations: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Mulai haid'), findsOneWidget);

        await tester.ensureVisible(find.text('Mulai haid'));
        await tester.tap(find.text('Mulai haid'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Selesai haid'), findsOneWidget);
      },
    );
  });

  group('HaidHomeBanner', () {
    testWidgets('is invisible when no cycle is active', (tester) async {
      await tester.pumpWidget(
        _wrap(Scaffold(body: HaidHomeBanner(cubit: cubit))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Qadarullah, haid sedang berlangsung'), findsNothing);
      expect(find.byKey(const ValueKey('haid_home_banner_wave')), findsNothing);
    });

    testWidgets(
      'announces active haid with Qadarullah copy and animated rose wave',
      (tester) async {
        await tester.pumpWidget(
          _wrap(Scaffold(body: HaidHomeBanner(cubit: cubit))),
        );
        await tester.pumpAndSettle();

        await cubit.startToday();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.text('Qadarullah, haid sedang berlangsung'),
          findsOneWidget,
        );
        expect(
          find.text('Pengingat salat & rencana khatam dijeda'),
          findsOneWidget,
        );
        expect(find.text('Lihat'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('haid_home_banner_wave')),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets('respects reduce-motion and settles cleanly with static wave', (
      tester,
    ) async {
      await cubit.startToday();
      await tester.pumpWidget(
        _wrap(
          Scaffold(body: HaidHomeBanner(cubit: cubit)),
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Qadarullah, haid sedang berlangsung'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('haid_home_banner_wave')),
        findsOneWidget,
      );
    });
  });

  group('maybeShowHaidQuranNotice', () {
    testWidgets('shows toast every time reader opens while haid is active', (
      tester,
    ) async {
      await cubit.startToday();
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      maybeShowHaidQuranNotice(context, cubit: cubit),
                  child: const Text('open_reader'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open_reader'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('Kamu sedang haid.'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      expect(find.textContaining('Kamu sedang haid.'), findsNothing);

      await tester.tap(find.text('open_reader'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('Kamu sedang haid.'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      cubit.setQuranNoticeEnabled(false);

      await tester.tap(find.text('open_reader'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('Kamu sedang haid.'), findsNothing);
    });
  });

  group('HaidPromptOverlay', () {
    testWidgets('show() records not-yet answer without starting cycle', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      HaidPromptOverlay.show(context, cubit: cubit),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Hari ini mulai haid?'), findsOneWidget);

      await tester.tap(find.text('Belum'));
      await tester.pumpAndSettle();

      expect(cubit.state.isActive, isFalse);
      expect(cubit.state.isPromptDue, isFalse);
    });

    testWidgets('yes pauses the khatam plan through show()', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      HaidPromptOverlay.show(context, cubit: cubit),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, mulai haid'));
      await tester.pumpAndSettle();

      expect(cubit.state.isActive, isTrue);
      expect(cubit.state.isPlanPaused, isTrue);
      expect(cubit.state.isPromptDue, isFalse);
    });

    testWidgets('holds at 320dp with 1.3x text scale', (tester) async {
      tester.view.physicalSize = const Size(320.0 * 2, 568.0 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      HaidPromptOverlay.show(context, cubit: cubit),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          textScale: 1.3,
          disableAnimations: true,
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Hari ini mulai haid?'), findsOneWidget);
      expect(find.text('Ya, mulai haid'), findsOneWidget);
      expect(find.text('Belum'), findsOneWidget);
    });
  });
}
