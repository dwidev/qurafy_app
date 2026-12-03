import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:qurafy_app/features/home/presentation/widgets/dashboard_shortcut_cards.dart';
import 'package:qurafy_app/features/journey/domain/entities/calendar_month.dart';

class MockHomeBloc extends Mock implements HomeBloc {}

CalendarDaySchedule _schedule({
  required CalendarSystem system,
  required String title,
  required String subtitle,
  required String sourceName,
  required String status,
  required String reading,
}) {
  return CalendarDaySchedule(
    id: '${system.wireValue}-1',
    system: system,
    sourceId: '${system.wireValue}-src',
    sourceName: sourceName,
    title: title,
    subtitle: subtitle,
    status: status,
    dayNumber: 27,
    verseCount: 10,
    estimatedReading: reading,
    isMine: true,
    isOpenForRelay: false,
    isOverdue: false,
  );
}

CalendarDay _dayFor(DateTime date) {
  final schedules = [
    _schedule(
      system: CalendarSystem.personalPlan,
      title: 'Hal. ${date.day}–${date.day + 2}',
      subtitle: 'QS. Al-Baqarah: 142–176 · Juz 2',
      sourceName: 'Khatam Ramadhan',
      status: 'today',
      reading: '9 mnt',
    ),
    _schedule(
      system: CalendarSystem.group,
      title: 'Porsi ${date.day}',
      subtitle: 'QS. Al-Baqarah: 176–200',
      sourceName: 'Juz 4 Bareng',
      status: 'taken',
      reading: '7 mnt',
    ),
  ];

  return CalendarDay(
    date: date,
    timezone: 'Asia/Jakarta',
    schedules: schedules,
    total: schedules.length,
    completed: 0,
    remaining: schedules.length,
    missed: 0,
    groupMemberCount: 4,
    groupDailyTargetPages: 4,
    plans: const [],
    habits: const [],
    totals: CalendarTotals.zero,
  );
}

