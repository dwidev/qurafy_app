import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/create_plan_sheet.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_bloc.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_event.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_state.dart';
import 'package:qurafy_app/features/read/presentation/widgets/focus_mode_sheet.dart';

import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';

import '../widgets/home_empty_state.dart';
import '../widgets/inspiration_card.dart';
import '../widgets/khatam_analytics_card.dart';
import '../widgets/prayer_widget.dart';
import '../widgets/quick_reading_card.dart';

import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/reading_session_history_sheet.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: getIt<HomeBloc>()..add(const LoadHomeDataEvent()),
      child: const _HomePageView(),
    );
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

class _HomePageViewState extends State<_HomePageView> {
  @override
  void initState() {
    super.initState();
    final prayerBloc = context.read<PrayerTimeBloc>();
    if (prayerBloc.state is! PrayerTimeLoaded) {
      prayerBloc.add(const LoadPrayerTimeEvent());
    }
  }

  void _openFocusMode(
    BuildContext context,
    KhatamSchedule? schedule,
    String defaultRange,
  ) {
    if (schedule == null) return;
    final resumePos = schedule.resumePosition;
    final resumeTitle = schedule.formattedResumeVerseRange;
    final isResume = schedule.hasSessions;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FocusModeSheet(
        dayNumber: schedule.dayNumber,
        targetTitle: resumeTitle,
        estimatedReading: schedule.estimatedReading,
        isResume: isResume,
        onStart: (isPhysical, isFocusMode) {
          if (isPhysical) {
            final scheduleQuery =
                '&scheduleId=${schedule.id}&endSurah=${schedule.endPosition.surah ?? ''}&endVerse=${schedule.endPosition.verse ?? ''}&endPage=${schedule.endPosition.page}&targetTitle=${Uri.encodeComponent(resumeTitle)}';
            context.push(
              '${AppRouter.physicalTimerPath}?focus=$isFocusMode$scheduleQuery',
            );
          } else {
            final startSurah =
                resumePos.surah ?? schedule.startPosition.surah ?? 1;
            final startVerse =
                resumePos.verse ?? schedule.startPosition.verse ?? 1;
            final scheduleQuery =
                '&scheduleId=${schedule.id}&chapter=$startSurah&initialVerse=$startVerse';
            context.push(
              '${AppRouter.readerPath}?mode=khatam&focus=$isFocusMode$scheduleQuery&surahName=${schedule.formattedVerseRange}',
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;
    final endColor = isDark ? colors.paper : const Color(0xFFFAFAFA);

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
          final overview = state is HomeLoaded ? state.overview : null;

          final scheduleTag = schedule != null
              ? 'HARI KE-${schedule.dayNumber} • ${(schedule.status ?? 'PENDING').toUpperCase()}'
              : 'HARI KE-1 • PENDING';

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
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PrayerWidget(showGreeting: hasActivePlan),
                  if (hasActivePlan)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: QurafySpacing.space4,
                        vertical: QurafySpacing.space4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          QuickReadingCard(
                            tagText: scheduleTag,
                            rangeText: scheduleRange,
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
                                ? 'Hal ${schedule!.lastReadPosition!.page ?? 1} (${schedule.lastReadPosition!.surahName ?? 'Ayat'}: ${schedule.lastReadPosition!.verse ?? 1})'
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
                                      onContinueReading: () => _openFocusMode(
                                        context,
                                        schedule,
                                        scheduleRange,
                                      ),
                                    );
                                  }
                                : null,
                            onTap: () => _openFocusMode(
                              context,
                              schedule,
                              scheduleRange,
                            ),
                          ),
                          const SizedBox(height: QurafySpacing.space4),
                          KhatamAnalyticsCard(
                            title: plan?.name,
                            percent: overview?.progressPercentage.toInt(),
                            currentDay:
                                overview?.exactDaysDone ??
                                overview?.completedDays ??
                                1,
                            totalDays:
                                overview?.totalDays ?? plan?.targetDays ?? 30,
                            streak: overview != null
                                ? '${overview.streakDays} Hari'
                                : '0 Hari',
                            sisaHari: overview != null
                                ? '${overview.remainingDays} Hari'
                                : '${plan?.targetDays ?? 30} Hari',
                            targetKhatam: plan != null
                                ? '${plan.targetDate.day} ${_homeMonthNames[plan.targetDate.month - 1]}'
                                : (overview != null
                                      ? '${overview.remainingDays} Hari lagi'
                                      : '30 Hari lagi'),
                            onTap: () => context.go(AppRouter.planPath),
                          ),
                          const SizedBox(height: QurafySpacing.space4),
                          const InspirationCard(),
                        ],
                      ),
                    )
                  else
                    HomeEmptyState(
                      onCreatePlanPressed: () {
                        final homeBloc = context.read<HomeBloc>();
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (modalContext) => BlocProvider(
                            create: (_) => getIt<KhatamPlanBloc>(),
                            child: CreatePlanSheet(
                              onCreatePlan: () {
                                homeBloc.add(
                                  const LoadHomeDataEvent(forceRefresh: true),
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
