import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/haid_palette.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_consistency_heatmap.dart';
import 'package:qurafy_app/features/analytics/presentation/widgets/qurafy_consistency_calendar.dart';
import 'package:qurafy_app/features/journey/domain/entities/calendar_month.dart';
import 'package:qurafy_app/features/journey/presentation/widgets/journey_month_grid.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _wrap(
  Widget child, {
  bool dark = false,
  Locale locale = const Locale('id'),
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: dark ? QurafyTheme.dark : QurafyTheme.light,
    home: Scaffold(body: child),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id');
    await initializeDateFormatting('en');
  });

  group('QfConsistencyHeatmap haid markers', () {
    testWidgets(
      'renders red droplet icon instead of calendarOff for haid and excluded days',
      (tester) async {
        final days = [
          QfHeatmapDay(
            status: QfHeatmapDayStatus.completed,
            isToday: false,
            date: DateTime(2026, 12, 10),
            dayNumber: 1,
          ),
          QfHeatmapDay(
            status: QfHeatmapDayStatus.haid,
            isToday: false,
            date: DateTime(2026, 12, 11),
            dayNumber: 2,
          ),
          QfHeatmapDay(
            status: QfHeatmapDayStatus.excluded,
            isToday: true,
            date: DateTime(2026, 12, 12),
            dayNumber: 3,
          ),
        ];

        await tester.pumpWidget(
          _wrap(
            SingleChildScrollView(
              child: QfConsistencyHeatmap(title: 'Jejak tilawahmu', days: days),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(LucideIcons.calendarOff), findsNothing);
        expect(find.text('Dikecualikan'), findsNothing);
        expect(find.text('Haid (2)'), findsOneWidget);

        final droplets = tester
            .widgetList<Icon>(find.byIcon(LucideIcons.droplet))
            .toList();
        expect(droplets.length, 3);
        for (final icon in droplets) {
          expect(icon.color, HaidPalette.light.periodAccent);
        }

        await tester.tap(find.byIcon(LucideIcons.droplet).first);
        await tester.pumpAndSettle();

        expect(find.text('Haid dijeda'), findsOneWidget);
      },
    );

    testWidgets('uses dark haid red token and English status label', (
      tester,
    ) async {
      final days = [
        QfHeatmapDay(
          status: QfHeatmapDayStatus.haid,
          isToday: false,
          date: DateTime(2026, 12, 11),
          dayNumber: 2,
        ),
      ];

      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: QfConsistencyHeatmap(title: 'Reading trail', days: days),
          ),
          dark: true,
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Period (1)'), findsOneWidget);
      final droplet = tester.widget<Icon>(
        find.byIcon(LucideIcons.droplet).first,
      );
      expect(droplet.color, HaidPalette.dark.periodAccent);

      await tester.tap(find.byIcon(LucideIcons.droplet).first);
      await tester.pumpAndSettle();
      expect(find.text('Haid Pause'), findsOneWidget);
    });
  });

  group('QurafyConsistencyCalendar haid markers', () {
    testWidgets(
      'renders red droplet icon and Haid dijeda legend for haid/excluded days',
      (tester) async {
        final days = List.generate(31, (index) {
          final dayNum = index + 1;
          final state = dayNum == 14 || dayNum == 15
              ? CalendarDayState.haid
              : dayNum == 16
              ? CalendarDayState.excluded
              : dayNum < 14
              ? CalendarDayState.completed
              : CalendarDayState.upcoming;
          return CalendarDayData(
            dayNumber: dayNum,
            date: DateTime(2026, 12, dayNum),
            state: state,
            isCurrentMonth: true,
          );
        });
        final weeks = buildCalendarWeeks(
          month: DateTime(2026, 12),
          days: days,
          leadingBlanks: leadingBlanksForMondayStart(DateTime(2026, 12, 1)),
        );

        await tester.pumpWidget(
          _wrap(
            SingleChildScrollView(
              child: QurafyConsistencyCalendar(
                monthTitle: 'Desember 2026',
                streakDays: 13,
                targetDays: 31,
                weeks: weeks,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(LucideIcons.calendarOff), findsNothing);
        expect(find.text('Dikecualikan'), findsNothing);
        expect(find.text('Haid dijeda'), findsOneWidget);

        final droplets = tester
            .widgetList<Icon>(find.byIcon(LucideIcons.droplet))
            .toList();
        expect(droplets.length, 4);
        for (final icon in droplets) {
          expect(icon.color, HaidPalette.light.periodAccent);
        }
      },
    );
  });

  group('JourneyWeeksGrid haid markers', () {
    testWidgets(
      'renders red haid chip on excluded/haid days and footer legend',
      (tester) async {
        final month = DateTime(2026, 12);
        final data = CalendarMonth(
          from: DateTime(2026, 12, 1),
          to: DateTime(2026, 12, 31),
          timezone: 'Asia/Jakarta',
          days: [
            CalendarDayMark(
              date: DateTime(2026, 12, 14),
              isToday: false,
              schedules: const [
                CalendarDayMarkSchedule(
                  system: CalendarSystem.personalPlan,
                  sourceId: 'plan-1',
                  sourceName: 'Khatam Ramadhan',
                  status: 'excluded',
                  dayNumber: 10,
                ),
              ],
              habits: const [],
              totals: CalendarTotals.zero,
            ),
          ],
        );

        await tester.pumpWidget(
          _wrap(
            Column(
              children: [
                Expanded(
                  child: JourneyWeeksGrid(
                    month: month,
                    data: data,
                    onDayTapped: (_) {},
                  ),
                ),
                const JourneyLegendFooter(showHaidLegend: true),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(LucideIcons.calendarOff), findsNothing);
        final droplets = tester
            .widgetList<Icon>(find.byIcon(LucideIcons.droplet))
            .toList();
        expect(droplets.length, 2);
        for (final icon in droplets) {
          expect(icon.color, HaidPalette.light.periodAccent);
        }
        expect(find.text('Haid'), findsNWidgets(2));
      },
    );
  });
}
