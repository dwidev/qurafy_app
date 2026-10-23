import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_navigator.dart';
import '../../../../core/router/app_router.dart';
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
import '../widgets/dashboard_shortcut_cards.dart';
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
    return BlocProvider<HomeBloc>(
      create: (_) => getIt<HomeBloc>()..add(const LoadHomeDataEvent()),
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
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
    final endColor = isDark
        ? PrayerVisuals.darkPageColor
        : PrayerVisuals.lightPageColor;

    return Scaffold(
      backgroundColor: endColor,
      body: RefreshIndicator(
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
            BlocBuilder<HomeBloc, HomeState>(
              buildWhen: (previous, current) =>
                  (previous is HomeEmpty) != (current is HomeEmpty),
              builder: (context, homeState) =>
                  BlocBuilder<NotificationBadgeBloc, NotificationBadgeState>(
                    buildWhen: (previous, current) =>
                        previous.total != current.total,
                    builder: (context, badge) => HomePrayerSliverAppBar(
                      showGreeting: homeState is! HomeEmpty,
                      unreadCount: badge.total,
                    ),
                  ),
            ),
            SliverToBoxAdapter(
              child: BlocBuilder<HomeBloc, HomeState>(
                builder: (context, state) {
                  final emptyState = HomeEmptyState(
                    onCreatePlanPressed: () {
                      AppNavigator.openCreatePlan(context: context);
                    },
                  );

                  // User sudah dipastikan tanpa plan aktif: langsung tampilkan
                  // ajakan membuat plan, jangan tunggu skeleton yang tak akan
                  // pernah terisi.
                  if (state is HomeEmpty) {
                    return Padding(
                      padding: const EdgeInsets.only(top: QurafySpacing.space4),
                      child: emptyState,
                    );
                  }

                  final loaded = state is HomeLoaded ? state : null;
                  final isPlanLoading = loaded?.isPlanLoading ?? true;
                  final isGroupLoading = loaded?.isGroupLoading ?? true;
                  final hasActivePlan = loaded?.hasPlan ?? false;
                  final plan = loaded?.plan;
                  final schedule = loaded?.currentSchedule;
                  final progress = loaded?.progress;

                  final group = loaded?.group;

                  final showsPlanSection = hasActivePlan || isPlanLoading;
                  final showsGroupSection = isGroupLoading || group != null;

                  final isLocked =
                      (schedule?.isLocked ?? false) ||
                      (progress?.hasMissedSchedule ?? false);

                  final isUpcoming =
                      schedule?.isUpcoming ?? (schedule?.status == 'upcoming');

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

                  return HomeDashboardBody(
                    hasPlan: showsPlanSection,
                    hasGroup: showsGroupSection,
                    emptyState: emptyState,
                    shortcutSection: DashboardShortcutCards(
                      date: DateTime.now(),
                      habits: const [
                        DashboardHabitItem(
                          title: 'Sholat Subuh',
                          icon: LucideIcons.sunrise,
                          done: true,
                        ),
                        DashboardHabitItem(
                          title: 'Tilawah Al-Qur\'an',
                          icon: LucideIcons.bookOpen,
                          done: true,
                        ),
                        DashboardHabitItem(
                          title: 'Dzikir pagi',
                          icon: LucideIcons.heart,
                          done: false,
                        ),
                        DashboardHabitItem(
                          title: 'Olahraga 30 menit',
                          icon: LucideIcons.activity,
                          done: false,
                        ),
                      ],
                      onCalendarTap: () =>
                          context.push(AppRouter.journeyCalendarPath),
                      onHabitTap: () =>
                          context.push(AppRouter.habitTrackerPath),
                    ),
                    groupInvite: PersonalPlanInviteCard(
                      onCreatePlan: () =>
                          AppNavigator.openCreatePlan(context: context),
                    ),
                    groupCard: (isGroupLoading || group != null)
                        ? KhatamGroupProgressCard(
                            group: group,
                            isLoading: isGroupLoading,
                            onTap: () =>
                                context.go(AppRouter.khatamGroupListPath),
                          )
                        : null,
                    planSection: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const WeeklyRecapBannerHost(),
                        const SizedBox(height: QurafySpacing.space2),
                        QuickReadingCard(
                          isLoading: isPlanLoading,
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
                          onPausedTap: () => context.go(AppRouter.planPath),
                          pageText:
                              '${schedule?.startPosition.page ?? 1}–${schedule?.endPosition.page ?? 1}',
                          juzText: 'Juz ${schedule?.startPosition.juz ?? 1}',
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
                                    scheduleTitle:
                                        schedule.formattedResumeVerseRange,
                                    totalDurationMinutes:
                                        schedule.totalSessionMinutes,
                                    onContinueReading: () =>
                                        _startReading(context),
                                  );
                                }
                              : null,
                        ),
                      ],
                    ),
                    statsSection:
                        BlocBuilder<EntitlementCubit, EntitlementState>(
                          builder: (context, entState) {
                            final isPro = entState.isPro;
                            return HomeAnalyticsTile(
                              showProBadge: !isPro,
                              onTap: () =>
                                  context.push(AppRouter.analyticsPath),
                            );
                          },
                        ),
                    inspiration: const InspirationCard(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
