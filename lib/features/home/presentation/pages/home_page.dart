import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_bloc.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_event.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_state.dart';

import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';

import '../widgets/home_empty_state.dart';
import '../widgets/inspiration_card.dart';
import '../widgets/khatam_analytics_card.dart';
import '../widgets/home_analytics_tile.dart';
import '../widgets/prayer_widget.dart';
import '../widgets/quick_reading_card.dart';

import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/recovery_plan_sheet.dart';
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
    AppRouter.openFocusModeSheet(context: context, schedule: schedule);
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
          final progress = state is HomeLoaded ? state.progress : null;

          final isLocked =
              (schedule?.isLocked ?? false) ||
              (progress?.hasMissedSchedule ?? false);

          final isUpcoming =
              schedule?.isUpcoming ?? (schedule?.status == 'upcoming');

          final scheduleTag = isLocked
              ? 'PERLU PENYESUAIAN • JADWAL TERLEWAT'
              : isUpcoming
              ? 'JADWAL HARI ESOK • HARI KE-${schedule?.dayNumber ?? 1}'
              : schedule != null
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
                          HomeAnalyticsTile(
                            onTap: () => context.push(AppRouter.analyticsPath),
                          ),
                          const SizedBox(height: QurafySpacing.space3),
                          QuickReadingCard(
                            tagText: scheduleTag,
                            rangeText: scheduleRange,
                            isCompleted: schedule?.isCompleted ?? false,
                            isUpcoming: isUpcoming,
                            isLocked: isLocked,
                            onRecoveryTap: plan != null
                                ? () => RecoveryPlanSheet.show(
                                    context,
                                    plan: plan,
                                  )
                                : null,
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
                            onTap: (isUpcoming || isLocked)
                                ? null
                                : () => _openFocusMode(
                                    context,
                                    schedule,
                                    scheduleRange,
                                  ),
                          ),
                          const SizedBox(height: QurafySpacing.space4),
                          KhatamAnalyticsCard(
                            title: plan?.name,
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
                            onTap: () => context.go(AppRouter.planPath),
                          ),
                          const SizedBox(height: QurafySpacing.space4),
                          const InspirationCard(),
                        ],
                      ),
                    )
                  else
                    HomeEmptyState(
                      onCreatePlanPressed: () async {
                        final created = await context.push(
                          AppRouter.createPlanPath,
                        );
                        if (created == true && context.mounted) {
                          context.read<HomeBloc>().add(
                            const LoadHomeDataEvent(),
                          );
                        }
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
