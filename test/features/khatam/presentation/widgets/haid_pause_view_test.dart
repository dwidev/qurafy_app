import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/cards/qf_plan_surface.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/haid_pause_view.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _wrap(
  Widget child, {
  bool dark = false,
  Locale locale = const Locale('id'),
  double textScale = 1.0,
  bool disableAnimations = false,
}) {
  return MaterialApp(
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
    home: Scaffold(body: child),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id');
    await initializeDateFormatting('en');
  });

  final samplePlan = HaidPausePlanInfo(
    name: 'Khatam Ramadhan',
    completedDays: 12,
    totalDays: 30,
    progressPercentage: 40.0,
    targetDate: DateTime(2027, 1, 12),
  );

  final normalData = HaidPauseViewData(
    currentDay: 3,
    startedOn: DateTime(2026, 12, 14),
    estimatedEndDate: DateTime(2026, 12, 19),
    estimatedDurationDays: 6,
    activePlan: samplePlan,
  );

  final pastEstimateData = HaidPauseViewData(
    currentDay: 8,
    startedOn: DateTime(2026, 12, 9),
    estimatedEndDate: DateTime(2026, 12, 14),
    estimatedDurationDays: 6,
    isPastEstimate: true,
    overdueDays: 2,
    activePlan: samplePlan,
  );

  final noPlanData = HaidPauseViewData(
    currentDay: 2,
    startedOn: DateTime(2026, 12, 15),
    estimatedEndDate: DateTime(2026, 12, 20),
    estimatedDurationDays: 6,
  );

  group('HaidPauseView', () {
    testWidgets(
      'renders active normal state with dark hero, plan summary, and callbacks',
      (tester) async {
        var endTapped = 0;
        var trackerTapped = 0;

        await tester.pumpWidget(
          _wrap(
            HaidPauseView(
              data: normalData,
              onEndHaid: () => endTapped++,
              onOpenTracker: () => trackerTapped++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(QfPlanSurface), findsOneWidget);
        expect(find.text('Khatam plan dijeda'), findsWidgets);
        expect(find.text('Haid dijeda'), findsNothing);
        expect(find.text('Rencana dijeda'), findsOneWidget);
        expect(find.text('Hari ke-3'), findsOneWidget);
        expect(find.text('Mulai haid'), findsOneWidget);
        expect(find.text('Perkiraan selesai'), findsOneWidget);
        expect(find.text('Selesai haid'), findsOneWidget);

        expect(
          find.byKey(const ValueKey('haid_pause_plan_card')),
          findsOneWidget,
        );
        expect(find.text('Khatam Ramadhan'), findsOneWidget);
        expect(find.text('40%'), findsOneWidget);
        expect(find.text('Target selesai'), findsOneWidget);

        expect(
          find.byKey(const ValueKey('haid_pause_open_tracker')),
          findsOneWidget,
        );
        expect(find.text('Tracker haid'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('haid_pause_end_button')));
        await tester.pump();
        expect(endTapped, 1);

        await tester.ensureVisible(
          find.byKey(const ValueKey('haid_pause_open_tracker')),
        );
        await tester.tap(find.byKey(const ValueKey('haid_pause_open_tracker')));
        await tester.pump();
        expect(trackerTapped, 1);
      },
    );

    testWidgets('renders past-estimate H state with overdue badge and hint', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          HaidPauseView(
            data: pastEstimateData,
            onEndHaid: () {},
            onOpenTracker: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hari ke-8'), findsOneWidget);
      expect(find.text('Lewat +2 hari'), findsOneWidget);
      expect(find.text('Melewati perkiraan'), findsOneWidget);
      expect(
        find.textContaining('Haid melewati perkiraan selesai'),
        findsOneWidget,
      );
    });

    testWidgets(
      'renders calm empty-plan state when user has no active khatam plan',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            HaidPauseView(
              data: noPlanData,
              onEndHaid: () {},
              onOpenTracker: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('haid_pause_plan_card')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('haid_pause_no_plan_card')),
          findsOneWidget,
        );
        expect(find.text('Belum ada rencana khatam aktif'), findsOneWidget);
        expect(find.text('Sedang haid'), findsOneWidget);
        expect(find.text('Selesai haid'), findsOneWidget);
        expect(find.text('Tracker haid'), findsOneWidget);
      },
    );

    testWidgets('disables end button and shows loader while submitting', (
      tester,
    ) async {
      var tapped = 0;

      await tester.pumpWidget(
        _wrap(
          HaidPauseView(
            data: HaidPauseViewData(
              currentDay: 3,
              startedOn: DateTime(2026, 12, 14),
              estimatedEndDate: DateTime(2026, 12, 19),
              activePlan: samplePlan,
              isSubmitting: true,
            ),
            onEndHaid: () => tapped++,
            onOpenTracker: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('haid_pause_end_button')));
      await tester.pump();
      expect(tapped, 0);
    });

    testWidgets('renders English copy cleanly in dark mode', (tester) async {
      await tester.pumpWidget(
        _wrap(
          HaidPauseView(
            data: normalData,
            onEndHaid: () {},
            onOpenTracker: () {},
          ),
          dark: true,
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Khatam plan paused'), findsWidgets);
      expect(find.text('Haid Pause'), findsNothing);
      expect(find.text('Plan paused'), findsOneWidget);
      expect(find.text('Day 3'), findsOneWidget);
      expect(find.text('End period'), findsOneWidget);
      expect(find.text('Cycle tracker'), findsOneWidget);
    });

    testWidgets('holds at 320dp width with 1.3x text scale across all states', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320.0 * 2, 568.0 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      for (final stateData in [normalData, pastEstimateData, noPlanData]) {
        await tester.pumpWidget(
          _wrap(
            HaidPauseView(
              data: stateData,
              onEndHaid: () {},
              onOpenTracker: () {},
            ),
            textScale: 1.3,
            disableAnimations: true,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });
}
