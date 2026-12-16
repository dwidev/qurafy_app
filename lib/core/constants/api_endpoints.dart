import 'app_env.dart';

class ApiEndpoints {
  const ApiEndpoints._();

  static String get baseUrl => AppEnv.baseUrl;

  // Auth
  static const String authGoogle = '/api/v1/auth/google';
  static const String authRefresh = '/api/v1/auth/refresh';
  static const String authLogout = '/api/v1/auth/logout';

  // Entitlement & Subscription
  static const String entitlements = '/api/v1/me/entitlements';
  static const String entitlementsAcknowledge =
      '/api/v1/me/entitlements/acknowledge';
  static const String subscriptionPlans = '/api/v1/subscriptions/plans';
  static const String subscriptionVerify = '/api/v1/subscriptions/verify';
  static const String haidPeriods = '/api/v1/me/haid/periods';
  static const String haidSummary = '/api/v1/me/haid/summary';
  static String haidPeriod(String id) => '/api/v1/me/haid/periods/$id';
  static const String subscriptionHistory = '/api/v1/me/subscriptions/history';

  // Quran Proxy
  static const String quranMetadata = '/api/v1/quran/metadata';
  static const String quranChapters = '/api/v1/quran/chapters';
  static const String quranRecitations = '/api/v1/quran/recitations';
  static String quranReciterChapters(int recitationId) =>
      '/api/v1/quran/recitations/$recitationId/chapters';
  static String quranAyahAudio(int recitationId, String verseKey) =>
      '/api/v1/quran/recitations/$recitationId/verses/$verseKey';
  static String quranChapterVerses(int chapter) =>
      '/api/v1/quran/chapters/$chapter/verses';
  static String quranJuzVerses(int juz) => '/api/v1/quran/juz/$juz/verses';
  static String quranScheduleVerses(String id) =>
      '/api/v1/quran/schedules/$id/verses';
  static String quranGroupRelaySlotVerses(String groupId, String slotId) =>
      '/api/v1/quran/groups/$groupId/relay-slots/$slotId/verses';
  static String quranMushafPage(int page) => '/api/v1/quran/pages/$page';
  static String quranTafsir(String verseKey) =>
      '/api/v1/quran/tafsirs/$verseKey';
  static const String readProgress = '/api/v1/read/progress';

  // Khatam Tracker
  static const String khatamPlans = '/api/v1/tracker/khatam/plans';
  static const String khatamArchiveExport =
      '/api/v1/tracker/khatam/plans/archive/export';
  static String khatamArchive(String id) =>
      '/api/v1/tracker/khatam/plans/$id/archive';
  static String khatamArchiveShare(String id) =>
      '/api/v1/tracker/khatam/plans/$id/archive/share';
  static const String khatamActivePlan = '/api/v1/tracker/khatam/plans/active';
  static String khatamPlanDetail(String id) =>
      '/api/v1/tracker/khatam/plans/$id';
  static String khatamPlanOverview(String id) =>
      '/api/v1/tracker/khatam/plans/$id/overview';
  static String khatamPlanRegenerate(String id) =>
      '/api/v1/tracker/khatam/plans/$id/regenerate';
  static String khatamPlanCancel(String id) =>
      '/api/v1/tracker/khatam/plans/$id/cancel';
  static String khatamPlanPause(String id) =>
      '/api/v1/tracker/khatam/plans/$id/pause';
  static String khatamPlanResume(String id) =>
      '/api/v1/tracker/khatam/plans/$id/resume';
  static const String khatamToday = '/api/v1/tracker/khatam/today';
  static String khatamPlanSchedules(String id) =>
      '/api/v1/tracker/khatam/plans/$id/schedules';
  static String khatamScheduleSessions(String id) =>
      '/api/v1/tracker/khatam/schedules/$id/sessions';
  static String khatamScheduleShare(String id) =>
      '/api/v1/tracker/khatam/schedules/$id/share';
  static String khatamScheduleComplete(String id) =>
      '/api/v1/tracker/khatam/schedules/$id/complete';

