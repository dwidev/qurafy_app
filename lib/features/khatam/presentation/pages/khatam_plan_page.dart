import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/qf_consistency_heatmap.dart';
import 'package:qurafy_app/core/widgets/qf_loading_dialog.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';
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
      child: BlocConsumer<KhatamPlanBloc, KhatamPlanState>(
        listener: (context, state) {
          if (state is KhatamPlanLoading) {
            QfLoadingDialog.show(context);
          } else {
            QfLoadingDialog.hide(context);
          }
        },
        builder: (context, state) {
          return const _KhatamPlanPageView();
        },
      ),
    );
  }
}

class _KhatamPlanPageView extends StatefulWidget {
  const _KhatamPlanPageView();

  @override
  State<_KhatamPlanPageView> createState() => _KhatamPlanPageViewState();
}

class _KhatamPlanPageViewState extends State<_KhatamPlanPageView> {
  int _plannerFilterIndex = 0; // 0 = Semua, 1 = Sisa, 2 = Selesai

  void _openFocusModeForSchedule(KhatamSchedule targetSchedule) {
    AppRouter.openFocusModeSheet(context: context, schedule: targetSchedule);
  }

  void _navigateToCreatePlan({String? initialName}) async {
    final uri = initialName != null
        ? '${AppRouter.createPlanPath}?initialName=${Uri.encodeComponent(initialName)}'
        : AppRouter.createPlanPath;
    final created = await context.push(uri);
    if (created == true && mounted) {
      context.read<KhatamPlanBloc>().add(const LoadActivePlanOverviewEvent());
    }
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
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return BlocBuilder<KhatamPlanBloc, KhatamPlanState>(
      builder: (context, state) {
        final plan = state is KhatamPlanLoaded ? state.plan : null;
        final overview = state is KhatamPlanLoaded ? state.overview : null;
        final hasActivePlan = plan != null;

        final schedule = overview?.todaySchedule;
        final scheduleVerseRange =
            schedule?.formattedVerseRange ?? 'Memuat jadwal...';

        final progressPct = (overview?.progressPercentage ?? 0.0) / 100.0;
        final daysDone = overview?.completedDays ?? 0;
        final totalDays = overview?.totalDays ?? (plan?.targetDays ?? 30);
        final daysLeft =
            overview?.remainingDays ??
            (plan?.targetDays != null ? (plan!.targetDays - daysDone) : 0);
        final currentStreak = overview?.streakDays ?? 0;

        final scheduleStatus = schedule != null
            ? (schedule.isCompleted
                  ? 'Selesai'
                  : schedule.isMissed
                  ? 'Terlewat'
                  : 'Hari Ini')
            : 'Hari Ini';

        final consistencyData = overview?.consistency ?? [];
        final heatmapDays = consistencyData.isNotEmpty
            ? consistencyData.map((c) {
                QfHeatmapDayStatus status;
                switch (c.status) {
                  case 'completed':
                    status = QfHeatmapDayStatus.completed;
                    break;
                  case 'missed':
                    status = QfHeatmapDayStatus.missed;
                    break;
                  case 'today':
                  case 'upcoming':
                  default:
                    status = QfHeatmapDayStatus.upcoming;
                    break;
                }
                return QfHeatmapDay(
                  status: status,
                  isToday: c.status == 'today',
                );
              }).toList()
            : List.generate(
                totalDays,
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
        if (_plannerFilterIndex == 1) {
          displayedSchedules = pendingSchedules;
          emptyMsg = 'Semua target telah selesai dibaca! Alhamdulillah.';
        } else if (_plannerFilterIndex == 2) {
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
                        onPressed: () => _showEditPlanSheet(plan, overview),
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
                  hasActivePlan ? plan.name : 'Khatam Planner',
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
                                    '${(progressPct * 100).toInt()}%',
                                    style: typography.heading.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colors.accent,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progressPct,
                                  backgroundColor: colors.edgeSoft,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    colors.accent,
                                  ),
                                  minHeight: 6,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: _buildProgressGridItem(
                                      'Sisa Hari',
                                      '$daysLeft hari',
                                      colors,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 32,
                                    color: colors.edgeSoft,
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                        left: QurafySpacing.space3,
                                      ),
                                      child: _buildProgressGridItem(
                                        'Streak',
                                        '$currentStreak hari',
                                        colors,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 32,
                                    color: colors.edgeSoft,
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                        left: QurafySpacing.space3,
                                      ),
                                      child: _buildProgressGridItem(
                                        'Halaman',
                                        '${overview?.readPages ?? 0}/${overview?.totalPages ?? 604}',
                                        colors,
                                      ),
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
                                      scheduleTitle:
                                          schedule.formattedVerseRange,
                                      totalDurationMinutes:
                                          schedule.totalSessionMinutes,
                                      onContinueReading: () =>
                                          _openFocusModeForSchedule(schedule),
                                    );
                                  },
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.12,
                                        ),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          LucideIcons.history,
                                          size: 14,
                                          color: Colors.white.withValues(
                                            alpha: 0.75,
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

                        // 6. Timeline Section Header with Modern Compact Filter Chips
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'RENCANA PERJALANAN',
                              style: typography.caption.copyWith(
                                color: colors.faint,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildFilterChip(
                                  label: 'Semua',
                                  count: allSchedules.length,
                                  index: 0,
                                  colors: colors,
                                ),
                                const SizedBox(width: 6),
                                _buildFilterChip(
                                  label: 'Sisa',
                                  count: pendingSchedules.length,
                                  index: 1,
                                  colors: colors,
                                ),
                                const SizedBox(width: 6),
                                _buildFilterChip(
                                  label: 'Selesai',
                                  count: completedSchedules.length,
                                  index: 2,
                                  colors: colors,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Timeline List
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
                  onCreatePlanPressed: () => _navigateToCreatePlan(),
                ),
        );
      },
    );
  }

  Widget _buildFilterChip({
    required String label,
    required int count,
    required int index,
    required dynamic colors,
  }) {
    final isSelected = _plannerFilterIndex == index;
    return InkWell(
      onTap: () {
        if (_plannerFilterIndex != index) {
          setState(() {
            _plannerFilterIndex = index;
          });
        }
      },
      borderRadius: BorderRadius.circular(100),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
        decoration: BoxDecoration(
          color: isSelected ? colors.ink : colors.surface,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: isSelected ? colors.ink : colors.edge,
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected ? colors.paper : colors.body,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 11.0,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: TextStyle(
                color: isSelected
                    ? colors.paper.withValues(alpha: 0.7)
                    : colors.faint,
                fontWeight: FontWeight.w600,
                fontSize: 10.0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressGridItem(String label, String value, dynamic colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: colors.faint,
            fontSize: 10.0,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 14.0,
          ),
        ),
      ],
    );
  }
}
