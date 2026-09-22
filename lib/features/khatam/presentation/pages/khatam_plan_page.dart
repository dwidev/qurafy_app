import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/qf_consistency_heatmap.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_skeleton.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import '../bloc/khatam_plan/khatam_plan_bloc.dart';
import '../bloc/khatam_plan/khatam_plan_event.dart';
import '../bloc/khatam_plan/khatam_plan_state.dart';
import '../widgets/edit_plan_sheet.dart';
import '../widgets/khatam_empty_state.dart';
import '../widgets/plan_timeline_list.dart';
import '../widgets/reading_session_history_sheet.dart';
import '../widgets/recovery_plan_sheet.dart';

class KhatamPlanPage extends StatelessWidget {
  final bool initialShowRecovery;

  const KhatamPlanPage({super.key, this.initialShowRecovery = false});

  void _showSmartRecovery(BuildContext context, KhatamPlanState state) {
    if (!initialShowRecovery) return;

    if (state is KhatamPlanLoaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        RecoveryPlanSheet.show(
          context,
          plan: state.plan,
          overview: state.overview,
        );
      });
    }
  }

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

          _showSmartRecovery(context, state);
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
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent) {
      context.read<KhatamPlanBloc>().add(const LoadMoreSchedulesEvent());
    }
  }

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

  void _showFilterMenu({
    required BuildContext context,
    required String activeFilter,
    required int totalCount,
    required int upcomingCount,
    required int completedCount,
    required dynamic colors,
    required dynamic typography,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: colors.edge,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Text(
                    'Filter Jadwal Perjalanan',
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 15.0,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _buildFilterMenuItem(
                  title: 'Semua Jadwal',
                  count: totalCount,
                  status: 'all',
                  isSelected: activeFilter == 'all',
                  colors: colors,
                  typography: typography,
                  onTap: () {
                    Navigator.pop(modalContext);
                    if (activeFilter != 'all') {
                      context.read<KhatamPlanBloc>().add(
                        const ChangeSchedulesFilterEvent('all'),
                      );
                    }
                  },
                ),
                _buildFilterMenuItem(
                  title: 'Sisa Target',
                  count: upcomingCount,
                  status: 'upcoming',
                  isSelected: activeFilter == 'upcoming',
                  colors: colors,
                  typography: typography,
                  onTap: () {
                    Navigator.pop(modalContext);
                    if (activeFilter != 'upcoming') {
                      context.read<KhatamPlanBloc>().add(
                        const ChangeSchedulesFilterEvent('upcoming'),
                      );
                    }
                  },
                ),
                _buildFilterMenuItem(
                  title: 'Target Selesai',
                  count: completedCount,
                  status: 'completed',
                  isSelected: activeFilter == 'completed',
                  colors: colors,
                  typography: typography,
                  onTap: () {
                    Navigator.pop(modalContext);
                    if (activeFilter != 'completed') {
                      context.read<KhatamPlanBloc>().add(
                        const ChangeSchedulesFilterEvent('completed'),
                      );
                    }
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterMenuItem({
    required String title,
    required int count,
    required String status,
    required bool isSelected,
    required dynamic colors,
    required dynamic typography,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.accent.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  isSelected ? LucideIcons.checkCircle2 : LucideIcons.circle,
                  size: 16,
                  color: isSelected ? colors.accent : colors.muted,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: typography.body.copyWith(
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? colors.accent : colors.ink,
                    fontSize: 14.0,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? colors.accent : colors.edgeSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: typography.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isSelected ? colors.onAccent : colors.muted,
                  fontSize: 11.0,
                ),
              ),
            ),
          ],
        ),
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

        final isLocked =
            (overview?.hasMissedSchedule ?? false) ||
            (schedule?.isLocked ?? false);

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

        final summary = overview?.schedulesSummary;
        final totalCount = summary?.total != null && summary!.total > 0
            ? summary.total
            : totalDays;
        final upcomingCount =
            summary != null && (summary.total > 0 || summary.upcoming > 0)
            ? summary.upcoming
            : daysLeft;
        final completedCount =
            summary != null && (summary.total > 0 || summary.completed > 0)
            ? summary.completed
            : daysDone;

        final activeFilter = state is KhatamPlanLoaded
            ? state.activeFilter
            : 'all';
        final paginatedList = state is KhatamPlanLoaded
            ? state.paginatedSchedules
            : (overview?.schedules ?? <KhatamSchedule>[]);
        final isLoadingMore =
            state is KhatamPlanLoaded && state.isLoadingMoreSchedules;

        final String emptyMsg;
        final String activeFilterLabel;
        if (activeFilter == 'upcoming') {
          emptyMsg = 'Semua target telah selesai dibaca! Alhamdulillah.';
          activeFilterLabel = 'Sisa Target';
        } else if (activeFilter == 'completed') {
          emptyMsg = 'Belum ada target yang selesai dibaca.';
          activeFilterLabel = 'Target Selesai';
        } else {
          emptyMsg = 'Belum ada jadwal perjalanan.';
          activeFilterLabel = 'Semua';
        }

        return Scaffold(
          appBar: AppBar(
            actions: (hasActivePlan && !isLocked)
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
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.pixels >=
                          notification.metrics.maxScrollExtent - 20) {
                        context.read<KhatamPlanBloc>().add(
                          const LoadMoreSchedulesEvent(),
                        );
                      }
                      return false;
                    },
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: QurafySpacing.space4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isLocked) ...[
                            const SizedBox(height: QurafySpacing.space3),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF1E2024)
                                    : colors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: colors.edge,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: colors.accent.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      LucideIcons.refreshCw,
                                      color: colors.accent,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Jadwal Terlewat Ditemukan',
                                          style: typography.body.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: colors.ink,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Sesuaikan jadwalmu agar target khatam tetap tercapai.',
                                          style: typography.caption.copyWith(
                                            color: colors.muted,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: () => RecoveryPlanSheet.show(
                                      context,
                                      plan: plan,
                                      overview: overview,
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: colors.accent,
                                      textStyle: typography.caption.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    child: const Text('Sesuaikan'),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'PROGRESS',
                                      style: typography.caption.copyWith(
                                        color: colors.faint,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    Text(
                                      'Target: ${plan.targetDate.day} ${_getMonthName(plan.targetDate.month)} ${plan.targetDate.year}',
                                      style: typography.caption.copyWith(
                                        color: colors.muted,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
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
                                    ? const [
                                        Color(0xFF222222),
                                        Color(0xFF121212),
                                      ]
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
                                      color: Colors.white.withValues(
                                        alpha: 0.1,
                                      ),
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
                                        borderRadius: BorderRadius.circular(
                                          100,
                                        ),
                                      ),
                                      child: Text(
                                        isLocked
                                            ? 'JADWAL TERLEWAT • PERLU PENYESUAIAN'
                                            : 'HARI KE-${schedule?.dayNumber ?? daysDone} • ${scheduleStatus.toUpperCase()}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.0,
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
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        scheduleVerseRange,
                                        style: typography.heading.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 21.0,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    ),
                                    if (schedule != null &&
                                        schedule
                                            .formattedArabicSurahName
                                            .isNotEmpty) ...[
                                      const SizedBox(width: 10),
                                      Text(
                                        schedule.formattedArabicSurahName,
                                        textDirection: TextDirection.rtl,
                                        style: typography.arabic.copyWith(
                                          color: Colors.white.withValues(
                                            alpha: 0.85,
                                          ),
                                          fontSize: 18.0,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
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
                                      color: Colors.white.withValues(
                                        alpha: 0.08,
                                      ),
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
                                                fontSize: 9.0,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${schedule?.startPosition.page ?? 1}–${schedule?.endPosition.page ?? 1}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 13.0,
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
                                                  color: Colors.white
                                                      .withValues(alpha: 0.45),
                                                  fontSize: 9.0,
                                                  fontWeight: FontWeight.bold,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Juz ${schedule?.startPosition.juz ?? 1}',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 13.0,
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
                                                  color: Colors.white
                                                      .withValues(alpha: 0.45),
                                                  fontSize: 9.0,
                                                  fontWeight: FontWeight.bold,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                schedule?.estimatedReading !=
                                                        null
                                                    ? '~${schedule!.estimatedReading}'
                                                    : '~15 mnt',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 13.0,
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
                                                fontSize: 11.0,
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
                                  child: isLocked
                                      ? ElevatedButton(
                                          onPressed: () =>
                                              RecoveryPlanSheet.show(
                                                context,
                                                plan: plan,
                                                overview: overview,
                                              ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.white,
                                            foregroundColor: Colors.black,
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                          ),
                                          child: const Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                LucideIcons.refreshCw,
                                                size: 16,
                                                color: Colors.black,
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                'Sesuaikan Jadwal (Smart Recovery)',
                                                style: TextStyle(
                                                  color: Colors.black,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : (schedule != null &&
                                            schedule.isCompleted)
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
                                                          fontSize: 14.0,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                              Text(
                                                'Alhamdulillah',
                                                style: typography.caption
                                                    .copyWith(
                                                      color: colors.accent,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 12.0,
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
                                              borderRadius:
                                                  BorderRadius.circular(14),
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

                          // 6. Header Rencana Perjalanan dengan Tombol Ikon Filter
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'RENCANA PERJALANAN',
                                    style: typography.caption.copyWith(
                                      color: colors.faint,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  if (activeFilter != 'all') ...[
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () {
                                        context.read<KhatamPlanBloc>().add(
                                          const ChangeSchedulesFilterEvent(
                                            'all',
                                          ),
                                        );
                                      },
                                      borderRadius: BorderRadius.circular(100),
                                      child: Container(
                                        padding: const EdgeInsets.fromLTRB(
                                          8,
                                          2,
                                          6,
                                          2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.accent.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            100,
                                          ),
                                          border: Border.all(
                                            color: colors.accent.withValues(
                                              alpha: 0.3,
                                            ),
                                            width: 1.0,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              activeFilterLabel,
                                              style: typography.caption
                                                  .copyWith(
                                                    color: colors.accent,
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                            const SizedBox(width: 4),
                                            Icon(
                                              LucideIcons.x,
                                              size: 11.0,
                                              color: colors.accent,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              InkWell(
                                onTap: () {
                                  _showFilterMenu(
                                    context: context,
                                    activeFilter: activeFilter,
                                    totalCount: totalCount,
                                    upcomingCount: upcomingCount,
                                    completedCount: completedCount,
                                    colors: colors,
                                    typography: typography,
                                  );
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: activeFilter != 'all'
                                        ? colors.accent.withValues(alpha: 0.12)
                                        : colors.edgeSoft,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: activeFilter != 'all'
                                          ? colors.accent.withValues(alpha: 0.3)
                                          : Colors.transparent,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        LucideIcons.listFilter,
                                        size: 14,
                                        color: activeFilter != 'all'
                                            ? colors.accent
                                            : colors.body,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'Filter',
                                        style: typography.caption.copyWith(
                                          color: activeFilter != 'all'
                                              ? colors.accent
                                              : colors.body,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Timeline List
                          PlanTimelineList(
                            schedules: paginatedList,
                            currentScheduleId: schedule?.id,
                            emptyMessage: emptyMsg,
                          ),

                          // Pagination Skeleton Loading Indicator saat scroll mentok
                          if (isLoadingMore) ...[
                            const SizedBox(height: 6.0),
                            _buildScheduleLoadingSkeleton(colors),
                            const SizedBox(height: 6.0),
                            _buildScheduleLoadingSkeleton(colors),
                          ],
                          const SizedBox(height: QurafySpacing.space4),
                        ],
                      ),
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

  Widget _buildScheduleLoadingSkeleton(dynamic colors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 9.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: const Row(
        children: [
          QfSkeleton(width: 38.0, height: 40.0, borderRadius: 9.0),
          SizedBox(width: 11.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                QfSkeleton(width: 170.0, height: 14.0, borderRadius: 4.0),
                SizedBox(height: 5.0),
                QfSkeleton(width: 120.0, height: 11.0, borderRadius: 3.0),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
