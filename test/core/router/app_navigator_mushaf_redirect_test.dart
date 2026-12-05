import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/router/app_navigator.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';

import '../../support/localized_test_app.dart';

class MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

void main() {
  late MockSettingsBloc settingsBloc;

  setUp(() {
    settingsBloc = MockSettingsBloc();
  });

  final dummySchedule = KhatamSchedule(
    id: 'sch-123',
    planId: 'plan-1',
    dayNumber: 5,
    scheduledDate: DateTime(2026, 11, 1),
    startPosition: const Position(
      page: 10,
      surah: 2,
      verse: 62,
      juz: 1,
      surahNameId: 'Al-Baqarah',
      surahNameArabic: 'البقرة',
    ),
    endPosition: const Position(
      page: 12,
      surah: 2,
      verse: 76,
      juz: 1,
      surahNameId: 'Al-Baqarah',
      surahNameArabic: 'البقرة',
    ),
  );

  testWidgets(
    'navigateToReading mengarahkan ke khatamMushafPath saat readerMode adalah mushaf',
    (tester) async {
      when(() => settingsBloc.state)
          .thenReturn(const SettingsLoaded(UserSettings(readerMode: 'mushaf')));

      String? pushedLocation;

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    AppNavigator.navigateToReading(
                      context: context,
                      schedule: dummySchedule,
                      isPhysical: false,
                      isFocusMode: false,
                      planTitle: 'Target Khatam Ramadhan',
                    );
                  },
                  child: const Text('Start'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: AppRouter.quranMushafPath,
            builder: (context, state) {
              pushedLocation = state.uri.toString();
              return const Scaffold(body: Text('Mushaf Page'));
            },
          ),
          GoRoute(
            path: AppRouter.khatamMushafPath,
            builder: (context, state) {
              pushedLocation = state.uri.toString();
              return const Scaffold(body: Text('Khatam Mushaf Page'));
            },
          ),
          GoRoute(
            path: AppRouter.khatamReaderPath,
            builder: (context, state) {
              pushedLocation = state.uri.toString();
              return const Scaffold(body: Text('Khatam Reader Page'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        BlocProvider<SettingsBloc>.value(
          value: settingsBloc,
          child: localizedTestApp(null, routerConfig: router),
        ),
      );

      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();

      expect(pushedLocation, isNotNull);
      expect(pushedLocation, startsWith(AppRouter.khatamMushafPath));
      expect(pushedLocation, isNot(contains('isPlan=true')));
      expect(pushedLocation, contains('page=10'));
      expect(pushedLocation, contains('scheduleId=sch-123'));
      expect(pushedLocation, contains('planTitle=Target%20Khatam%20Ramadhan'));
    },
  );

  testWidgets(
    'navigateToReading mengarahkan ke khatamReaderPath saat readerMode adalah verse',
    (tester) async {
      when(() => settingsBloc.state)
          .thenReturn(const SettingsLoaded(UserSettings(readerMode: 'verse')));

      String? pushedLocation;

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    AppNavigator.navigateToReading(
                      context: context,
                      schedule: dummySchedule,
                      isPhysical: false,
                      isFocusMode: false,
                    );
                  },
                  child: const Text('Start'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: AppRouter.quranMushafPath,
            builder: (context, state) {
              pushedLocation = state.uri.toString();
              return const Scaffold(body: Text('Mushaf Page'));
            },
          ),
          GoRoute(
            path: AppRouter.khatamMushafPath,
            builder: (context, state) {
              pushedLocation = state.uri.toString();
              return const Scaffold(body: Text('Khatam Mushaf Page'));
            },
          ),
          GoRoute(
            path: AppRouter.khatamReaderPath,
            builder: (context, state) {
              pushedLocation = state.uri.toString();
              return const Scaffold(body: Text('Khatam Reader Page'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        BlocProvider<SettingsBloc>.value(
          value: settingsBloc,
          child: localizedTestApp(null, routerConfig: router),
        ),
      );

      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();

      expect(pushedLocation, isNotNull);
      expect(pushedLocation, startsWith(AppRouter.khatamReaderPath));
      expect(pushedLocation, contains('scheduleId=sch-123'));
    },
  );
}