CalendarMonth _monthFor(DateTime date) {
  return CalendarMonth(
    from: DateTime(date.year, date.month, 1),
    to: DateTime(date.year, date.month + 1, 0),
    timezone: 'Asia/Jakarta',
    days: [
      CalendarDayMark(
        date: date,
        isToday: true,
        schedules: [
          CalendarDayMarkSchedule(
            system: CalendarSystem.personalPlan,
            sourceId: 'personal-src',
            sourceName: 'Khatam Ramadhan',
            status: 'today',
            dayNumber: 27,
          ),
          CalendarDayMarkSchedule(
            system: CalendarSystem.group,
            sourceId: 'group-src',
            sourceName: 'Juz 4 Bareng',
            status: 'taken',
            dayNumber: 27,
          ),
        ],
        habits: const [],
        totals: CalendarTotals.zero,
      ),
    ],
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(const LoadHomeCalendarDayEvent('2000-01-01'));
  });

  Widget buildApp(Widget child) {
    return MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: QurafyTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(padding: const EdgeInsets.all(16.0), child: child),
        ),
      ),
    );
  }

  const sampleHabits = [
    DashboardHabitItem(
      title: 'Sholat Subuh',
      icon: LucideIcons.sunrise,
      done: true,
    ),
    DashboardHabitItem(
      title: 'Tilawah Al-Qur\'an',
      icon: LucideIcons.bookOpen,
      done: false,
    ),
    DashboardHabitItem(
      title: 'Dzikir pagi',
      icon: LucideIcons.heart,
      done: false,
    ),
  ];

  testWidgets(
    'tekan lama kartu Habit memunculkan aksi cepat dan memungkinkan checklist',
    (tester) async {
      await tester.pumpWidget(
        buildApp(
          DashboardShortcutCards(
            date: DateTime(2026, 10, 27),
            habits: sampleHabits,
            onCalendarTap: () {},
            onHabitTap: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Habit'), findsOneWidget);
      expect(find.text('Aksi Cepat Habit'), findsNothing);

      await tester.longPress(find.text('Habit'));
      await tester.pumpAndSettle();

      expect(find.text('Aksi Cepat Habit'), findsOneWidget);
      expect(find.text('1 dari 3 selesai (33%)'), findsOneWidget);

      final tilawahTile = find.ancestor(
        of: find.text('Tilawah Al-Qur\'an'),
        matching: find.byType(InkWell),
      );
      await tester.tap(tilawahTile.last);
      await tester.pumpAndSettle();

      expect(find.text('2 dari 3 selesai (67%)'), findsOneWidget);

      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();

      expect(find.text('Aksi Cepat Habit'), findsNothing);
      expect(find.text('67% hari ini'), findsOneWidget);
    },
  );

  testWidgets('persentase kartu memakai seluruh habit, bukan hanya preview', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildApp(
        DashboardShortcutCards(
          date: DateTime(2026, 10, 27),
          habits: const [
            DashboardHabitItem(
              title: 'Sholat Subuh',
              icon: LucideIcons.sunrise,
              done: true,
            ),
            DashboardHabitItem(
              title: 'Tilawah',
              icon: LucideIcons.bookOpen,
              done: false,
            ),
          ],
          totalHabits: 6,
          doneHabits: 4,
          onCalendarTap: () {},
          onHabitTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('67% hari ini'), findsOneWidget);
  });

  testWidgets(
    'tekan lama kartu Kalender memunculkan intip kalender dan jadwal per tanggal saat diklik',
    (tester) async {
      var calendarOpened = false;
      final today = DateTime(2026, 10, 27);
      final homeBloc = MockHomeBloc();
      final stateController = StreamController<HomeState>.broadcast();

      var currentState = HomeLoaded(
        calendarMonth: _monthFor(today),
        calendarDays: {'2026-10-27': _dayFor(today)},
      );

      whenListen(homeBloc, stateController.stream, initialState: currentState);
      when(() => homeBloc.add(any())).thenAnswer((invocation) {
        final event = invocation.positionalArguments.first;
        if (event is LoadHomeCalendarDayEvent) {
          final date = DateTime.parse(event.date);
          currentState = currentState.copyWith(
            calendarDays: {
              ...currentState.calendarDays,
              event.date: _dayFor(date),
            },
          );
          stateController.add(currentState);
        }
      });

      await tester.pumpWidget(
        buildApp(
          BlocProvider<HomeBloc>.value(
            value: homeBloc,
            child: DashboardShortcutCards(
              date: today,
              habits: sampleHabits,
              onCalendarTap: () => calendarOpened = true,
              onHabitTap: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Jadwal'), findsOneWidget);
      expect(find.text('Oktober 2026'), findsNothing);

      await tester.longPress(find.text('Jadwal'));
      await tester.pumpAndSettle();

      expect(find.text('Oktober 2026'), findsOneWidget);
      expect(find.text('Selasa, 27 Oktober'), findsOneWidget);
      expect(find.text('Min'), findsOneWidget);
      expect(find.text('Sen'), findsOneWidget);
      expect(find.text('Jadwal Hari Ini'), findsOneWidget);
      expect(find.text('Personal'), findsOneWidget);
      expect(find.text('Grup Khatam'), findsOneWidget);
      expect(find.text('Hal. 27–29'), findsOneWidget);
      expect(find.text('Porsi 27'), findsOneWidget);
      expect(find.text('Buka Kalender Penuh'), findsOneWidget);
      expect(find.text('Selesai'), findsNothing);

      await tester.tap(find.text('10').last);
      await tester.pumpAndSettle();

      expect(find.text('Jadwal 10 Oktober'), findsOneWidget);
      expect(find.text('Hal. 10–12'), findsOneWidget);
      expect(find.text('Porsi 10'), findsOneWidget);

      await tester.tap(find.text('Buka Kalender Penuh'));
      await tester.pumpAndSettle();

      expect(calendarOpened, isTrue);
      expect(find.text('Oktober 2026 • Jadwal Tilawah'), findsNothing);

      await stateController.close();
    },
  );
}
