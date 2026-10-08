import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/reader/reader_completion_policy.dart';
import 'package:qurafy_app/core/reader/reader_save_policy.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';

import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/dashboard/home_screen.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/khatam/domain/entities/khatam_schedule.dart';
import '../../features/khatam/domain/entities/reading_position.dart';
import '../../features/khatam/presentation/pages/create_plan_page.dart';
import '../../features/khatam/presentation/pages/khatam_archive_detail_page.dart';
import '../../features/khatam/presentation/pages/khatam_archive_page.dart';
import '../../features/khatam/presentation/pages/khatam_completion_page.dart';
import '../../features/khatam/presentation/pages/khatam_plan_page.dart';
import '../../features/khatam/presentation/pages/khatam_reader_page.dart';
import '../../features/khatam_group/presentation/bloc/group_reading_session/group_reading_session_bloc.dart';
import '../../features/khatam_group/presentation/bloc/group_reading_session/group_reading_session_state.dart';
import '../../features/khatam_group/presentation/pages/group_reader_page.dart';
import '../../features/khatam_group/presentation/reader/group_physical_reader_completion_policy.dart';
import '../../features/khatam_group/presentation/reader/group_reader_save_policy.dart';
import '../../features/khatam_group/presentation/pages/group_analytics_page.dart';
import '../../features/khatam_group/presentation/pages/group_history_detail_page.dart';
import '../../features/khatam_group/presentation/pages/group_history_page.dart';
import '../../features/khatam_group/presentation/pages/khatam_group_detail_page.dart';
import '../../features/khatam_group/presentation/pages/khatam_group_home_page.dart';
import '../../features/khatam_group/presentation/pages/khatam_group_manage_invite_page.dart';
import '../../features/khatam_group/presentation/pages/khatam_group_privacy_page.dart';
import '../../features/khatam_group/presentation/pages/khatam_group_rotation_board_page.dart';
import '../../features/khatam_group/presentation/pages/khatam_group_settings_page.dart';
import '../../features/notification/presentation/pages/notification_page.dart';
import '../../features/reminders/presentation/pages/reminder_settings_page.dart';
import '../../features/analytics/presentation/pages/analytics_page.dart';
import '../../features/weekly_recap/presentation/pages/weekly_recap_detail_page.dart';
import '../../features/quran/presentation/pages/quran_reader_page.dart';
import '../../features/read/presentation/pages/physical_timer_page.dart';
import '../../features/read/presentation/widgets/focus_mode_sheet.dart';
import '../../features/settings/presentation/pages/reader_preferences_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/settings/presentation/pages/bookmarks_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/subscription/presentation/pages/subscription_plans_page.dart';
import '../../features/surah/presentation/pages/surah_page.dart';
import '../di/injection.dart';
import '../monitoring/alice_service.dart';
import '../widgets/qf_loading_dialog.dart';
import 'params/physical_route_params.dart';

class AppRouter {
  AppRouter._();

  static const String splashPath = '/';
  static const String loginPath = '/login';
  static const String notificationPath = '/notifications';
  static const String notificationSettingsPath = '/settings/notifications';
  static const String reminderSettingsPath = '/settings/reminders';
  static const String analyticsPath = '/analytics';
  static const String weeklyRecapPath = '/recaps/weekly';
  static const String bookmarksPath = '/bookmarks';
  static const String dashboardPath = '/home/dashboard';
  static const String planPath = '/home/plan';
  static const String surahPath = '/home/surah';
  static const String settingsPath = '/home/settings';
  static const String quranReaderPath = '/quran/reader';

  /// Tab daftar Khatam Bareng (bagian dari shell bottom bar).
  static const String khatamGroupListPath = '/home/groups';

  /// Basis path detail grup. Layar turunan menambahkan segmennya sendiri, mis.
  /// `'$khatamGroupDetailPath/<id>/rotation'`.
  static const String khatamGroupDetailPath = '/khatam/groups';

  /// Riwayat grup: daftar grup lampau, dan detail satu grup riwayat.
  ///
  /// Sengaja **bukan** di bawah `/khatam/groups/...` supaya tak pernah bentrok
  /// dengan rute berparam `:groupId` di sana.
  static const String khatamGroupHistoryPath = '/khatam/history/groups';

