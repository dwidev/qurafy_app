import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';

import '../di/injection.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/dashboard/guest_shell.dart';
import '../../features/dashboard/home_screen.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/inspiration/presentation/pages/inspiration_detail_page.dart';
import '../../features/inspiration/presentation/pages/inspiration_page.dart';
import '../../features/quran/domain/entities/position.dart';
import '../../features/khatam/presentation/pages/create_plan_page.dart';
import '../../features/khatam/presentation/pages/khatam_archive_detail_page.dart';
import '../../features/khatam/presentation/pages/khatam_archive_page.dart';
import '../../features/khatam/presentation/pages/khatam_completion_page.dart';
import '../../features/khatam/presentation/pages/haid_pause_page.dart';
import '../../features/khatam/presentation/pages/khatam_plan_page.dart';
import '../../features/khatam/presentation/pages/khatam_reader_page.dart';
import '../../features/khatam_group/presentation/pages/detail/group_analytics_page.dart';
import '../../features/khatam_group/presentation/pages/detail/group_member_analytics_page.dart';
import '../../features/khatam_group/presentation/pages/group_history_detail_page.dart';
import '../../features/khatam_group/presentation/pages/group_history_page.dart';
import '../../features/khatam_group/presentation/pages/group_physical_timer_page.dart';
import '../../features/khatam_group/presentation/pages/group_reader_page.dart';
import '../../features/khatam_group/presentation/pages/detail/khatam_group_detail_page.dart';
import '../../features/khatam_group/presentation/pages/khatam_group_home_page.dart';
import '../../features/legal/presentation/pages/legal_page.dart';
import '../../features/khatam_group/presentation/pages/detail/khatam_group_manage_invite_page.dart';
import '../../features/khatam_group/presentation/pages/detail/khatam_group_privacy_page.dart';
import '../../features/khatam_group/presentation/pages/detail/khatam_group_rotation_board_page.dart';
import '../../features/khatam_group/presentation/pages/detail/khatam_group_settings_page.dart';
import '../../features/notification/presentation/pages/notification_info_page.dart';
import '../../features/notification/presentation/pages/notification_page.dart';
import '../../features/notification/presentation/pages/notification_settings_page.dart';
import '../../features/onboarding/presentation/cubit/onboarding_intro_cubit.dart';
import '../../features/onboarding/presentation/pages/onboarding_intro_page.dart';
import '../../features/analytics/presentation/pages/analytics_page.dart';
import '../../features/journey/presentation/pages/journey_calendar_page.dart';
import '../../features/milestone/presentation/pages/milestone_activity_page.dart';
import '../../features/milestone/presentation/pages/milestone_page.dart';
import '../../features/weekly_recap/presentation/pages/weekly_recap_detail_page.dart';
import '../../features/media_player/presentation/pages/media_player_page.dart';
import '../../features/quran/presentation/pages/quran_reader_page.dart';
import '../../features/khatam/presentation/pages/khatam_mushaf_page.dart';
import '../../features/quran/presentation/pages/quran_mushaf_page.dart';
import '../../features/quran/presentation/pages/tajweed_info_page.dart';
import '../../features/tafsir/presentation/pages/tafsir_page.dart';
import '../data/quran_data.dart';
import '../localization/locale_cubit.dart';
import '../../features/read/presentation/pages/physical_timer_page.dart';
import '../../features/prayer_time/presentation/pages/adhan_settings_page.dart';
import '../../features/qibla/presentation/pages/qibla_page.dart';
import '../../features/haid/presentation/pages/haid_tracker_page.dart';
import '../../features/settings/presentation/pages/reader_preferences_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/share_card/presentation/pages/share_card_page.dart';
import '../../features/share_card/presentation/pages/share_card_session_loader_page.dart';
import '../../features/share_card/presentation/share_card_data.dart';
import '../../features/zakat/presentation/pages/zakat_calculator_page.dart';
import '../../features/zikir/presentation/pages/zikir_counter_page.dart';
import '../../features/settings/presentation/pages/bookmarks_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/subscription/presentation/cubit/entitlement_state.dart';
import '../../features/subscription/presentation/pages/manage_subscription_page.dart';
import '../../features/subscription/presentation/pages/pro_promotion_page.dart';
import '../../features/subscription/presentation/pages/subscription_plans_page.dart';
import '../../features/subscription/presentation/pages/support_qurafy_page.dart';
import '../../features/habit_tracker/presentation/pages/habit_tracker_page.dart';
import '../../features/surah/presentation/pages/surah_page.dart';
import '../../features/hifz/presentation/pages/hifz_empty_page.dart';
import '../../features/hifz/presentation/pages/hifz_home_page.dart';
import '../../features/hifz/presentation/pages/hifz_goal_page.dart';
import '../../features/hifz/presentation/pages/hifz_murajaah_page.dart';
import '../../features/hifz/presentation/pages/hifz_session_page.dart';
import '../../features/hifz/presentation/pages/hifz_session_debug_page.dart';
import '../../features/hifz/presentation/pages/hifz_recite_page.dart';
import '../../features/ramadan/presentation/pages/ramadan_calendar_page.dart';
import '../../features/ramadan/presentation/pages/ramadan_collection_page.dart';
import '../../features/ramadan/presentation/pages/ramadan_home_page.dart';
import '../../features/ramadan/presentation/pages/ramadan_hub_page.dart';
import '../../features/ramadan/presentation/pages/ramadan_plan_page.dart';
import '../../features/ramadan/presentation/pages/ramadan_settings_page.dart';
import '../../features/ramadan/presentation/pages/ramadan_share_preview_page.dart';
import '../monitoring/alice_service.dart';
import 'params/physical_route_params.dart';
import 'params/tafsir_route_params.dart';

