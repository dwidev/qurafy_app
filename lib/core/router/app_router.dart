import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/dashboard/home_screen.dart';
import '../../features/focus_lock/presentation/pages/focus_lock_app_picker_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/khatam/domain/entities/khatam_schedule.dart';
import '../../features/khatam/domain/entities/reading_position.dart';
import '../../features/khatam/presentation/pages/create_plan_page.dart';
import '../../features/khatam/presentation/pages/khatam_plan_page.dart';
import '../../features/khatam/presentation/pages/khatam_reader_page.dart';
import '../../features/notification/presentation/pages/notification_page.dart';
import '../../features/notification/presentation/pages/notification_settings_page.dart';
import '../../features/analytics/presentation/pages/analytics_page.dart';
import '../../features/quran/presentation/pages/quran_reader_page.dart';
import '../../features/read/presentation/pages/physical_timer_page.dart';
import '../../features/read/presentation/widgets/focus_mode_sheet.dart';
import '../../features/settings/presentation/pages/reader_preferences_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/settings/presentation/pages/bookmarks_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/surah/presentation/pages/surah_page.dart';
import '../monitoring/alice_service.dart';
import 'params/physical_route_params.dart';

class AppRouter {
  AppRouter._();

  static const String splashPath = '/';
  static const String loginPath = '/login';
  static const String notificationPath = '/notifications';
  static const String notificationSettingsPath = '/settings/notifications';
  static const String analyticsPath = '/analytics';
  static const String bookmarksPath = '/bookmarks';
  static const String dashboardPath = '/home/dashboard';
  static const String planPath = '/home/plan';
  static const String surahPath = '/home/surah';
  static const String settingsPath = '/home/settings';
  static const String quranReaderPath = '/quran/reader';
  static const String createPlanPath = '/khatam/create';
  static const String khatamReaderPath = '/khatam/reader';
  static const String physicalTimerPath = '/read/physical-timer';
  static const String readerPreferencesPath = '/settings/reader-preferences';
  static const String focusLockAppPickerPath = '/settings/focus-lock-apps';

  static Future<String?> navigateToReading({
    required BuildContext context,
    required KhatamSchedule schedule,
    required bool isPhysical,
    required bool isFocusMode,
    String? planTitle,
    int? totalDays,
  }) {
    final resumePos = schedule.resumePosition;
    final resumeTitle = schedule.formattedResumeVerseRange;

    if (isPhysical) {
      final startSurah = resumePos.surah ?? schedule.startPosition.surah ?? 1;
      final startVerse = resumePos.verse ?? schedule.startPosition.verse ?? 1;
      final endSurah = schedule.endPosition.surah ?? startSurah;
      final endVerse = schedule.endPosition.verse ?? startVerse;
      final endPage = schedule.endPosition.page ?? 1;
      final dayNumber = schedule.dayNumber;
      final tDays = totalDays ?? 30;
      final pTitle = planTitle ?? 'Target Khatam';
      final scheduleQuery =
          '&scheduleId=${schedule.id}'
          '&startSurah=$startSurah'
          '&startVerse=$startVerse'
          '&endSurah=$endSurah'
          '&endVerse=$endVerse'
          '&endPage=$endPage'
          '&dayNumber=$dayNumber'
          '&totalDays=$tDays'
          '&planTitle=${Uri.encodeComponent(pTitle)}'
          '&targetTitle=${Uri.encodeComponent(resumeTitle)}';
      return context.push<String>(
        '$physicalTimerPath?focus=$isFocusMode$scheduleQuery',
      );
    } else {
      final startSurah = resumePos.surah ?? schedule.startPosition.surah ?? 1;
      final startVerse = resumePos.verse ?? schedule.startPosition.verse ?? 1;
      final startPage = resumePos.page ?? schedule.startPosition.page ?? 1;
      final endSurah = schedule.endPosition.surah ?? startSurah;
      final endVerse = schedule.endPosition.verse ?? startVerse;
      final endPage = schedule.endPosition.page ?? startPage;
      final scheduleQuery =
          '&scheduleId=${schedule.id}'
          '&startSurah=$startSurah'
          '&startVerse=$startVerse'
          '&startPage=$startPage'
          '&endSurah=$endSurah'
          '&endVerse=$endVerse'
          '&endPage=$endPage'
          '&title=${Uri.encodeComponent(schedule.formattedVerseRange)}'
          '&sessionCount=${schedule.sessionCount}';
      return context.push<String>(
        '$khatamReaderPath?focus=$isFocusMode$scheduleQuery',
      );
    }
  }