  /// Analitik satu grup (`/khatam/groups/<id>/analytics`).
  static const String khatamGroupAnalyticsSegment = 'analytics';
  static const String createPlanPath = '/khatam/create';
  static const String khatamCompletionPath = '/khatam/completed';
  static const String khatamArchivePath = '/khatam/archive';
  static const String khatamReaderPath = '/khatam/reader';
  static const String physicalTimerPath = '/read/physical-timer';
  static const String readerPreferencesPath = '/settings/reader-preferences';
  static const String subscriptionPlansPath = '/subscription/plans';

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
      final startSurah = resumePos.surah != 0
          ? resumePos.surah
          : (schedule.startPosition.surah != 0
              ? schedule.startPosition.surah
              : 1);
      final startVerse = resumePos.verse != 0
          ? resumePos.verse
          : (schedule.startPosition.verse != 0
              ? schedule.startPosition.verse
              : 1);
      final endSurah = schedule.endPosition.surah != 0
          ? schedule.endPosition.surah
          : startSurah;
      final endVerse = schedule.endPosition.verse != 0
          ? schedule.endPosition.verse
          : startVerse;
      final endPage = schedule.endPosition.page != 0
          ? schedule.endPosition.page
          : 1;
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
      final startSurah = resumePos.surah != 0
          ? resumePos.surah
          : (schedule.startPosition.surah != 0
              ? schedule.startPosition.surah
              : 1);
      final startVerse = resumePos.verse != 0
          ? resumePos.verse
          : (schedule.startPosition.verse != 0
              ? schedule.startPosition.verse
              : 1);
      final startPage = resumePos.page != 0
          ? resumePos.page
          : (schedule.startPosition.page != 0
              ? schedule.startPosition.page
              : 1);
      final endSurah = schedule.endPosition.surah != 0
          ? schedule.endPosition.surah
          : startSurah;
      final endVerse = schedule.endPosition.verse != 0
          ? schedule.endPosition.verse
          : startVerse;
      final endPage = schedule.endPosition.page != 0
          ? schedule.endPosition.page
          : startPage;
      final scheduleQuery =
          '&scheduleId=${schedule.id}'
          '&startSurah=$startSurah'
          '&startVerse=$startVerse'
          '&startPage=$startPage'
          '&endSurah=$endSurah'
          '&endVerse=$endVerse'
          '&endPage=$endPage'
          '&title=${Uri.encodeComponent(schedule.formattedVerseRange)}'
          '&sessionCount=${schedule.sessionCount}'
          // Judul plan ikut dikirim supaya layar khatam selesai bisa menyebut
          // plan yang tuntas, siapa pun yang menuntaskannya.
          '&planTitle=${Uri.encodeComponent(planTitle ?? 'Target Khatam')}';
      return context.push<String>(
        '$khatamReaderPath?focus=$isFocusMode$scheduleQuery',
      );
    }
  }

  /// URL pembaca Khatam Bareng (grup) — memakai rute [khatamReaderPath]
  /// yang sama dengan pembaca individual, tetapi mengirimkan bendera
  /// `isGroup=true` beserta `groupId`/`slotId` agar halaman tahu bahwa penyimpanan
  /// sesi harus ditujukan ke endpoint grup, bukan endpoint jadwal individual.
  ///
  /// `resumeSurah`/`resumeVerse`/`resumePage`/`resumeJuz` mengirim **posisi
  /// lanjutan sesi** pemanggil (`RelaySlot.resumeFrom`, §3.20.0). Bila ada,
  /// posisi awal pembaca memakai resume alih-alih awal porsi, sehingga shell
  /// auto-scroll ke ayat berikutnya yang belum dibaca. Rentang ayat tetap
  /// dimuat dari server lewat `groupId`+`slotId`, jadi resume tidak mengubah
  /// cakupan porsi.
  ///
  /// Pemanggil cukup `context.push(AppRouter.groupReaderUrl(...))`.
  static String groupReaderUrl({
    required String groupId,
    required String slotId,
    required String title,
    required int startSurah,
    required int startVerse,
    required int endSurah,
    required int endVerse,
    bool focusMode = false,
    int? resumeSurah,
    int? resumeVerse,
    int? resumePage,
    int? resumeJuz,
    int? startPage,
  }) {
    final effectiveStartSurah = resumeSurah ?? startSurah;
    final effectiveStartVerse = resumeVerse ?? startVerse;
    final resumeQuery = resumeSurah != null && resumeVerse != null
        ? '&resumeSurah=$resumeSurah'
              '&resumeVerse=$resumeVerse'
              '&resumePage=${resumePage ?? startPage ?? 1}'
              '${resumeJuz != null ? '&resumeJuz=$resumeJuz' : ''}'
        : '';
    return '$khatamReaderPath'
        '?isGroup=true'
        '&groupId=$groupId'
        '&slotId=$slotId'
        '&title=${Uri.encodeComponent(title)}'
        '&startSurah=$effectiveStartSurah'
        '&startVerse=$effectiveStartVerse'
        '&startPage=${resumePage ?? startPage ?? 1}'
        '&endSurah=$endSurah'
        '&endVerse=$endVerse'
        '&focus=$focusMode'
        '$resumeQuery';
  }

  /// Membuka [FocusModeSheet] untuk porsi baca grup (Khatam Bareng).
  ///
  /// Mirip dengan [openFocusModeSheet] untuk jadwal personal, tetapi tidak
  /// menampilkan label "HARI KE-" (tidak relevan untuk grup) dan mengarahkan
  /// user ke [GroupReaderPage] (mode app) atau [PhysicalTimerPage] dengan
  /// [GroupReaderSavePolicy] (mode fisik).
  static void openGroupFocusModeSheet({
    required BuildContext context,
    required String groupId,
    required String slotId,
    required String title,
    required int startSurah,
    required int startVerse,
    required int endSurah,
    required int endVerse,
    int? endPage,
    int? startPage,
    int? resumeSurah,
    int? resumeVerse,
    int? resumePage,
    int? resumeJuz,
  }) {
    final hasResume = resumeSurah != null && resumeVerse != null;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FocusModeSheet(
        dayNumber: null,
        targetTitle: title,
        estimatedReading: null,
        isResume: hasResume,
        onStart: (isPhysical, isFocusMode) {
          if (isPhysical) {
            _navigateToGroupPhysicalTimer(
              context: context,
              groupId: groupId,
              slotId: slotId,
              title: title,
              startSurah: startSurah,
              startVerse: startVerse,
              endSurah: endSurah,
              endVerse: endVerse,
              endPage: endPage,
              isFocusMode: isFocusMode,
            );
          } else {
            context.push(
              groupReaderUrl(
                groupId: groupId,
                slotId: slotId,
                title: title,
                startSurah: startSurah,
                startVerse: startVerse,
                endSurah: endSurah,
                endVerse: endVerse,
                startPage: startPage,
                resumeSurah: resumeSurah,
                resumeVerse: resumeVerse,
                resumePage: resumePage,
                resumeJuz: resumeJuz,
                focusMode: isFocusMode,
              ),
            );
          }
        },
      ),
    );
  }

  /// Navigasi ke [PhysicalTimerPage] dengan konfigurasi penyimpanan grup.
  static void _navigateToGroupPhysicalTimer({
    required BuildContext context,
    required String groupId,
    required String slotId,
    required String title,
    required int startSurah,
    required int startVerse,
    required int endSurah,
    required int endVerse,
    int? endPage,
    required bool isFocusMode,
  }) {
    final groupReadingSessionBloc = getIt<GroupReadingSessionBloc>();
    final savePolicy = GroupReaderSavePolicy(
      groupReadingSessionBloc,
      groupId,
      slotId,
    );
    final completionPolicy = const GroupPhysicalReaderCompletionPolicy();

    // Mode fisik sengaja **tidak** memakai posisi resume: `PhysicalTimerParams`
    // mensyaratkan `start <= end` dan timer mengukur durasi bacaan dari awal
    // porsi. Yang mengikuti posisi lanjutan adalah mode app (reader page).
    context.push(
      '$physicalTimerPath?focus=$isFocusMode'
      '&scheduleId=$slotId'
      '&startSurah=$startSurah'
      '&startVerse=$startVerse'
      '&endSurah=$endSurah'
      '&endVerse=$endVerse'
      '&endPage=${endPage ?? 1}'
      '&dayNumber=1'
      '&totalDays=1'
      '&planTitle=${Uri.encodeComponent(title)}'
      '&targetTitle=${Uri.encodeComponent(title)}',
      extra: _GroupPhysicalTimerConfig(
        savePolicy: savePolicy,
        completionPolicy: completionPolicy,
        stateListenerBuilder: (innerContext, child) =>
            BlocProvider<GroupReadingSessionBloc>.value(
              value: groupReadingSessionBloc,
              child: BlocListener<GroupReadingSessionBloc,
                  GroupReadingSessionState>(
                listener: (context, state) {
                  if (state is GroupReadingSessionSaved) {
                    QfLoadingDialog.hide(context);
                    if (context.mounted) context.pop();
                  } else if (state is GroupReadingSessionError) {
                    QfLoadingDialog.hide(context);
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(state.message)));
                  }
                },
                child: child,
              ),
            ),
      ),
    );
  }

  /// Membuka layar khatam selesai.
  ///
  /// Angkanya dikirim sebagai query, sama seperti rute lain di berkas ini, dan
  /// bukan lewat `extra`: `extra` hilang begitu rute disusun ulang dari URL,
  /// sedangkan halaman ini harus tetap bisa dibuka kembali dengan angkanya utuh.
  ///
  /// [replace] dipakai saat layar ini menggantikan sesi baca yang baru selesai —
  /// user tidak perlu kembali ke sesi yang sudah tuntas.
  static Future<void> openKhatamCompletion({
    required BuildContext context,
    required int daysDone,
    required int totalDays,
    required int percentCompleted,
    required int streakDays,
    DateTime? completedAt,
    String? planTitle,
    bool replace = false,
  }) {
    final completed = (completedAt ?? DateTime.now()).toIso8601String();
    final query =
        '?daysDone=$daysDone'
        '&totalDays=$totalDays'
        '&percent=$percentCompleted'
        '&streak=$streakDays'
        '&completedAt=${Uri.encodeComponent(completed)}'
        '${planTitle == null ? '' : '&planTitle=${Uri.encodeComponent(planTitle)}'}';

    final location = '$khatamCompletionPath$query';

    // `pushReplacement` di go_router 14 mengembalikan `void`, jadi yang bisa
    // ditunggu hanya jalur `push`. Pemanggil yang menggantikan sesi baca tidak
    // menunggu apa pun dari layar ini.
    if (replace) {
      context.pushReplacement(location);
      return Future<void>.value();
    }

    return context.push<void>(location);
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

  static Future<T?> openCreatePlan<T>({
    required BuildContext context,
    String? initialName,
  }) {
    final bloc = (() {
      try {
        return context.read<KhatamPlanBloc>();
      } catch (_) {
        return getIt<KhatamPlanBloc>();
      }
    })();

    final query = initialName == null
        ? ''
        : '?initialName=${Uri.encodeComponent(initialName)}';
    return context.push<T>('$createPlanPath$query', extra: bloc);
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
        redirect: (context, state) => reminderSettingsPath,
      ),
      GoRoute(
        path: reminderSettingsPath,
        builder: (context, state) => const ReminderSettingsPage(),
      ),
      GoRoute(
        path: analyticsPath,
        builder: (context, state) => const AnalyticsPage(),
      ),
      GoRoute(
        path: weeklyRecapPath,
        builder: (context, state) => WeeklyRecapDetailPage(
          weekStart: state.uri.queryParameters['weekStart'],
        ),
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
          final khatamPlanBloc = state.extra as KhatamPlanBloc;

          return CreatePlanPage(
            initialName: initialName,
            khatamPlanBloc: khatamPlanBloc,
          );
        },
      ),
      GoRoute(
        path: khatamArchivePath,
        builder: (context, state) => const KhatamArchivePage(),
      ),
      GoRoute(
        path: '$khatamArchivePath/:planId',
        builder: (context, state) => KhatamArchiveDetailPage(
          planId: state.pathParameters['planId'] ?? '',
        ),
      ),
      // Layar turunan Khatam Bareng. Tab "Bareng" berada di dalam shell di
      // bawah dan langsung menampilkan grup pengguna; rute ini hanya untuk
      // membuka satu grup lewat tautan langsung.
      GoRoute(
        path: khatamGroupHistoryPath,
        builder: (context, state) => const GroupHistoryPage(),
      ),
      GoRoute(
        path: '$khatamGroupHistoryPath/:groupId',
        builder: (context, state) => GroupHistoryDetailPage(
          groupId: state.pathParameters['groupId'] ?? '',
        ),
      ),
      GoRoute(
        path: '$khatamGroupDetailPath/:groupId',
        builder: (context, state) => KhatamGroupDetailPage(
          groupId: state.pathParameters['groupId'] ?? '',
        ),
      ),
      GoRoute(
        path: '$khatamGroupDetailPath/:groupId/rotation',
        builder: (context, state) => KhatamGroupRotationBoardPage(
          groupId: state.pathParameters['groupId'] ?? '',
        ),
      ),
      GoRoute(
        path: '$khatamGroupDetailPath/:groupId/$khatamGroupAnalyticsSegment',
        builder: (context, state) =>
            GroupAnalyticsPage(groupId: state.pathParameters['groupId'] ?? ''),
      ),
      GoRoute(
        path: '$khatamGroupDetailPath/:groupId/invite',
        builder: (context, state) => KhatamGroupManageInvitePage(
          groupId: state.pathParameters['groupId'] ?? '',
        ),
      ),
      GoRoute(
        path: '$khatamGroupDetailPath/:groupId/settings',
        builder: (context, state) => KhatamGroupSettingsPage(
          groupId: state.pathParameters['groupId'] ?? '',
        ),
      ),
      GoRoute(
        path: '$khatamGroupDetailPath/:groupId/privacy',
        builder: (context, state) => KhatamGroupPrivacyPage(
          groupId: state.pathParameters['groupId'] ?? '',
        ),
      ),
      GoRoute(
        path: khatamCompletionPath,
        builder: (context, state) {
          final query = state.uri.queryParameters;

          return KhatamCompletionPage(
            planTitle: query['planTitle'],
            daysDone: int.tryParse(query['daysDone'] ?? '') ?? 0,
            totalDays: int.tryParse(query['totalDays'] ?? '') ?? 0,
            percentCompleted: int.tryParse(query['percent'] ?? '') ?? 0,
            streakDays: int.tryParse(query['streak'] ?? '') ?? 0,
            // Tanggal yang tidak terbaca jatuh ke waktu sekarang: lebih baik
            // layarnya tetap tampil dengan tanggal hari ini daripada gagal
            // dibuka karena satu parameter.
            completedAt:
                DateTime.tryParse(query['completedAt'] ?? '') ?? DateTime.now(),
          );
        },
      ),
      GoRoute(
        path: khatamReaderPath,
        builder: (context, state) {
          final title = state.uri.queryParameters['title'] ?? '';
          final scheduleId = state.uri.queryParameters['scheduleId'];
          final isFocus = state.uri.queryParameters['focus'] == 'true';
          final isGroup = state.uri.queryParameters['isGroup'] == 'true';
          final groupId = state.uri.queryParameters['groupId'];
          final slotId = state.uri.queryParameters['slotId'];
          final startSurah =
              int.tryParse(state.uri.queryParameters['startSurah'] ?? '') ?? 1;
          final startVerse =
              int.tryParse(state.uri.queryParameters['startVerse'] ?? '') ?? 1;
          final startPage =
              int.tryParse(state.uri.queryParameters['startPage'] ?? '') ?? 1;
          final startJuz = int.tryParse(
            state.uri.queryParameters['startJuz'] ?? '',
          );

          // Posisi lanjutan sesi grup (`RelaySlot.resumeFrom`, §3.20.0). Bila
          // ada, pembaca grup membuka & auto-scroll di sini, bukan di awal
          // porsi. Rentang ayat tetap dimuat dari server, jadi resume tidak
          // mempersempit porsi.
          final resumeSurah = int.tryParse(
            state.uri.queryParameters['resumeSurah'] ?? '',
          );
          final resumeVerse = int.tryParse(
            state.uri.queryParameters['resumeVerse'] ?? '',
          );
          final resumePage = int.tryParse(
            state.uri.queryParameters['resumePage'] ?? '',
          );
          final resumeJuz = int.tryParse(
            state.uri.queryParameters['resumeJuz'] ?? '',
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

          final startPosition = ReadingPosition(
            page: startPage,
            surah: startSurah,
            verse: startVerse,
            juz: startJuz ?? 0,
            surahNameId: '',
            surahNameArabic: '',
          );
          final endPosition =
              (endPage != null || endSurah != null || endVerse != null)
              ? ReadingPosition(
                  page: endPage ?? startPage,
                  surah: endSurah ?? startSurah,
                  verse: endVerse ?? startVerse,
                  juz: startJuz ?? 0,
                  surahNameId: '',
                  surahNameArabic: '',
                )
              : null;

          // Group sessions resolve to the dedicated [GroupReaderPage], which
          // targets GroupReadingSessionBloc and loads verses from a slot range.
          if (isGroup) {
            if (groupId == null || slotId == null) {
              throw MissingPluginException('Missing group/slot ids');
            }
            // Posisi awal grup memakai `resumeFrom` bila ada; kalau tidak,
            // jatuh ke awal porsi (`startPosition`). Shell akan auto-scroll ke
            // ayat ini lewat `_findInitialVerseIndex`.
            final hasResume = resumeSurah != null && resumeVerse != null;
            final groupStartPosition = hasResume
                ? ReadingPosition(
                    page: resumePage ?? startPage,
                    surah: resumeSurah,
                    verse: resumeVerse,
                    juz: resumeJuz ?? startJuz ?? 0,
                    surahNameId: '',
                    surahNameArabic: '',
                  )
                : startPosition;
            return GroupReaderPage(
              title: title,
              groupId: groupId,
              slotId: slotId,
              initialFocusMode: isFocus,
              startPosition: groupStartPosition,
              endPosition: endPosition,
              hasResume: hasResume,
            );
          }

          // Sesi individual tetap wajib scheduleId.
          if (scheduleId == null) {
            throw MissingPluginException("Missing Schedule id");
          }

          return KhatamReaderPage(
            title: title,
            scheduleId: scheduleId,
            initialSessionCount: sessionCount,
            initialFocusMode: isFocus,
            planTitle: state.uri.queryParameters['planTitle'],
            isGroupSession: false,
            startPosition: startPosition,
            endPosition: endPosition,
          );
        },
      ),
      GoRoute(
        path: readerPreferencesPath,
        builder: (context, state) => const ReaderPreferencesPage(),
      ),
      GoRoute(
        path: subscriptionPlansPath,
        builder: (context, state) => const SubscriptionPlansPage(),
      ),
      GoRoute(
        path: physicalTimerPath,
        builder: (context, state) {
          final params = PhysicalTimerParams.tryParse(
            state.uri.queryParameters,
          )!;

          // Bila `extra` berisi konfigurasi grup, pakai policy & listener
          // grup; selain itu, jalankan mode personal default.
          final groupConfig = state.extra;
          if (groupConfig is _GroupPhysicalTimerConfig) {
            return PhysicalTimerPage(
              params: params,
              savePolicy: groupConfig.savePolicy,
              completionPolicy: groupConfig.completionPolicy,
              stateListenerBuilder: groupConfig.stateListenerBuilder,
            );
          }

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
          // Urutan branch harus sama persis dengan urutan item bottom bar
          // (`HomeScreen`): 0 Home, 1 Plan, 2 Surah, 3 Bareng, 4 Settings.
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: khatamGroupListPath,
                pageBuilder: (context, state) => const NoTransitionPage(
                  key: ValueKey('khatam_group_home'),
                  child: KhatamGroupHomePage(),
                ),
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

/// Configuration untuk membuka [PhysicalTimerPage] dalam mode grup (Khatam
/// Bareng). Dikirim lewat GoRouter `extra` karena policy dan listener-nya
/// membutuhkan instance [GroupReadingSessionBloc] yang tidak bisa direpresentasi
/// dalam query string.
class _GroupPhysicalTimerConfig {
  final ReaderSavePolicy savePolicy;
  final ReaderCompletionPolicy completionPolicy;
  final Widget Function(BuildContext context, Widget child)
  stateListenerBuilder;

  const _GroupPhysicalTimerConfig({
    required this.savePolicy,
    required this.completionPolicy,
    required this.stateListenerBuilder,
  });
}