class AppRouter {
  AppRouter._();
  static String _lastUserId = '';

  static String get authUserKey {
    final state = getIt<AuthBloc>().state;
    if (state is Authenticated) {
      _lastUserId = state.user.id;
      return state.user.id;
    }

    return _lastUserId;
  }

  static const String splashPath = '/';
  static const String loginPath = '/login';

  /// Jalur baca Quran untuk pengguna **tanpa login** (guest).
  ///
  /// Ini adalah `StatefulShellRoute` terpisah dari shell ber-akun: guest hanya
  /// melihat daftar surah + tombol "Masuk", tanpa bottom bar lima tab.
  static const String guestQuranPath = '/quran';
  static const String notificationPath = '/notifications';
  static const String notificationSettingsPath = '/settings/notifications';
  static const String notificationInfoPath = NotificationInfoPage.path;
  static const String analyticsPath = '/analytics';
  static const String inspirationPath = InspirationPage.path;
  static const String weeklyRecapPath = '/recaps/weekly';
  static const String shareCardPath = '/share-card';
  static const String shareCardSessionPath = '/share-card/tilawah';
  static const String journeyCalendarPath = '/journey/calendar';
  static const String bookmarksPath = '/bookmarks';
  static const String milestonesPath = '/milestones';
  static const String milestoneActivitiesPath = '/milestones/activities';
  static const String dashboardPath = '/home/dashboard';
  static const String planPath = '/home/plan';
  static const String surahPath = '/home/surah';
  static const String settingsPath = '/home/settings';
  static const String mediaPlayerPath = '/player';
  static const String quranReaderPath = '/quran/reader';
  static const String quranMushafPath = '/quran/mushaf';
  static const String tajweedInfoPath = TajweedInfoPage.path;
  static const String tafsirPath = TafsirPage.path;

  /// Rute reader mushaf mode sesi plan khatam (timer, target, blur ayat).
  static const String khatamMushafPath = '/khatam/mushaf';

  /// Rute pembaca mushaf langsung (kompatibilitas backwards).
  static const String mushafPreviewPath = '/mushaf-preview';

  static const String onboardingIntroPath = OnboardingIntroPage.path;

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
  static const String adhanSettingsPath = '/settings/adhan';
  static const String haidTrackerPath = HaidTrackerPage.path;
  static const String haidPausePath = HaidPausePage.path;

