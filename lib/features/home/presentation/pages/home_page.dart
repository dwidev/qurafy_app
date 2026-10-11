import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_navigator.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/qf_skeleton.dart';
import '../../../khatam/presentation/widgets/reading_session_history_sheet.dart';
import '../../../notification/presentation/bloc/notification_badge_bloc.dart';
import '../../../notification/presentation/bloc/notification_badge_event.dart';
import '../../../notification/presentation/bloc/notification_badge_state.dart';
import '../../../prayer_time/presentation/bloc/prayer_time_bloc.dart';
import '../../../prayer_time/presentation/bloc/prayer_time_event.dart';
import '../../../prayer_time/presentation/bloc/prayer_time_state.dart';
import '../../../reminders/presentation/widgets/reminder_push_listener.dart';
import '../../../notification/presentation/widgets/notification_push_listener.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_event.dart';
import '../../../settings/presentation/bloc/settings_state.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../subscription/presentation/cubit/entitlement_state.dart';
import '../../../subscription/presentation/widgets/entitlement_listener.dart';
import '../../../weekly_recap/presentation/widgets/weekly_recap_banner_host.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';
import '../widgets/home_analytics_tile.dart';
import '../widgets/home_dashboard_body.dart';
import '../widgets/home_empty_state.dart';
import '../widgets/inspiration_card.dart';
import '../widgets/khatam_group_progress_card.dart';
import '../widgets/personal_plan_invite_card.dart';
import '../widgets/prayer_widget.dart';
import '../widgets/quick_reading_card.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    // Pakai `BlocProvider(create:)`, bukan `.value`, agar [HomeBloc] dibuat
    // **sekali** saat provider dipasang — bukan tiap `build()`. Sebelumnya
    // `..add(...)` ditaruh langsung sebagai argumen `value:` sehingga tiap
    // rebuild memicu permintaan `plans/active` berkali-kali dan membuat bloc
    // baru (dari `getIt`) yang tak pernah ditutup.
    return BlocProvider<HomeBloc>(
      create: (_) => getIt<HomeBloc>()..add(const LoadHomeDataEvent()),
      // Pendaftaran token dan penanganan ketukan notifikasi baru dijalankan
      // setelah pengguna masuk: tanpa sesi, pendaftaran perangkat tidak punya
      // pemilik, dan splash adalah layar yang justru dilewati oleh ketukan
      // notifikasi itu sendiri.
      child: ReminderPushListener(
        child: NotificationPushListener(
          child: EntitlementListener(
            child: BlocProvider<NotificationBadgeBloc>(
              create: _createNotificationBadgeBloc,
              child: const _HomePageView(),
            ),
          ),
        ),
      ),
    );
  }

  static NotificationBadgeBloc _createNotificationBadgeBloc(
    BuildContext context,
  ) {
    return getIt<NotificationBadgeBloc>()
      ..add(const NotificationBadgeLoadRequested());
  }
}

// ── Data grup ─────────────────────────────────────────────────────────────
//
// Kartu Khatam Bareng di dashboard memakai data sungguhan dari `HomeBloc`
// (lewat `GetMyGroupUseCase`), bukan lagi data contoh. Perubahannya diterima
// sebagai kabar realtime `WatchGroupChangedUseCase`, jadi begitu ada perubahan
// di halaman Khatam Group, kartu di sini ikut mutakhir tanpa polling.

const List<String> _homeMonthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agt',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

class _HomePageView extends StatefulWidget {
  const _HomePageView();

  @override
  State<_HomePageView> createState() => _HomePageViewState();
}