  // Khatam Groups (Khatam Bareng) — `docs/api-contract.md` §3.20
  static const String groupsMe = '/api/v1/khatam/groups/me';
  static const String groups = '/api/v1/khatam/groups';
  static const String groupsJoin = '/api/v1/khatam/groups/join';
  static const String groupsUserSearch = '/api/v1/khatam/groups/user-search';
  static const String groupsHistory = '/api/v1/khatam/groups/history';
  static String groupDetail(String id) => '/api/v1/khatam/groups/$id';
  static String groupRelaySlots(String id) =>
      '/api/v1/khatam/groups/$id/relay-slots';
  static String groupStart(String id) => '/api/v1/khatam/groups/$id/start';
  static String groupRelaySlotTake(String id, String slotId) =>
      '/api/v1/khatam/groups/$id/relay-slots/$slotId/take';
  static String groupRelaySlotRegenerate(String id) =>
      '/api/v1/khatam/groups/$id/relay-slots/regenerate';
  static String groupInvite(String id) => '/api/v1/khatam/groups/$id/invite';
  static String groupInviteClose(String id) =>
      '/api/v1/khatam/groups/$id/invite/close';
  static String groupInviteReopen(String id) =>
      '/api/v1/khatam/groups/$id/invite/reopen';
  static String groupUpdate(String id) => '/api/v1/khatam/groups/$id';
  static String groupDelete(String id) => '/api/v1/khatam/groups/$id';
  static String groupPrivacy(String id) => '/api/v1/khatam/groups/$id/privacy';
  static String groupMembership(String id) =>
      '/api/v1/khatam/groups/$id/membership';
  static String groupRestore(String id) => '/api/v1/khatam/groups/$id/restore';
  static String groupAnalytics(String id) =>
      '/api/v1/khatam/groups/$id/analytics';
  static String groupMemberRelayAnalytics(String id, String userId) =>
      '/api/v1/khatam/groups/$id/analytics/relay/$userId';
  static String groupHistoryDetail(String id) =>
      '/api/v1/khatam/groups/history/$id';
  static String groupSessions(String id) =>
      '/api/v1/khatam/groups/$id/sessions';
  static String groupRelaySlotSessions(String groupId, String slotId) =>
      '/api/v1/khatam/groups/$groupId/relay-slots/$slotId/sessions';
  static String groupRelaySlotShare(String groupId, String slotId) =>
      '/api/v1/khatam/groups/$groupId/relay-slots/$slotId/share';
  // Undangan pending (§3.20.19). `invitations` (literal) terdaftar sebelum
  // `/{groupId}` di server, jadi tak perlu URL-encoding.
  static String get groupInvitations => '/api/v1/khatam/groups/invitations';
  static String groupInvitationAccept(String id) =>
      '/api/v1/khatam/groups/$id/invitations/accept';
  static String groupInvitationReject(String id) =>
      '/api/v1/khatam/groups/$id/invitations/reject';

  // User Settings
  static const String userSettings = '/api/v1/settings';
  static const String userTimezone = '/api/v1/me/timezone';

  // Reminders
  static const String reminders = '/api/v1/reminders';
  static const String remindersDisable = '/api/v1/reminders/disable';
  static const String remindersDevices = '/api/v1/reminders/devices';
  static String reminderOpened(String id) => '/api/v1/reminders/$id/opened';

  // Saved Verses & Bookmarks
  static const String savedVerses = '/api/v1/saved-verses';
  static const String savedVersesFavorite = '/api/v1/saved-verses/favorite';
  static const String savedVersesBookmark = '/api/v1/saved-verses/bookmark';
  static String savedVersesBookmarkDetail(String id) =>
      '/api/v1/saved-verses/bookmark/$id';
  static String savedVerseDetail(String id) => '/api/v1/saved-verses/$id';
  static const String savedVersesStatus = '/api/v1/saved-verses/status';

  // Notifications
  static const String notifications = '/api/v1/notifications';
  static const String notificationsUnreadCount =
      '/api/v1/notifications/unread-count';
  static const String notificationsReadAll = '/api/v1/notifications/read-all';
  static const String notificationPreferences =
      '/api/v1/notifications/preferences';
  static String notification(String id) => '/api/v1/notifications/$id';

  // Analytics
  static const String analytics = '/api/v1/analytics';

  // Inspiration
  static const String inspirationCategories = '/api/v1/inspiration/categories';
  static String inspirationCategory(String slug) =>
      '/api/v1/inspiration/categories/$slug';

  // Habit Tracker (gratis, tanpa tier) — `docs/api-contract.md` §12
  static const String habits = '/api/v1/habits';
  static String habitPrayerEntry(String prayerKey, String date) =>
      '/api/v1/habits/prayers/$prayerKey/entries/$date';
  static String habitEntry(String id, String date) =>
      '/api/v1/habits/$id/entries/$date';
  static String habitDetail(String id) => '/api/v1/habits/$id';

  // Weekly Recap
  static const String weeklyRecap = '/api/v1/recaps/weekly';

  // Milestones (Free, snapshot seumur hidup) §13.2
  static const String milestones = '/api/v1/milestones';

  // Calendar (jadwal berjalan: personal + Khatam Bareng, read-only) §11
  static const String calendar = '/api/v1/calendar';
  static const String calendarWeek = '/api/v1/calendar/week';
  static const String calendarDay = '/api/v1/calendar/day';
}
