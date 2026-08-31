import 'package:go_router/go_router.dart';
import 'package:qurafy_app/features/auth/presentation/pages/login_page.dart';
import 'package:qurafy_app/features/dashboard/home_screen.dart';
import 'package:qurafy_app/features/home/presentation/pages/home_page.dart';
import 'package:qurafy_app/features/khatam/presentation/pages/khatam_plan_page.dart';
import 'package:qurafy_app/features/surah/presentation/pages/surah_page.dart';
import 'package:qurafy_app/features/settings/presentation/pages/settings_page.dart';
import 'package:qurafy_app/features/read/presentation/pages/reader_page.dart';
import 'package:qurafy_app/features/read/presentation/pages/physical_timer_page.dart';

class AppRouter {
  AppRouter._();

  static const String loginPath = '/login';
  static const String dashboardPath = '/home/dashboard';
  static const String planPath = '/home/plan';
  static const String surahPath = '/home/surah';
  static const String settingsPath = '/home/settings';
  static const String readerPath = '/read/reader';
  static const String physicalTimerPath = '/read/physical-timer';

  static final GoRouter router = GoRouter(
    initialLocation: loginPath,
    routes: [
      GoRoute(path: loginPath, builder: (context, state) => const LoginPage()),
      GoRoute(
        path: readerPath,
        builder: (context, state) {
          final surahName = state.uri.queryParameters['surah'] ?? 'Al-Baqarah';
          final mode = state.uri.queryParameters['mode'] ?? 'surah';
          final isFocus = state.uri.queryParameters['focus'] == 'true';
          return ReaderPage(
            surahName: surahName,
            isKhatamMode: mode == 'khatam',
            initialFocusMode: isFocus,
          );
        },
      ),
      GoRoute(
        path: physicalTimerPath,
        builder: (context, state) {
          final isFocus = state.uri.queryParameters['focus'] == 'true';
          return PhysicalTimerPage(initialFocusMode: isFocus);
        },
      ),
      ShellRoute(
        builder: (context, state, child) {
          int currentIndex = 0;
          final loc = state.uri.path;
          if (loc == planPath) {
            currentIndex = 1;
          } else if (loc == surahPath) {
            currentIndex = 2;
          } else if (loc == settingsPath) {
            currentIndex = 3;
          }

          return HomeScreen(
            currentIndex: currentIndex,
            onTabSelected: (index) {
              switch (index) {
                case 0:
                  context.go(dashboardPath);
                  break;
                case 1:
                  context.go(planPath);
                  break;
                case 2:
                  context.go(surahPath);
                  break;
                case 3:
                  context.go(settingsPath);
                  break;
              }
            },
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: dashboardPath,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: HomePage()),
          ),
          GoRoute(
            path: planPath,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: KhatamPlanPage()),
          ),
          GoRoute(
            path: surahPath,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SurahPage()),
          ),
          GoRoute(
            path: settingsPath,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SettingsPage()),
          ),
        ],
      ),
    ],
  );
}