  static void openFocusModeSheet({
    required BuildContext context,
    required KhatamSchedule schedule,
    String? planTitle,
    int? totalDays,
    void Function(String? emoji)? onFinished,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FocusModeSheet(
        dayNumber: schedule.dayNumber,
        targetTitle: schedule.formattedResumeVerseRange,
        estimatedReading: schedule.estimatedReading,
        isResume: schedule.hasSessions,
        onStart: (isPhysical, isFocusMode) {
          navigateToReading(
            context: context,
            schedule: schedule,
            isPhysical: isPhysical,
            isFocusMode: isFocusMode,
            planTitle: planTitle,
            totalDays: totalDays,
          ).then((emoji) {
            onFinished?.call(emoji);
          });
        },
      ),
    );
  }

  static final GoRouter router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: splashPath,
    routes: [
      GoRoute(
        path: splashPath,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(path: loginPath, builder: (context, state) => const LoginPage()),
      GoRoute(
        path: notificationPath,
        builder: (context, state) => const NotificationPage(),
      ),
      GoRoute(
        path: notificationSettingsPath,
        builder: (context, state) => const NotificationSettingsPage(),
      ),
      GoRoute(
        path: analyticsPath,
        builder: (context, state) => const AnalyticsPage(),
      ),
      GoRoute(
        path: bookmarksPath,
        builder: (context, state) => const BookmarksPage(),
      ),
      GoRoute(
        path: quranReaderPath,
        builder: (context, state) {
          final surahName = state.uri.queryParameters['surahName'] ?? '';
          final chapter =
              int.tryParse(state.uri.queryParameters['chapter'] ?? '') ?? 0;
          final initialVerse =
              int.tryParse(state.uri.queryParameters['initialVerse'] ?? '') ??
              1;

          return QuranReaderPage(
            surahName: surahName,
            chapterNumber: chapter,
            initialVerse: initialVerse,
          );
        },
      ),
      GoRoute(
        path: createPlanPath,
        builder: (context, state) {
          final initialName = state.uri.queryParameters['initialName'];
          return CreatePlanPage(initialName: initialName);
        },
      ),
      GoRoute(
        path: khatamReaderPath,
        builder: (context, state) {
          final title = state.uri.queryParameters['title'] ?? '';
          final scheduleId = state.uri.queryParameters['scheduleId'];
          final isFocus = state.uri.queryParameters['focus'] == 'true';
          final startSurah =
              int.tryParse(state.uri.queryParameters['startSurah'] ?? '') ?? 1;
          final startVerse =
              int.tryParse(state.uri.queryParameters['startVerse'] ?? '') ?? 1;
          final startPage =
              int.tryParse(state.uri.queryParameters['startPage'] ?? '') ?? 1;
          final startJuz = int.tryParse(
            state.uri.queryParameters['startJuz'] ?? '',
          );

          final endSurah = int.tryParse(
            state.uri.queryParameters['endSurah'] ?? '',
          );
          final endVerse = int.tryParse(
            state.uri.queryParameters['endVerse'] ?? '',
          );
          final endPage = int.tryParse(
            state.uri.queryParameters['endPage'] ?? '',
          );
          final sessionCount =
              int.tryParse(state.uri.queryParameters['sessionCount'] ?? '') ??
              0;

          final schedule = scheduleId;
          if (schedule == null) {
            throw MissingPluginException("Missing Schedule id");
          }

          return KhatamReaderPage(
            title: title,
            scheduleId: schedule,
            initialSessionCount: sessionCount,
            initialFocusMode: isFocus,
            startPosition: ReadingPosition(
              page: startPage,
              surah: startSurah,
              verse: startVerse,
              juz: startJuz,
            ),
            endPosition:
                (endPage != null || endSurah != null || endVerse != null)
                ? ReadingPosition(
                    page: endPage ?? startPage,
                    surah: endSurah ?? startSurah,
                    verse: endVerse ?? startVerse,
                  )
                : null,
          );
        },
      ),
      GoRoute(
        path: readerPreferencesPath,
        builder: (context, state) => const ReaderPreferencesPage(),
      ),
      // Hanya dibuka di Android: iOS memilih aplikasi lewat picker sistem.
      GoRoute(
        path: focusLockAppPickerPath,
        builder: (context, state) => const FocusLockAppPickerPage(),
      ),
      GoRoute(
        path: physicalTimerPath,
        builder: (context, state) {
          final params = PhysicalTimerParams.tryParse(
            state.uri.queryParameters,
          )!;

          return PhysicalTimerPage(params: params);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return HomeScreen(
            currentIndex: navigationShell.currentIndex,
            onTabSelected: (index) {
              navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              );
            },
            child: navigationShell,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: dashboardPath,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: HomePage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: planPath,
                pageBuilder: (context, state) {
                  final showRecovery =
                      state.uri.queryParameters['showRecovery'] == 'true';
                  final startReading =
                      state.uri.queryParameters['startReading'];
                  return NoTransitionPage(
                    key: const ValueKey('khatam_plan'),
                    child: KhatamPlanPage(
                      initialShowRecovery: showRecovery,
                      startReadingToken: startReading,
                    ),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: surahPath,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: SurahPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: settingsPath,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: SettingsPage()),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