  /// Alat bantu di halaman Pengaturan.
  static const String qiblaPath = '/settings/qibla';
  static const String zakatCalculatorPath = '/settings/zakat';
  static const String zikirCounterPath = '/settings/zikir';

  /// Mode Ramadan 1448 H (pratinjau UI lokal tanpa backend).
  static const String ramadanHomePath = '/ramadan';
  static const String ramadanHubPath = '/ramadan/hub';
  static const String ramadanPlanPath = '/ramadan/plan';
  static const String ramadanCalendarPath = '/ramadan/calendar';
  static const String ramadanCollectionPath = '/ramadan/collection';
  static const String ramadanSharePath = '/ramadan/share';
  static const String ramadanSettingsPath = '/ramadan/settings';
  static const String subscriptionPlansPath = '/subscription/plans';
  static const String manageSubscriptionPath = '/subscription/manage';
  static const String supportQurafyPath = '/subscription/support';
  static const String proPromotionPath = '/subscription/pro-promotion';
  static const String habitTrackerPath = '/habits';

  /// Mode hafalan (Hifz) — prototype UI, data dummy tanpa API.
  ///
  /// Saat pertama dibuka, layar rencana menampilkan overlay pengantar
  /// (animasi dengar → uji) di atasnya, lalu overlay menutup sendiri.
  static const String hifzPath = '/hifz';
  static const String hifzGoalPath = '/hifz/goal';
  static const String hifzPlanPath = '/hifz/plan';
  static const String hifzMurajaahPath = '/hifz/murajaah';
  static const String hifzSessionPathRoot = '/hifz/session';
  static const String hifzRecitePathRoot = '/hifz/recite';

  /// Muraja'ah bebas pada halaman awal satu surah.
  static String hifzMurajaahRoute(int page) => '$hifzMurajaahPath?page=$page';

  /// Galeri debug sesi hafalan — hanya dibuka di mode debug.
  static const String hifzSessionDebugPath = '/hifz/session/debug';

  static String hifzSessionPath(String title, {int? page}) => page == null
      ? '$hifzSessionPathRoot?title=${Uri.encodeComponent(title)}'
      : '$hifzSessionPathRoot?title=${Uri.encodeComponent(title)}&page=$page';

  static String hifzRecitePath(String title, {int ayah = 1}) =>
      '$hifzRecitePathRoot?title=${Uri.encodeComponent(title)}&ayah=$ayah';

  /// Tujuan setelah login atau izin lokasi: promo Pro untuk semua yang bukan
  /// Pro. Status yang gagal dimuat atau tidak kunjung pasti diperlakukan sama
  /// seperti Gratis, jadi promo tetap tampil.
  static String destinationAfterAuth(EntitlementState entitlement) =>
      entitlement.isPro ? dashboardPath : proPromotionPath;

