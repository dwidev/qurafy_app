import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/design_system/habit_icon.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../haid/presentation/bloc/haid_cubit.dart';
import '../../../haid/presentation/bloc/haid_state.dart';
import '../../../haid/presentation/widgets/haid_home_banner.dart';
import '../../../haid/presentation/widgets/haid_prompt_overlay.dart';
import '../../../ramadan/presentation/state/ramadan_preview_mode.dart';
import '../../../ramadan/presentation/widgets/ramadan_welcome_overlay.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../../core/design_system/ramadan_brand.dart';
import '../../../ramadan/presentation/widgets/ramadan_floating_icon.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/failure_copy.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/widgets/sheets/reading_session_formatter.dart';
import '../../../../core/router/app_navigator.dart';
import '../../../../core/router/app_router.dart';
import '../../../khatam/presentation/widgets/reading_session_history_sheet.dart';
import '../../../habit_tracker/domain/entities/habit.dart';
import '../../../notification/presentation/bloc/notification_badge_bloc.dart';
import '../../../notification/presentation/bloc/notification_badge_event.dart';
import '../../../notification/presentation/bloc/notification_badge_state.dart';
import '../../../prayer_time/domain/entities/prayer_schedule.dart';
import '../../../prayer_time/presentation/bloc/prayer_time_bloc.dart';
import '../../../prayer_time/presentation/bloc/prayer_time_event.dart';
import '../../../prayer_time/presentation/bloc/prayer_time_state.dart';
import '../../../reminders/presentation/widgets/reminder_push_listener.dart';
import '../../../notification/presentation/widgets/notification_push_listener.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_state.dart';
import '../../../settings/presentation/bloc/settings_event.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../subscription/presentation/cubit/entitlement_state.dart';
import '../../../subscription/presentation/widgets/entitlement_listener.dart';
import '../../../weekly_recap/presentation/widgets/weekly_recap_banner_host.dart';
import '../bloc/home_bloc.dart';
import '../widgets/adhan_banner_host.dart';
import '../widgets/dashboard_shortcut_cards.dart';
import '../widgets/dashboard_shortcut_menu.dart';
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
      create: (context) => getIt<HomeBloc>()
        ..add(
          LoadHomeDataEvent(language: context.read<LocaleCubit>().state.code),
        ),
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
  final others = habits
      .where((h) => !h.isPrayer && !h.isUpcomingOn(date))
      .toList();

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

    // Selalu muat ulang settings saat HomePage mount: setelah logout state
    // SettingsBloc berisi preferensi tamu (SettingsLoaded), sehingga cek
    // "state is! SettingsLoaded" membuat login berikutnya tidak pernah memuat
    // settings user (gender/haidEnabled) dan banner haid hilang.
    final settingsBloc = context.read<SettingsBloc>();
    settingsBloc.add(const LoadSettingsEvent());

    unawaited(_loadHaidAndPrompt(settingsBloc));
    RamadanPreviewMode.instance.addListener(_onRamadanModeChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_maybeShowRamadanWelcome());
    });
  }

  bool _ramadanWelcomeChecked = false;

  /// Beranda tetap ter-mount di IndexedStack; saat tema Ramadan dinyalakan
  /// dari Pengaturan, cek ulang sapaan setelah frame tema diterapkan.
  void _onRamadanModeChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_maybeShowRamadanWelcome());
    });
  }

  /// Menampilkan sapaan Ramadan 1448 H satu kali per pengguna saat pertama
  /// membuka Beranda selama tema Ramadan aktif.
  Future<void> _maybeShowRamadanWelcome() async {
    if (_ramadanWelcomeChecked || !mounted) return;
    if (!RamadanThemeMarker.isActiveIn(context)) return;
    _ramadanWelcomeChecked = true;
    String userId = 'guest';
    try {
      final authState = context.read<AuthBloc>().state;
      if (authState is Authenticated) userId = authState.user.id;
    } catch (_) {}
    await RamadanWelcomeOverlay.maybeShow(context, userId: userId);
  }

  bool _haidPromptShowing = false;

  /// Memuat data haid setelah settings user (bukan preferensi tamu) selesai
  /// dimuat, dan hanya untuk gender perempuan + haidEnabled. User lain tidak
  /// memanggil API haid sama sekali.
  Future<void> _loadHaidAndPrompt(SettingsBloc settingsBloc) async {
    final SettingsState loadedState;
    try {
      loadedState = await settingsBloc.stream
          .firstWhere(
            (state) =>
                state is SettingsLoaded && state.settings.userId.isNotEmpty,
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      return;
    }
    if (loadedState is! SettingsLoaded) return;
    final settings = loadedState.settings;
    if (settings.gender != 'female' || !settings.haidEnabled) return;
    if (!mounted) return;

    final haidCubit = context.read<HaidCubit>();
    if (haidCubit.state.status == HaidStatus.initial) {
      await haidCubit.load();
    }
    if (!mounted) return;
    if (haidCubit.state.isPromptDue) {
      unawaited(_maybeShowHaidPrompt(haidCubit.state));
    }
  }

  /// Menampilkan prompt siklus sekali saat perkiraan hari ini tiba.
  Future<void> _maybeShowHaidPrompt(HaidState state) async {
    if (_haidPromptShowing || !mounted || !state.isPromptDue) return;
    _haidPromptShowing = true;
    try {
      await HaidPromptOverlay.show(context, cubit: context.read<HaidCubit>());
    } finally {
      _haidPromptShowing = false;
    }
  }

  @override
  void dispose() {
    RamadanPreviewMode.instance.removeListener(_onRamadanModeChanged);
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

    final content = BlocListener<HaidCubit, HaidState>(
      listenWhen: (previous, current) =>
          current.isPromptDue &&
          (previous.isPromptDue != current.isPromptDue ||
              previous.status != current.status),
      listener: (context, state) => unawaited(_maybeShowHaidPrompt(state)),
      child: RefreshIndicator(
        color: colors.accent,
        backgroundColor: colors.surface,
        onRefresh: () async {
          context.read<HomeBloc>().add(
            LoadHomeDataEvent(
              forceRefresh: true,
              language: context.read<LocaleCubit>().state.code,
            ),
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
                  final planError = loaded?.planError;
                  final groupError = loaded?.groupError;
                  final planErrorMessage = planError == null
                      ? null
                      : localizedFailureMessage(
                          context,
                          code: loaded?.planErrorCode,
                          message: planError,
                        );
                  final groupErrorMessage = groupError == null
                      ? null
                      : localizedFailureMessage(
                          context,
                          code: loaded?.groupErrorCode,
                          message: groupError,
                        );

                  final showsPlanSection =
                      hasActivePlan || isPlanLoading || planError != null;
                  final showsGroupSection =
                      isGroupLoading || group != null || groupError != null;

                  final isLocked =
                      (schedule?.isLocked ?? false) ||
                      (progress?.hasMissedSchedule ?? false);

                  final isUpcoming =
                      schedule?.isUpcoming ?? (schedule?.status == 'upcoming');

                  final l10n = context.l10n;
                  final locale = Localizations.localeOf(context).toString();
                  final isPaused = plan?.isPaused ?? false;
                  final pausedUntil = plan?.pausedUntil;

                  final scheduleTag = isPaused
                      ? pausedUntil != null
                            ? l10n.homeSchedulePausedUntil(
                                DateFormat('d MMM', locale).format(pausedUntil),
                              )
                            : l10n.homeSchedulePaused
                      : isLocked
                      ? l10n.homeScheduleNeedsAdjustment
                      : isUpcoming
                      ? l10n.homeScheduleTomorrowDay(schedule?.dayNumber ?? 1)
                      : l10n.homeScheduleDay(schedule?.dayNumber ?? 1);

                  final scheduleRange =
                      schedule?.formattedVerseRange ??
                      l10n.homeScheduleRangeFallback;

                  final scheduleLastReadText =
                      schedule?.lastReadPosition == null
                      ? null
                      : ReadingSessionFormatter.positionText(
                          schedule!.lastReadPosition,
                          context: context,
                        );

                  final prayerState = context.watch<PrayerTimeBloc>().state;
                  final prayerSchedule = prayerState is PrayerTimeLoaded
                      ? prayerState.schedule
                      : null;

                  final now = DateTime.now();
                  final progressHabits = (loaded?.habits ?? const <Habit>[])
                      .where((h) => h.isPrayer || !h.isUpcomingOn(now))
                      .toList();

                  return HomeDashboardBody(
                    hasPlan: showsPlanSection,
                    hasGroup: showsGroupSection,
                    emptyState: emptyState,
                    haidBanner: const HaidHomeBanner(),
                    shortcutSection: DashboardShortcutCards(
                      date: now,
                      habits: _habitPreview(
                        loaded?.habits ?? const [],
                        now,
                        prayerSchedule,
                      ),
                      totalHabits: progressHabits.length,
                      doneHabits: progressHabits
                          .where((h) => h.isDoneOn(now))
                          .length,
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
                    menuSection: DashboardShortcutMenu(
                      onTap: (route) => context.push(route),
                    ),
                    groupInvite: PersonalPlanInviteCard(
                      onCreatePlan: () =>
                          AppNavigator.openCreatePlan(context: context),
                    ),
                    groupCard: (isGroupLoading || group != null)
                        ? KhatamGroupProgressCard(
                            group: group,
                            isLoading: isGroupLoading,
                            errorMessage: group == null
                                ? groupErrorMessage
                                : null,
                            onRetry: () => context.read<HomeBloc>().add(
                              LoadHomeDataEvent(
                                forceRefresh: true,
                                language: context
                                    .read<LocaleCubit>()
                                    .state
                                    .code,
                              ),
                            ),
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
                          errorMessage: plan == null ? planErrorMessage : null,
                          onRetry: () => context.read<HomeBloc>().add(
                            LoadHomeDataEvent(
                              forceRefresh: true,
                              language: context.read<LocaleCubit>().state.code,
                            ),
                          ),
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
                          streak: l10n.homeDaysCount(progress?.streak ?? 0),
                          sisaHari: l10n.homeDaysCount(
                            progress?.daysRemaining ?? plan?.targetDays ?? 30,
                          ),
                          targetKhatam: plan != null
                              ? DateFormat(
                                  'd MMM',
                                  locale,
                                ).format(plan.targetDate)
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
                          juzText: l10n.homeJuzNumber(
                            schedule?.startPosition.juz ?? 1,
                          ),
                          timeText: schedule?.estimatedReading != null
                              ? '~${schedule!.estimatedReading}'
                              : l10n.homeEstimatedMinutesDefault,
                          sessionCount: schedule?.sessionCount ?? 0,
                          totalSessionMinutes:
                              schedule?.totalSessionMinutes ?? 0,
                          lastReadDescription:
                              schedule?.lastReadPosition != null
                              ? l10n.homeLastReadPosition(
                                  schedule!.lastReadPosition!.page,
                                  schedule
                                          .lastReadPosition!
                                          .surahNameId
                                          .isNotEmpty
                                      ? schedule.lastReadPosition!.surahNameId
                                      : l10n.homeAyahLabel,
                                  schedule.lastReadPosition!.verse,
                                )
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
                    inspiration: InspirationCard(
                      onTap: () => context.push(AppRouter.inspirationPath),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    return ValueListenableBuilder<bool>(
      valueListenable: RamadanPreviewMode.instance,
      builder: (context, isRamadanPreview, _) => Scaffold(
        backgroundColor: isRamadanPreview ? Colors.transparent : endColor,
        body: Stack(
          fit: StackFit.expand,
          children: [
            AdhanBannerHost(child: content),
            RamadanFloatingIcon(
              onTap: () => AppNavigator.openCreatePlan(
                context: context,
                ramadanFlow: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
