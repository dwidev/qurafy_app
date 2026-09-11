import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/qf_consistency_heatmap.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/create_plan_sheet.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/khatam_empty_state.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/plan_timeline_list.dart';
import 'package:qurafy_app/features/read/presentation/widgets/focus_mode_sheet.dart';

class KhatamPlanPage extends StatelessWidget {
  final String? planId;

  const KhatamPlanPage({super.key, this.planId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<KhatamPlanBloc>()
        ..add(
          planId != null
              ? LoadPlanOverviewEvent(planId!)
              : const LoadActiveKhatamPlanEvent(),
        ),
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
    _tabController = TabController(length: 2, vsync: this);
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

  int _plannerTabIndex = 0; // 0 = Terbaru & Mendatang, 1 = Perjalanan Penuh

  void _showCreatePlanSheet({
    String? planId,
    String? initialName,
    int? initialTargetDays,
    int? initialStartJuz,
  }) {
    final khatamBloc = context.read<KhatamPlanBloc>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => BlocProvider.value(
        value: khatamBloc,
        child: CreatePlanSheet(
          planId: planId,
          initialName: initialName,
          initialTargetDays: initialTargetDays,
          initialStartJuz: initialStartJuz,
        ),
      ),
    );
  }

  final List<TimelineItem> _defaultTimelineItems = const [
    TimelineItem(
      dayNumber: 1,
      range: 'Al-Baqarah 2:10 - Al-Baqarah 2:20',
      date: '28 Agt',
      status: TimelineItemStatus.completed,
    ),
    TimelineItem(
      dayNumber: 2,
      range: 'Al-Baqarah 2:10 - Al-Baqarah 2:20',
      date: '28 Agt',
      status: TimelineItemStatus.completed,
    ),
    TimelineItem(
      dayNumber: 3,
      range: 'Al-Baqarah 2:10 - Al-Baqarah 2:20',
      date: 'Today',
      status: TimelineItemStatus.inProgress,
    ),
    TimelineItem(
      dayNumber: 4,
      range: 'Al-Baqarah 2:10 - Al-Baqarah 2:20',
      date: 'Tomorrow',
      status: TimelineItemStatus.pending,
    ),
    TimelineItem(
      dayNumber: 5,
      range: 'Al-Baqarah 2:10 - Al-Baqarah 2:20',
      date: '31 Agt',
      status: TimelineItemStatus.missed,
    ),
  ];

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

        final scheduleTitle = schedule != null
            ? 'Halaman ${schedule.startPosition.page} - ${schedule.endPosition.page} (${schedule.startPosition.juz != null ? 'Juz ${schedule.startPosition.juz}' : 'Juz 1'})'
            : 'Halaman 21 - 30 (Juz 2)';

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
        final dynamicTimelineItems = schedulesList.isNotEmpty
            ? schedulesList.map((s) {
                final range =
                    '${s.startPosition.surahName ?? 'Surah'} ${s.startPosition.surah ?? 1}:${s.startPosition.verse ?? 1} - ${s.endPosition.surahName ?? 'Surah'} ${s.endPosition.surah ?? 1}:${s.endPosition.verse ?? 10}';
                final dateStr =
                    '${s.scheduledDate.day} ${_getMonthName(s.scheduledDate.month)}';
                final verseCount =
                    (s.endPosition.verse != null &&
                        s.startPosition.verse != null)
                    ? (s.endPosition.verse! - s.startPosition.verse! + 1).abs()
                    : 10;
                return (
                  dayNumber: s.dayNumber,
                  range: range,
                  date: dateStr,
                  verseCount: verseCount,
                  status: s.status,
                );
              }).toList()
            : null;

        return Scaffold(
          appBar: AppBar(
            actions: hasActivePlan
                ? [
                    Container(
                      margin: EdgeInsets.only(right: QurafySpacing.space3),
                      child: IconButton(
                        onPressed: () => _showCreatePlanSheet(
                          planId: plan?.id,
                          initialName: plan?.name,
                          initialTargetDays: totalDays,
                          initialStartJuz: plan?.startPosition.juz,
                        ),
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
              ? Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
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
                              padding: const EdgeInsets.all(
                                QurafySpacing.space4,
                              ),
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
                              padding: const EdgeInsets.all(
                                QurafySpacing.space4,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                gradient: isDark
                                    ? null
                                    : const LinearGradient(
                                        colors: [
                                          Color(0xFF0F3B26),
                                          Color(0xFF051C12),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                color: isDark ? colors.surface : null,
                                border: isDark
                                    ? Border.all(color: colors.edge, width: 1)
                                    : null,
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
                                            alpha: 0.15,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            100,
                                          ),
                                        ),
                                        child: Text(
                                          'HARI KE-${schedule?.dayNumber ?? daysDone} · ${scheduleStatus.toUpperCase()}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        LucideIcons.sparkles,
                                        color: Colors.white70,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: QurafySpacing.space3),
                                  Text(
                                    scheduleTitle,
                                    style: typography.heading.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    scheduleVerseRange,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: const [
                                      Icon(
                                        LucideIcons.clock,
                                        color: Colors.white54,
                                        size: 14,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Estimasi 15 Menit',
                                        style: TextStyle(
                                          color: Colors.white54,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: QurafySpacing.space4),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        showModalBottomSheet(
                                          context: context,
                                          isScrollControlled: true,
                                          backgroundColor: Colors.transparent,
                                          builder: (sheetContext) => FocusModeSheet(
                                            dayNumber: schedule?.dayNumber,
                                            targetTitle: scheduleVerseRange,
                                            estimatedReading:
                                                schedule?.estimatedReading,
                                            onStart: (isPhysical, isFocusMode) async {
                                              if (isPhysical) {
                                                final scheduleQuery =
                                                    schedule != null
                                                    ? '&scheduleId=${schedule.id}&endSurah=${schedule.endPosition.surah ?? ''}&endVerse=${schedule.endPosition.verse ?? ''}&endPage=${schedule.endPosition.page}&targetTitle=${Uri.encodeComponent(scheduleVerseRange)}'
                                                    : '';
                                                final result = await context.push(
                                                  '${AppRouter.physicalTimerPath}?focus=$isFocusMode$scheduleQuery',
                                                );
                                                if (result == true &&
                                                    context.mounted) {
                                                  context
                                                      .read<KhatamPlanBloc>()
                                                      .add(
                                                        const LoadActiveKhatamPlanEvent(),
                                                      );
                                                }
                                              } else {
                                                final scheduleQuery =
                                                    schedule != null
                                                    ? '&scheduleId=${schedule.id}'
                                                    : '';
                                                context.push(
                                                  '${AppRouter.readerPath}?mode=khatam&focus=$isFocusMode$scheduleQuery',
                                                );
                                              }
                                            },
                                          ),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.black,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child: const Text(
                                        'Mulai Membaca',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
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
                                      color: Colors.black.withValues(
                                        alpha: 0.05,
                                      ),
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
                                  fontSize: 12,
                                ),
                                unselectedLabelStyle: typography.caption
                                    .copyWith(
                                      fontWeight: FontWeight.normal,
                                      fontSize: 12,
                                    ),
                                tabs: const [
                                  Tab(text: 'Terbaru & Mendatang'),
                                  Tab(text: 'Perjalanan Penuh'),
                                ],
                              ),
                            ),
                            const SizedBox(height: QurafySpacing.space3),

                            // Timeline items list
                            if (dynamicTimelineItems != null)
                              Column(
                                children: List.generate(
                                  _plannerTabIndex == 0
                                      ? (dynamicTimelineItems.length > 5
                                            ? 5
                                            : dynamicTimelineItems.length)
                                      : dynamicTimelineItems.length,
                                  (index) {
                                    final item = dynamicTimelineItems[index];
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: colors.edgeSoft,
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 32,
                                            height: 32,
                                            decoration: BoxDecoration(
                                              color: colors.edgeSoft,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Center(
                                              child: Text(
                                                '${item.dayNumber}',
                                                style: typography.body.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: colors.body,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.range,
                                                  style: typography.body
                                                      .copyWith(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: colors.ink,
                                                        fontSize: 14,
                                                      ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${item.verseCount} ayat · ${item.date}',
                                                  style: typography.caption
                                                      .copyWith(
                                                        color: colors.muted,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              )
                            else
                              Column(
                                children: List.generate(
                                  _plannerTabIndex == 0
                                      ? 3
                                      : _defaultTimelineItems.length,
                                  (index) {
                                    final item = _defaultTimelineItems[index];
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: colors.edgeSoft,
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 32,
                                            height: 32,
                                            decoration: BoxDecoration(
                                              color: colors.edgeSoft,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Center(
                                              child: Text(
                                                '${item.dayNumber}',
                                                style: typography.body.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: colors.body,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.range,
                                                  style: typography.body
                                                      .copyWith(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: colors.ink,
                                                        fontSize: 14,
                                                      ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '10 ayat · ${item.date}',
                                                  style: typography.caption
                                                      .copyWith(
                                                        color: colors.muted,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            const SizedBox(height: QurafySpacing.space4),
                          ],
                        ),
                      ),
                    ),
                  ],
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
