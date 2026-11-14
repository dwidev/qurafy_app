import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/habit_icon.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_adhan_playing_banner.dart';
import '../../../../core/widgets/sheets/reading_session_formatter.dart';
import '../../../../core/router/app_navigator.dart';
import '../../../../core/router/app_router.dart';
import '../../../khatam/presentation/widgets/reading_session_history_sheet.dart';
import '../../../habit_tracker/domain/entities/habit.dart';
import '../../../notification/presentation/bloc/notification_badge_bloc.dart';
import '../../../notification/presentation/bloc/notification_badge_event.dart';
import '../../../notification/presentation/bloc/notification_badge_state.dart';
import '../../../prayer_time/domain/entities/prayer_schedule.dart';
import '../../../prayer_time/presentation/bloc/adhan_bloc.dart';
import '../../../prayer_time/presentation/bloc/adhan_event.dart';
import '../../../prayer_time/presentation/bloc/adhan_state.dart';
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

/// Lima baris ringkas untuk kartu habit di Home, selalu berisi maksimal lima.
///
/// Sholat yang **waktunya belum masuk** tidak ditampilkan; kuotanya diisi habit
/// lain supaya kartu tidak menyisakan ruang kosong. Kuota dasar tetap: 1 habit
/// lain → 4 sholat + 1 habit, 2 → 3 + 2, 3+ → 2 + 3. Bila sholat yang tersedia
/// lebih sedikit, habit lain mengisi sampai lima baris.
///
/// Yang belum selesai didahulukan; sisa kuota diisi yang sudah selesai.
/// Tanpa habit sama sekali, hasilnya kosong agar kartu menampilkan ajakan
/// menambah habit.
List<DashboardHabitItem> _habitPreview(
  List<Habit> habits,
  DateTime date,
  PrayerSchedule? schedule,
) {
  if (habits.isEmpty) return const [];

  final prayers = habits.where((h) => h.isPrayer).toList();
  final others = habits.where((h) => !h.isPrayer).toList();

  if (others.isEmpty) return const [];

  bool isAvailable(Habit prayer) {
    final type = switch (prayer.id) {
      'subuh' => PrayerType.subuh,
      'dzuhur' => PrayerType.dzuhur,
      'ashar' => PrayerType.ashar,
      'maghrib' => PrayerType.maghrib,
      'isya' => PrayerType.isya,
      _ => null,
    };
    if (type == null || schedule == null) return true;
    return !date.isBefore(schedule.getTimeFor(type));
  }

  List<Habit> pick(List<Habit> pool, int quota) {
    if (quota <= 0) return const [];
    return [
      ...pool.where((h) => !h.isDoneOn(date)),
      ...pool.where((h) => h.isDoneOn(date)),
    ].take(quota).toList();
  }

  final habitQuota = others.length > 3 ? 3 : others.length;
  final prayerQuota = 5 - habitQuota;

  final availablePrayers = prayers.where(isAvailable).toList();
  final selectedPrayers = pick(availablePrayers, prayerQuota);
  final selected = [
    ...selectedPrayers,
    ...pick(others, 5 - selectedPrayers.length),
  ];

  return [
    for (final habit in selected)
      DashboardHabitItem(
        title: habit.title,
        icon: HabitIcon.of(habit.iconKey),
        done: habit.isDoneOn(date),
        prayerKey: habit.isPrayer ? habit.id : null,
        habitId: habit.isPrayer ? null : habit.id,
        isIncrement: habit.mode == HabitMode.increment,
        target: habit.target,
        progress: habit.progressOn(date),
      ),
  ];
}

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
              child: BlocBuilder<AdhanBloc, AdhanState>(
                buildWhen: (previous, current) =>
                    previous.playingPrayer != current.playingPrayer,
                builder: (context, adhanState) {
                  final prayer = adhanState.playingPrayer;
                  if (prayer == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.all(QurafySpacing.space4),
                    child: QfAdhanPlayingBanner(
                      prayerName: PrayerSchedule.getPrayerName(prayer),
                      onStop: () => context.read<AdhanBloc>().add(
                        const AdhanStopRequested(),
                      ),
                    ),
                  );
                },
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

                  final scheduleLastReadText =
                      schedule?.lastReadPosition == null
                      ? null
                      : ReadingSessionFormatter.positionText(
                          schedule!.lastReadPosition,
                        );

                  final prayerState = context.watch<PrayerTimeBloc>().state;
                  final prayerSchedule = prayerState is PrayerTimeLoaded
                      ? prayerState.schedule
                      : null;

                  return HomeDashboardBody(
                    hasPlan: showsPlanSection,
                    hasGroup: showsGroupSection,
                    emptyState: emptyState,
                    shortcutSection: DashboardShortcutCards(
                      date: DateTime.now(),
                      habits: _habitPreview(
                        loaded?.habits ?? const [],
                        DateTime.now(),
                        prayerSchedule,
                      ),
                      totalHabits: loaded?.habits.length ?? 0,
                      doneHabits:
                          loaded?.habits
                              .where((h) => h.isDoneOn(DateTime.now()))
                              .length ??
                          0,
                      onPrayerToggle: (item) => context.read<HomeBloc>().add(
                        ToggleHomePrayerEvent(
                          prayerKey: item.prayerKey!,
                          date: DateTime.now(),
                          done: !item.done,
                        ),
                      ),
                      onHabitToggle: (item, _) => context.read<HomeBloc>().add(
                        SetHomeHabitEntryEvent(
                          habitId: item.habitId!,
                          date: DateTime.now(),
                          value: item.toggleValue,
                        ),
                      ),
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
                                    sessionCount: schedule.sessionCount,
                                    totalDurationMinutes:
                                        schedule.totalSessionMinutes,
                                    lastReadPositionText: scheduleLastReadText,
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