class _HomePageViewState extends State<_HomePageView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final prayerBloc = context.read<PrayerTimeBloc>();
    if (prayerBloc.state is! PrayerTimeLoaded) {
      prayerBloc.add(const LoadPrayerTimeEvent());
    }

    // Preferensi pengguna baru bisa dibaca setelah sesi ada, jadi permintaan
    // pertamanya dijalankan dari layar pertama setelah masuk — bukan saat
    // aplikasi dibuka.
    final settingsBloc = context.read<SettingsBloc>();
    if (settingsBloc.state is! SettingsLoaded) {
      settingsBloc.add(const LoadSettingsEvent());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Pemberitahuan yang lahir selagi aplikasi di latar sudah dibuat server,
  /// tetapi aplikasi tidak pernah mengetahuinya — tidak ada handler pesan latar.
  /// Karena itu lencananya dibaca ulang setiap kali aplikasi kembali ke depan,
  /// bukan hanya saat pertama dibuka.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Diagnostik sementara: penanda waktu untuk mencocokkan kapan aplikasi
    // kembali ke depan dengan pesan yang dilaporkan jalur push.
    debugPrint('[lifecycle] $state at ${DateTime.now()}');
    if (state != AppLifecycleState.resumed) return;
    context.read<NotificationBadgeBloc>().add(
      const NotificationBadgeRefreshRequested(),
    );
  }

  void _startReading(BuildContext context) {
    final token = DateTime.now().millisecondsSinceEpoch;
    context.go("${AppRouter.planPath}?startReading=$token");
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;
    // Pakai warna target sesuai brightness, bukan `colors.paper` yang sedang
    // dianimasikan tema. Lihat catatan di [HomePrayerSliverAppBar]: token yang
    // ter-lerp membuat batas header terlihat "patah" saat ganti tema. Scaffold
    // harus senada dengan ujung gradient header.
    final endColor = isDark
        ? PrayerVisuals.darkPageColor
        : PrayerVisuals.lightPageColor;

    return Scaffold(
      backgroundColor: endColor,
      body: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, state) {
          if (state is HomeLoading) {
            return const SafeArea(
              child: QfShimmer(child: QfHomeDashboardSkeleton()),
            );
          }

          final hasActivePlan = state is HomeLoaded;
          final plan = state is HomeLoaded ? state.plan : null;
          final schedule = state is HomeLoaded ? state.currentSchedule : null;
          final progress = state is HomeLoaded ? state.progress : null;

          // Grup datang dari `HomeBloc` (use case milik Home sendiri), bukan
          // `MyGroupBloc` milik halaman Khatam Group — jadi kedua layar tetap
          // berdiri sendiri, tetapi menampilkan data yang sama.
          final group = state is HomeLoaded ? state.group : null;
          final hasGroup = group != null;

          final isLocked =
              (schedule?.isLocked ?? false) ||
              (progress?.hasMissedSchedule ?? false);

          final isUpcoming =
              schedule?.isUpcoming ?? (schedule?.status == 'upcoming');

          // Jeda menang atas status lain: selama dijeda tidak ada target yang
          // perlu dikejar, jadi kartunya menampilkan keadaan jeda.
          final isPaused = plan?.isPaused ?? false;
          final pausedUntil = plan?.pausedUntil;

          final scheduleTag = isPaused
              ? pausedUntil != null
                    ? 'Sedang dijeda • Sampai ${pausedUntil.day} ${_homeMonthNames[pausedUntil.month - 1]}'
                    : 'Sedang dijeda'
              : isLocked
              ? 'Perlu penyesuaian'
              : isUpcoming
              ? 'Jadwal hari esok • Hari ke-${schedule?.dayNumber ?? 1}'
              : schedule != null
              ? 'Hari ke-${schedule.dayNumber}'
              : 'Hari ke-1';

          final scheduleRange =
              schedule?.formattedVerseRange ?? 'Al-Baqarah 1 → 10';

          return RefreshIndicator(
            color: colors.accent,
            backgroundColor: colors.surface,
            onRefresh: () async {
              context.read<HomeBloc>().add(
                const LoadHomeDataEvent(forceRefresh: true),
              );
              context.read<PrayerTimeBloc>().add(
                const LoadPrayerTimeEvent(forceRefresh: true),
              );
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                BlocBuilder<NotificationBadgeBloc, NotificationBadgeState>(
                  buildWhen: (previous, current) =>
                      previous.total != current.total,
                  builder: (context, badge) => HomePrayerSliverAppBar(
                    showGreeting: hasActivePlan,
                    unreadCount: badge.total,
                  ),
                ),
                SliverToBoxAdapter(
                  child: HomeDashboardBody(
                    hasPlan: hasActivePlan,
                    hasGroup: hasGroup,
                    emptyState: HomeEmptyState(
                      onCreatePlanPressed: () {
                        AppNavigator.openCreatePlan(context: context);
                      },
                    ),
                    groupInvite: PersonalPlanInviteCard(
                      onCreatePlan: () =>
                          AppNavigator.openCreatePlan(context: context),
                    ),
                    groupCard: KhatamGroupProgressCard(
                      group: group,
                      onTap: () => context.go(AppRouter.khatamGroupListPath),
                    ),
                    planSection: hasActivePlan
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const WeeklyRecapBannerHost(),
                              const SizedBox(height: QurafySpacing.space2),
                              QuickReadingCard(
                                tagText: scheduleTag,
                                rangeText: scheduleRange,
                                arabicText: schedule?.formattedArabicSurahName,
                                isCompleted: schedule?.isCompleted ?? false,
                                isUpcoming: isUpcoming,
                                isLocked: isLocked,
                                isPaused: isPaused,
                                planTitle: plan?.name,
                                percent: progress?.percentCompleted.toInt(),
                                currentDay: progress?.exactDaysDone,
                                totalDays: progress?.totalDays,
                                streak: progress?.streak != null
                                    ? '${progress?.streak} Hari'
                                    : '0 Hari',
                                sisaHari: progress != null
                                    ? '${progress.daysRemaining} Hari'
                                    : '${plan?.targetDays ?? 30} Hari',
                                targetKhatam: plan != null
                                    ? '${plan.targetDate.day} ${_homeMonthNames[plan.targetDate.month - 1]}'
                                    : '',
                                onTap: (isUpcoming || isLocked || isPaused)
                                    ? null
                                    : () => _startReading(context),
                                onPlanTap: () => context.go(AppRouter.planPath),
                                onRecoveryTap: plan != null
                                    ? () => context.go(
                                        '${AppRouter.planPath}?showRecovery=true',
                                      )
                                    : null,
                                onPausedTap: () =>
                                    context.go(AppRouter.planPath),
                                pageText:
                                    '${schedule?.startPosition.page ?? 1}–${schedule?.endPosition.page ?? 1}',
                                juzText:
                                    'Juz ${schedule?.startPosition.juz ?? 1}',
                                timeText: schedule?.estimatedReading != null
                                    ? '~${schedule!.estimatedReading}'
                                    : '~15 mnt',
                                sessionCount: schedule?.sessionCount ?? 0,
                                totalSessionMinutes:
                                    schedule?.totalSessionMinutes ?? 0,
                                lastReadDescription:
                                    schedule?.lastReadPosition != null
                                    ? 'Hal ${schedule!.lastReadPosition!.page} (${schedule.lastReadPosition!.surahNameId.isNotEmpty ? schedule.lastReadPosition!.surahNameId : 'Ayat'}: ${schedule.lastReadPosition!.verse})'
                                    : null,
                                onViewSessions:
                                    schedule != null && schedule.hasSessions
                                    ? () {
                                        ReadingSessionHistorySheet.show(
                                          context,
                                          scheduleId: schedule.id,
                                          dayNumber: schedule.dayNumber,
                                          scheduleTitle: schedule
                                              .formattedResumeVerseRange,
                                          totalDurationMinutes:
                                              schedule.totalSessionMinutes,
                                          onContinueReading: () =>
                                              _startReading(context),
                                        );
                                      }
                                    : null,
                              ),
                            ],
                          )
                        : null,
                    statsSection: (hasActivePlan || hasGroup)
                        ? BlocBuilder<EntitlementCubit, EntitlementState>(
                            builder: (context, entState) {
                              final isPro = entState.isPro;
                              return HomeAnalyticsTile(
                                showProBadge: !isPro,
                                onTap: () =>
                                    context.push(AppRouter.analyticsPath),
                              );
                            },
                          )
                        : null,
                    inspiration: (hasActivePlan || hasGroup)
                        ? const InspirationCard()
                        : null,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