  /// Membangun halaman modal penuh dengan transisi muncul dari bawah ke atas
  /// (`Offset(0, 1)` → `Offset.zero`), menghormati `disableAnimations` (§6).
  static CustomTransitionPage<void> buildProPromotionPage({
    required LocalKey pageKey,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: pageKey,
      child: child,
      fullscreenDialog: true,
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
        if (MediaQuery.disableAnimationsOf(context)) return pageChild;
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, 1.0),
            end: Offset.zero,
          ).animate(curved),
          child: pageChild,
        );
      },
    );
  }

  static final GoRouter router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: splashPath,
    // Pemasangan pertama langsung ke perkenalan, tanpa splash. Pengguna lama
    // (flag sudah ada) tetap melihat splash seperti biasa.
    redirect: (context, state) {
      if (state.matchedLocation == splashPath &&
          !getIt<OnboardingIntroCubit>().state) {
        return onboardingIntroPath;
      }
      return null;
    },

    routes: [
      GoRoute(
        path: splashPath,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: guestQuranPath,
        builder: (context, state) => const GuestShell(),
      ),
      GoRoute(
        path: onboardingIntroPath,
        builder: (context, state) => OnboardingIntroPage(
          // Selesai onboarding langsung ke login, tanpa splash di antaranya.
          // `go` mengganti lokasi (bukan push), jadi splash/onboarding tidak
          // tersisa di stack dan tidak bisa di-back dari login.
          onDone: () {
            // Pengguna terautentikasi tidak mungkin sampai di sini pada alur
            // first install (flag diset sebelum login); dijaga saja supaya
            // tidak membuka halaman login untuk sesi yang sudah masuk.
            final authenticated = getIt<AuthBloc>().state is Authenticated;
            context.go(authenticated ? dashboardPath : loginPath);
          },
        ),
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
        path: NotificationInfoPage.path,
        builder: (context, state) => const NotificationInfoPage(),
      ),
      GoRoute(
        path: LegalPage.privacyPath,
        builder: (context, state) => const LegalPage(
          title: 'Kebijakan Privasi',
          path: '/webview/privacy',
        ),
      ),
      GoRoute(
        path: LegalPage.termsPath,
        builder: (context, state) => const LegalPage(
          title: 'Syarat & Ketentuan',
          path: '/webview/terms',
        ),
      ),
      GoRoute(
        path: adhanSettingsPath,
        builder: (context, state) => const AdhanSettingsPage(),
      ),
      GoRoute(
        path: haidPausePath,
        builder: (context, state) => BlocProvider(
          create: (_) => getIt<KhatamPlanBloc>()
            ..add(
              LoadActivePlanOverviewEvent(
                language: context.read<LocaleCubit>().state.code,
              ),
            ),
          child: const HaidPausePage(),
        ),
      ),
      GoRoute(
        path: haidTrackerPath,
        builder: (context, state) => const HaidTrackerPage(),
      ),
      GoRoute(path: qiblaPath, builder: (context, state) => const QiblaPage()),
      GoRoute(
        path: zakatCalculatorPath,
        builder: (context, state) => const ZakatCalculatorPage(),
      ),
      GoRoute(
        path: zikirCounterPath,
        builder: (context, state) => const ZikirCounterPage(),
      ),
      GoRoute(
        path: analyticsPath,
        builder: (context, state) => const AnalyticsPage(),
      ),
      GoRoute(
        path: inspirationPath,
        builder: (context, state) => const InspirationPage(),
      ),
      GoRoute(
        path: '$inspirationPath/:slug',
        builder: (context, state) =>
            InspirationDetailPage(slug: state.pathParameters['slug'] ?? ''),
      ),
      GoRoute(
        path: weeklyRecapPath,
        builder: (context, state) => WeeklyRecapDetailPage(
          weekStart: state.uri.queryParameters['weekStart'],
        ),
      ),
      GoRoute(
        path: shareCardPath,
        builder: (context, state) {
          final extra = state.extra;
          return ShareCardPage(
            data: extra is ShareCardVerseData ? extra : null,
          );
        },
      ),
      GoRoute(
        path: shareCardSessionPath,
        builder: (context, state) => ShareCardSessionLoaderPage(
          reference: shareCardSessionReferenceFromQuery(
            state.uri.queryParameters,
          ),
        ),
      ),
      GoRoute(
        path: journeyCalendarPath,
        builder: (context, state) => const JourneyCalendarPage(),
      ),
      GoRoute(
        path: bookmarksPath,
        builder: (context, state) => const BookmarksPage(),
      ),
      GoRoute(
        path: milestonesPath,
        builder: (context, state) => const MilestonePage(),
      ),
      GoRoute(
        path: milestoneActivitiesPath,
        builder: (context, state) => const MilestoneActivityPage(),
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
        path: mediaPlayerPath,
        redirect: (context, state) {
          final authState = getIt<AuthBloc>().state;
          if (authState is! Authenticated) {
            return loginPath;
          }
          return null;
        },
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: const MediaPlayerPage(),
          transitionDuration: const Duration(milliseconds: 320),
          reverseTransitionDuration: const Duration(milliseconds: 240),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (MediaQuery.disableAnimationsOf(context)) return child;
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.0, 1.0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: quranMushafPath,
        builder: (context, state) {
          final page =
              int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 1;
          return QuranMushafPage(initialPage: page);
        },
      ),
      GoRoute(
        path: tajweedInfoPath,
        builder: (context, state) => const TajweedInfoPage(),
      ),
      GoRoute(
        path: tafsirPath,
        builder: (context, state) {
          final extra = state.extra;
          return TafsirPage(params: extra is TafsirRouteParams ? extra : null);
        },
      ),
      GoRoute(
        path: khatamMushafPath,
        builder: (context, state) {
          final query = state.uri.queryParameters;
          final page = int.tryParse(query['page'] ?? '') ?? 1;
          final startSurah = int.tryParse(query['startSurah'] ?? '');
          final startVerse = int.tryParse(query['startVerse'] ?? '');
          final endSurah = int.tryParse(query['endSurah'] ?? '');
          final endVerse = int.tryParse(query['endVerse'] ?? '');
          final startPage = int.tryParse(query['startPage'] ?? '');
          final endPage = int.tryParse(query['endPage'] ?? '');
          final startJuz = int.tryParse(query['juz'] ?? '') ?? 0;
          final endJuz = int.tryParse(query['endJuz'] ?? '') ?? startJuz;

          final startInfo =
              (startSurah != null && startSurah >= 1 && startSurah <= 114)
              ? quranSurahs[startSurah - 1]
              : null;
          final endInfo = (endSurah != null && endSurah >= 1 && endSurah <= 114)
              ? quranSurahs[endSurah - 1]
              : null;

          return KhatamMushafPage(
            initialPage: page,
            planTitle: query['planTitle'],
            targetTitle: query['targetTitle'],
            scheduleId: query['scheduleId'],
            groupId: query['isGroup'] == 'true' ? query['groupId'] : null,
            slotId: query['isGroup'] == 'true' ? query['slotId'] : null,
            startPosition: (startSurah != null && startVerse != null)
                ? Position(
                    page: startPage ?? page,
                    surah: startSurah,
                    verse: startVerse,
                    juz: startJuz,
                    surahNameId: startInfo?.name ?? '',
                    surahNameArabic: startInfo?.arabicName ?? '',
                  )
                : null,
            endPosition: (endSurah != null && endVerse != null)
                ? Position(
                    page: endPage ?? page,
                    surah: endSurah,
                    verse: endVerse,
                    juz: endJuz,
                    surahNameId: endInfo?.name ?? '',
                    surahNameArabic: endInfo?.arabicName ?? '',
                  )
                : null,
          );
        },
      ),
      GoRoute(
        path: mushafPreviewPath,
        builder: (context, state) {
          final page =
              int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 1;
          return QuranMushafPage(initialPage: page);
        },
      ),
      GoRoute(
        path: createPlanPath,
        builder: (context, state) {
          final initialName = state.uri.queryParameters['initialName'];
          final initialDurationDays = int.tryParse(
            state.uri.queryParameters['durationDays'] ?? '',
          );
          final khatamPlanBloc = state.extra as KhatamPlanBloc;

          return CreatePlanPage(
            initialName: initialName,
            initialDurationDays: initialDurationDays,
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
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return KhatamGroupRotationBoardPage(
            groupId: state.pathParameters['groupId'] ?? '',
            // Host dioper lewat rute (seperti layar Analitik) supaya papan tak
            // perlu memuat Detail hanya demi ikon info bagian terbuka.
            isHost: query['host'] == '1',
            // Syarat tombol "Susun ulang" datang dari `canRegenerateRelay`
            // Detail (§3.20.3) — endpoint papan (§3.20.4) tak punya field itu,
            // jadi nilainya dioper lewat rute alih-alih ditebak di sini.
            canRegenerate: query['regenerate'] == '1',
          );
        },
      ),
      GoRoute(
        path: '$khatamGroupDetailPath/:groupId/$khatamGroupAnalyticsSegment',
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return GroupAnalyticsPage(
            groupId: state.pathParameters['groupId'] ?? '',
            // Identitas grup dioper lewat rute supaya layar ini tak perlu memuat
            // Detail (`GET /groups/{id}`) hanya demi kepala halaman — payload
            // analitik (§3.20.14) tak membawa nama/mode/jumlah anggota.
            groupName: query['groupName'],
            mode: query['mode'],
            memberCount: int.tryParse(query['members'] ?? ''),
            viewerIsHost: query['host'] == '1',
            // Grup berakhir: progres seluruh anggota dibuka, termasuk yang
            // menyembunyikan progresnya (data historis read-only).
            revealProgress: query['reveal'] == '1',
            // Rentang grup untuk membatasi navigasi bulan kalender; format
            // query YYYY-MM-DD, nilai kosong/tak valid menjadi null.
            startDate: DateTime.tryParse(query['startDate'] ?? ''),
            targetDate: DateTime.tryParse(query['targetDate'] ?? ''),
          );
        },
      ),
      GoRoute(
        path:
            '$khatamGroupDetailPath/:groupId/$khatamGroupAnalyticsSegment'
            '/member/:userId',
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return GroupMemberAnalyticsPage(
            groupId: state.pathParameters['groupId'] ?? '',
            userId: state.pathParameters['userId'] ?? '',
            memberName: query['name'],
            viewerIsHost: query['host'] == '1',
          );
        },
      ),
      GoRoute(
        path: '$khatamGroupDetailPath/:groupId/invite',
        builder: (context, state) => KhatamGroupManageInvitePage(
          groupId: state.pathParameters['groupId'] ?? '',
          // Nama grup dioper lewat rute supaya layar ini tak perlu memuat
          // Detail (`GET /groups/{id}`) hanya demi satu string.
          groupName: state.uri.queryParameters['groupName'],
        ),
      ),
      GoRoute(
        path: '$khatamGroupDetailPath/:groupId/settings',
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return KhatamGroupSettingsPage(
            groupId: state.pathParameters['groupId'] ?? '',
            // Nama & tanggal target dioper lewat rute supaya layar ini tak perlu
            // memuat Detail (`GET /groups/{id}`) hanya demi dua field ini.
            groupName: query['groupName'],
            targetDate: query['targetDate'],
          );
        },
      ),
      GoRoute(
        path: '$khatamGroupDetailPath/:groupId/privacy',
        builder: (context, state) => KhatamGroupPrivacyPage(
          groupId: state.pathParameters['groupId'] ?? '',
          // Visibilitas pemanggil dioper lewat rute supaya layar ini tak perlu
          // memuat Detail (`GET /groups/{id}`) hanya demi satu boolean. Bawaan
          // `true` (terlihat) selaras kontrak §3.20.0.
          visibilityOn: state.uri.queryParameters['visibility'] != '0',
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

          final startPosition = Position(
            page: startPage,
            surah: startSurah,
            verse: startVerse,
            juz: startJuz ?? 0,
            surahNameId: '',
            surahNameArabic: '',
          );
          final endPosition =
              (endPage != null || endSurah != null || endVerse != null)
              ? Position(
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
                ? Position(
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
        builder: (context, state) => ReaderPreferencesPage(
          lockMode: state.uri.queryParameters['lockMode'] == 'true',
        ),
      ),
      GoRoute(
        path: subscriptionPlansPath,
        parentNavigatorKey: navigatorKey,
        pageBuilder: (context, state) => buildProPromotionPage(
          pageKey: state.pageKey,
          child: const SubscriptionPlansPage(),
        ),
      ),
      GoRoute(
        path: manageSubscriptionPath,
        builder: (context, state) => const ManageSubscriptionPage(),
      ),
      GoRoute(
        path: supportQurafyPath,
        parentNavigatorKey: navigatorKey,
        pageBuilder: (context, state) => buildProPromotionPage(
          pageKey: state.pageKey,
          child: const SupportQurafyCheckoutPage(),
        ),
      ),
      GoRoute(
        path: proPromotionPath,
        pageBuilder: (context, state) => buildProPromotionPage(
          pageKey: state.pageKey,
          child: ProPromotionPage(onDismiss: () => context.go(dashboardPath)),
        ),
      ),
      GoRoute(
        path: habitTrackerPath,
        builder: (context, state) => const HabitTrackerPage(),
      ),
      GoRoute(
        path: ramadanHomePath,
        builder: (context, state) => const RamadanHomePage(),
      ),
      GoRoute(
        path: ramadanHubPath,
        builder: (context, state) => const RamadanHubPage(),
      ),
      GoRoute(
        path: ramadanPlanPath,
        builder: (context, state) => const RamadanPlanPage(),
      ),
      GoRoute(
        path: ramadanCalendarPath,
        builder: (context, state) => const RamadanCalendarPage(),
      ),
      GoRoute(
        path: ramadanCollectionPath,
        builder: (context, state) => const RamadanCollectionPage(),
      ),
      GoRoute(
        path: ramadanSharePath,
        builder: (context, state) => const RamadanSharePreviewPage(),
      ),
      GoRoute(
        path: ramadanSettingsPath,
        builder: (context, state) => const RamadanSettingsPage(),
      ),
      // Mode hafalan belum ikut rilis pertama. Layarnya masih memakai data
      // contoh, jadi rutenya hanya didaftarkan di debug: kalau tidak, deep link
      // atau tombol kembali bisa membuka layar demo di build rilis.
      // Entri di dashboard sudah disembunyikan sejak sebelumnya.
      if (kDebugMode)
        GoRoute(
          path: hifzPath,
          builder: (context, state) => const HifzEmptyPage(),
        ),
      if (kDebugMode)
        GoRoute(
          path: hifzGoalPath,
          builder: (context, state) => const HifzGoalPage(),
        ),
      if (kDebugMode)
        GoRoute(
          path: hifzPlanPath,
          builder: (context, state) => const HifzHomePage(),
        ),
      if (kDebugMode)
        GoRoute(
          path: hifzSessionDebugPath,
          builder: (context, state) => const HifzSessionDebugPage(),
        ),
      if (kDebugMode)
        GoRoute(
          path: hifzSessionPathRoot,
          builder: (context, state) => HifzSessionPage(
            title: state.uri.queryParameters['title'] ?? 'Al-Mulk',
            page: int.tryParse(state.uri.queryParameters['page'] ?? ''),
          ),
        ),
      if (kDebugMode)
        GoRoute(
          path: hifzMurajaahPath,
          builder: (context, state) => HifzMurajaahPage(
            page: int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 1,
          ),
        ),
      if (kDebugMode)
        GoRoute(
          path: hifzRecitePathRoot,
          builder: (context, state) => HifzRecitePage(
            title: state.uri.queryParameters['title'] ?? 'Al-Mulk',
            ayah: int.tryParse(state.uri.queryParameters['ayah'] ?? '') ?? 1,
          ),
        ),
      GoRoute(
        path: physicalTimerPath,
        builder: (context, state) {
          final params = PhysicalTimerParams.tryParse(
            state.uri.queryParameters,
          )!;

          // Grup (Khatam Bareng) memakai host page tersendiri yang menargetkan
          // GroupReadingSessionBloc; personal memakai PhysicalTimerPage default.
          final isGroup = state.uri.queryParameters['isGroup'] == 'true';
          final groupId = state.uri.queryParameters['groupId'];
          final slotId = state.uri.queryParameters['slotId'];

          if (isGroup) {
            if (groupId == null || slotId == null) {
              throw MissingPluginException('Missing group/slot ids');
            }

            return GroupPhysicalTimerPage(
              groupId: groupId,
              slotId: slotId,
              title: params.planTitle,
              isFocusMode: params.isFocus,
              session: params.toSession(),
            );
          }

          return PhysicalTimerPage(params: params);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return BlocProvider(
            key: ValueKey('khatam_plan_bloc_${AppRouter.authUserKey}'),
            create: (_) => getIt<KhatamPlanBloc>(),
            child: HomeScreen(
              currentIndex: navigationShell.currentIndex,
              onTabSelected: (index) {
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
              child: navigationShell,
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: dashboardPath,
                pageBuilder: (context, state) => NoTransitionPage(
                  key: ValueKey('dashboard_${AppRouter.authUserKey}'),
                  child: const HomePage(),
                ),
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
          // Urutan branch harus sama persis dengan urutan item bottom bar
          // (`HomeScreen`): 0 Beranda, 1 Baca, 2 Rencana, 3 Bareng, 4 Akun.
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
