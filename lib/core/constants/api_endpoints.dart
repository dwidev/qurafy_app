import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

enum AppEnvironment { uat, prod, local }

class ApiEndpoints {
  const ApiEndpoints._();

  static const String _env = String.fromEnvironment('ENV', defaultValue: 'uat');
  static const String _customBaseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: '',
  );

  static AppEnvironment get environment {
    switch (_env.toLowerCase()) {
      case 'prod':
      case 'production':
        return AppEnvironment.prod;
      case 'local':
      case 'dev':
        return AppEnvironment.local;
      case 'uat':
      default:
        return AppEnvironment.uat;
    }
  }

  static String get baseUrl {
    if (_customBaseUrl.isNotEmpty) {
      return _customBaseUrl;
    }

    switch (environment) {
      case AppEnvironment.uat:
        return 'https://api.uat.qurafy.my.id';
      case AppEnvironment.prod:
        // Prod URL TBD (fallback ke domain utama)
        return 'https://api.qurafy.my.id';
      case AppEnvironment.local:
        if (kIsWeb) return 'http://localhost:8080';
        if (Platform.isAndroid) return 'http://10.0.2.2:8080';
        return 'http://localhost:8080';
    }
  }

  // Auth
  static const String authGoogle = '/api/v1/auth/google';
  static const String authRefresh = '/api/v1/auth/refresh';
  static const String authLogout = '/api/v1/auth/logout';

  // Quran Proxy
  static const String quranChapters = '/api/v1/quran/chapters';
  static String quranChapterVerses(int chapter) =>
      '/api/v1/quran/chapters/$chapter/verses';
  static String quranJuzVerses(int juz) => '/api/v1/quran/juz/$juz/verses';
  static String quranScheduleVerses(String id) =>
      '/api/v1/quran/schedules/$id/verses';
  static const String readProgress = '/api/v1/read/progress';

  // Khatam Tracker
  static const String khatamPlans = '/api/v1/tracker/khatam/plans';
  static const String khatamActivePlan = '/api/v1/tracker/khatam/plans/active';
  static String khatamPlanDetail(String id) =>
      '/api/v1/tracker/khatam/plans/$id';
  static String khatamPlanOverview(String id) =>
      '/api/v1/tracker/khatam/plans/$id/overview';
  static String khatamPlanRegenerate(String id) =>
      '/api/v1/tracker/khatam/plans/$id/regenerate';
  static String khatamPlanCancel(String id) =>
      '/api/v1/tracker/khatam/plans/$id/cancel';
  static const String khatamToday = '/api/v1/tracker/khatam/today';
  static String khatamPlanSchedules(String id) =>
      '/api/v1/tracker/khatam/plans/$id/schedules';
  static String khatamScheduleSessions(String id) =>
      '/api/v1/tracker/khatam/schedules/$id/sessions';
  static String khatamScheduleComplete(String id) =>
      '/api/v1/tracker/khatam/schedules/$id/complete';

  // User Settings
  static const String userSettings = '/api/v1/settings';
}
