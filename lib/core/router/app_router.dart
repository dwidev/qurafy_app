import 'package:go_router/go_router.dart';
import 'package:qurafy_app/features/auth/presentation/pages/login_page.dart';
import 'package:qurafy_app/features/dashboard/home_screen.dart';
import 'package:qurafy_app/features/home/presentation/pages/home_page.dart';
import 'package:qurafy_app/features/khatam/presentation/pages/khatam_plan_page.dart';
import 'package:qurafy_app/features/progress/presentation/pages/progress_page.dart';
import 'package:qurafy_app/features/settings/presentation/pages/settings_page.dart';
import 'package:qurafy_app/features/read/presentation/pages/reader_page.dart';

class AppRouter {
  AppRouter._();

  static const String loginPath = '/login';
  static const String dashboardPath = '/home/dashboard';
  static const String planPath = '/home/plan';
  static const String progressPath = '/home/progress';
  static const String settingsPath = '/home/settings';
  static const String readerPath = '/read/reader';

  static final GoRouter router = GoRouter(
    initialLocation: loginPath,
    routes: [
      GoRoute(path: loginPath, builder: (context, state) => const LoginPage()),
      GoRoute(
        path: readerPath,
        builder: (context, state) => const ReaderPage(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          int currentIndex = 0;
          final loc = state.uri.path;
          if (loc == planPath) {
            currentIndex = 1;
          } else if (loc == progressPath) {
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
                  context.go(progressPath);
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
            path: progressPath,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ProgressPage()),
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
