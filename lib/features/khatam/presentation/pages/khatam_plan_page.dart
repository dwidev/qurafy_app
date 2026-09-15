import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/qf_consistency_heatmap.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/create_plan_sheet.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/edit_plan_sheet.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/khatam_empty_state.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/plan_timeline_list.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/reading_session_history_sheet.dart';

class KhatamPlanPage extends StatelessWidget {
  const KhatamPlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<KhatamPlanBloc>()..add(const LoadActivePlanOverviewEvent()),
      child: const _KhatamPlanPageView(),
    );
  }
}

class _KhatamPlanPageView extends StatefulWidget {
  const _KhatamPlanPageView();

  @override
  State<_KhatamPlanPageView> createState() => _KhatamPlanPageViewState();
}

class _KhatamPlanPageViewState extends State<_KhatamPlanPageView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _plannerTabIndex = _tabController.index;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  int _plannerTabIndex = 0; // 0 = Semua, 1 = Sisa Target, 2 = Selesai

  void _openFocusModeForSchedule(KhatamSchedule targetSchedule) {
    AppRouter.openFocusModeSheet(context: context, schedule: targetSchedule);
  }

  void _showCreatePlanSheet({String? initialName}) {
    final khatamBloc = context.read<KhatamPlanBloc>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => BlocProvider.value(
        value: khatamBloc,
        child: CreatePlanSheet(initialName: initialName),
      ),
    );
  }

  void _showEditPlanSheet(KhatamPlan plan, KhatamOverview? overview) {
    final khatamBloc = context.read<KhatamPlanBloc>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => BlocProvider.value(
        value: khatamBloc,
        child: EditPlanSheet(plan: plan, overview: overview),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return BlocBuilder<KhatamPlanBloc, KhatamPlanState>(
      builder: (context, state) {
        if (state is KhatamPlanLoading) {
          return Scaffold(
            appBar: AppBar(
              title: Text('Khatam Planner', style: typography.heading),
            ),
            body: const QfShimmer(child: QfKhatamPlanSkeleton()),
          );
        }

        final hasActivePlan = state is KhatamPlanLoaded;
        final plan = state is KhatamPlanLoaded ? state.plan : null;
        final overview = state is KhatamPlanLoaded ? state.overview : null;
        final schedule =
            overview?.todaySchedule ??
            (state is KhatamPlanLoaded ? state.currentSchedule : null);

        final daysDone =
            overview?.exactDaysDone ?? overview?.completedDays ?? 1;
        final totalDays = overview?.totalDays ?? plan?.targetDays ?? 30;
        final remainingDays = overview?.remainingDays ?? plan?.targetDays ?? 30;
        final progressPercent = ((overview?.progressPercentage ?? 10.0) / 100.0)
            .clamp(0.0, 1.0);
        final streakDays = overview?.streakDays ?? 0;
        final finishDateStr = plan != null
            ? '${plan.targetDate.day} ${_getMonthName(plan.targetDate.month)}'
            : '28 Sep';

        final scheduleVerseRange =
            schedule?.formattedVerseRange ?? 'Al-Baqarah 1 → 10';

        final scheduleStatus = schedule?.status ?? 'Pending';

        final heatmapDays = overview != null && overview.consistency.isNotEmpty
            ? overview.consistency.map((c) {
                QfHeatmapDayStatus status = QfHeatmapDayStatus.upcoming;
                if (c.status == 'completed') {
                  status = QfHeatmapDayStatus.completed;
                } else if (c.status == 'missed') {
                  status = QfHeatmapDayStatus.missed;
                }
                return QfHeatmapDay(
                  status: status,
                  isToday: c.status == 'today',
                );
              }).toList()
            : List.generate(
                totalDays > 0 ? totalDays : 30,
                (i) => QfHeatmapDay(
                  status: i < daysDone
                      ? QfHeatmapDayStatus.completed
                      : QfHeatmapDayStatus.upcoming,
                  isToday: i == daysDone,
                ),
              );

        final schedulesList = overview?.schedules ?? [];
        final allSchedules = schedulesList.isNotEmpty
            ? schedulesList
            : (schedule != null ? [schedule] : <KhatamSchedule>[]);

        final pendingSchedules = allSchedules
            .where((s) => !s.isCompleted)
            .toList();
        final completedSchedules = allSchedules
            .where((s) => s.isCompleted)
            .toList();

        final List<KhatamSchedule> displayedSchedules;
        final String emptyMsg;
        if (_plannerTabIndex == 1) {
          displayedSchedules = pendingSchedules;
          emptyMsg = 'Semua target telah selesai dibaca! Alhamdulillah.';
        } else if (_plannerTabIndex == 2) {
          displayedSchedules = completedSchedules;
          emptyMsg = 'Belum ada target yang selesai dibaca.';
        } else {
          displayedSchedules = allSchedules;
          emptyMsg = 'Belum ada jadwal perjalanan.';
        }

        return Scaffold(
          appBar: AppBar(
            actions: hasActivePlan
                ? [
                    Container(
                      margin: EdgeInsets.only(right: QurafySpacing.space3),
                      child: IconButton(
                        onPressed: plan != null
                            ? () => _showEditPlanSheet(plan, overview)
                            : null,
                        icon: Icon(
                          LucideIcons.edit2,
                          color: colors.body,
                          size: QurafySpacing.space4,
                        ),
                      ),
                    ),
                  ]
                : null,
            centerTitle: false,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Khatam Planner',
                  style: typography.heading.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                  ),
                ),
                Text(
                  hasActivePlan
                      ? (plan?.name ?? 'Ramadhan Challenge')
                      : 'Khatam Planner',
                  style: typography.caption.copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
          body: hasActivePlan
              ? RefreshIndicator(
                  color: colors.accent,
                  backgroundColor: colors.surface,
                  onRefresh: () async {
                    context.read<KhatamPlanBloc>().add(
                      const LoadActivePlanOverviewEvent(forceRefresh: true),
                    );
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 3. Card Progress
                        const SizedBox(height: QurafySpacing.space4),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(QurafySpacing.space4),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: colors.edgeSoft,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PROGRESS',
                                style: typography.caption.copyWith(
                                  color: colors.faint,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Hari $daysDone / $totalDays',
                                    style: typography.heading.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colors.ink,
                                    ),
                                  ),
                                  Text(
                                    '$remainingDays hari tersisa',
                                    style: typography.caption.copyWith(
                                      color: colors.muted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: QurafySpacing.space2),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(100),
                                child: LinearProgressIndicator(
                                  value: progressPercent,
                                  backgroundColor: colors.edgeSoft,
                                  color: colors.accent,
                                  minHeight: 8,
                                ),
                              ),
                              const SizedBox(height: QurafySpacing.space4),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildProgressGridItem(
                                      'Sisa Hari',
                                      '$remainingDays hari',
                                      colors,
                                      typography,
                                    ),
                                  ),
                                  Expanded(
                                    child: _buildProgressGridItem(
                                      'Target Khatam',
                                      finishDateStr,
                                      colors,
                                      typography,
                                    ),
                                  ),
                                  Expanded(
                                    child: _buildProgressGridItem(
                                      'Streak',
                                      '$streakDays hari',
                                      colors,
                                      typography,
                                    ),
                                  ),
                                  Expanded(
                                    child: _buildProgressGridItem(
                                      'Total Target',
                                      '$totalDays hari',
                                      colors,
                                      typography,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: QurafySpacing.space4),

                        // 4. Hero Banner (Target Membaca Hari Ini)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: isDark
                                  ? const [Color(0xFF222222), Color(0xFF121212)]
                                  : const [
                                      Color(0xFF26292B),
                                      Color(0xFF0D0F10),
                                    ],
                            ),
                            border: isDark
                                ? Border.all(
                                    color: colors.edge.withValues(alpha: 0.6),
                                    width: 1,
                                  )
                                : Border.all(
                                    color: Colors.white.withValues(alpha: 0.1),
                                    width: 1,
                                  ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                    child: Text(
                                      'HARI KE-${schedule?.dayNumber ?? daysDone} • ${scheduleStatus.toUpperCase()}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                  if (schedule?.scheduledDate != null)
                                    Text(
                                      '${schedule!.scheduledDate.day} ${_getMonthName(schedule.scheduledDate.month)}',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.5,
                                        ),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                scheduleVerseRange,
                                style: typography.heading.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 21,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'HALAMAN',
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.45,
                                              ),
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${schedule?.startPosition.page ?? 1}–${schedule?.endPosition.page ?? 1}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 24,
                                      color: Colors.white.withValues(
                                        alpha: 0.12,
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          left: 12.0,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'JUZ',
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.45,
                                                ),
                                                fontSize: 9,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Juz ${schedule?.startPosition.juz ?? 1}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 24,
                                      color: Colors.white.withValues(
                                        alpha: 0.12,
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          left: 12.0,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'ESTIMASI',
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.45,
                                                ),
                                                fontSize: 9,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              schedule?.estimatedReading != null
                                                  ? '~${schedule!.estimatedReading}'
                                                  : '~15 mnt',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (schedule != null &&
                                  !schedule.isCompleted &&
                                  schedule.hasSessions) ...[
                                const SizedBox(height: 10),
                                GestureDetector(
                                  onTap: () {
                                    ReadingSessionHistorySheet.show(
                                      context,
                                      scheduleId: schedule.id,
                                      dayNumber: schedule.dayNumber,
                                      scheduleTitle: scheduleVerseRange,
                                      totalDurationMinutes:
                                          schedule.totalSessionMinutes,
                                      onContinueReading: () =>
                                          _openFocusModeForSchedule(schedule),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          LucideIcons.history,
                                          size: 13,
                                          color: Colors.white.withValues(
                                            alpha: 0.7,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${schedule.sessionCount} Sesi Tercatat • ${schedule.totalSessionMinutes} mnt${schedule.lastReadPosition != null ? " (Terakhir: ${schedule.lastReadPosition!.surahName ?? 'Ayat'}: ${schedule.lastReadPosition!.verse ?? 1})" : ""}',
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.85,
                                              ),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          LucideIcons.chevronRight,
                                          size: 13,
                                          color: Colors.white.withValues(
                                            alpha: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child:
                                    (schedule != null && schedule.isCompleted)
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.08,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: colors.accent.withValues(
                                              alpha: 0.25,
                                            ),
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(
                                                  LucideIcons.checkCircle2,
                                                  size: 17,
                                                  color: colors.accent,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  'Target Hari Ini Selesai',
                                                  style: typography.body
                                                      .copyWith(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 14,
                                                      ),
                                                ),
                                              ],
                                            ),
                                            Text(
                                              'Alhamdulillah',
                                              style: typography.caption
                                                  .copyWith(
                                                    color: colors.accent,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : ElevatedButton(
                                        onPressed: schedule != null
                                            ? () => _openFocusModeForSchedule(
                                                schedule,
                                              )
                                            : null,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.white,
                                          foregroundColor: Colors.black,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          (schedule != null &&
                                                  schedule.hasSessions)
                                              ? 'Lanjutkan Membaca'
                                              : 'Mulai Membaca',
                                          style: const TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: QurafySpacing.space4),

                        // 5. Heatmap Konsistensi Bacaan
                        QfConsistencyHeatmap(
                          title: 'KONSISTENSI BACAAN',
                          subtitle: '30 Hari Terakhir',
                          days: heatmapDays,
                        ),
                        const SizedBox(height: QurafySpacing.space4),

                        // 6. Timeline List Section with Tabs
                        Text(
                          'RENCANA PERJALANAN',
                          style: typography.caption.copyWith(
                            color: colors.faint,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Segmented Tabs Container
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: colors.edgeSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TabBar(
                            controller: _tabController,
                            indicator: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 2,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            indicatorSize: TabBarIndicatorSize.tab,
                            dividerColor: Colors.transparent,
                            labelColor: colors.ink,
                            unselectedLabelColor: colors.muted,
                            labelStyle: typography.caption.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 11.5,
                            ),
                            unselectedLabelStyle: typography.caption.copyWith(
                              fontWeight: FontWeight.normal,
                              fontSize: 11.5,
                            ),
                            tabs: const [
                              Tab(text: 'Semua'),
                              Tab(text: 'Sisa Target'),
                              Tab(text: 'Selesai'),
                            ],
                          ),
                        ),
                        const SizedBox(height: QurafySpacing.space3),

                        // Tab Content
                        PlanTimelineList(
                          schedules: displayedSchedules,
                          currentScheduleId: schedule?.id,
                          emptyMessage: emptyMsg,
                        ),
                        const SizedBox(height: QurafySpacing.space4),
                      ],
                    ),
                  ),
                )
              : KhatamEmptyState(
                  onCreatePlanPressed: () => _showCreatePlanSheet(),
                ),
        );
      },
    );
  }

  Widget _buildProgressGridItem(
    String label,
    String value,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 8,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: typography.caption.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  String _getMonthName(int month) {
    const months = [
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
    if (month >= 1 && month <= 12) {
      return months[month - 1];
    }
    return 'Sep';
  }
}
