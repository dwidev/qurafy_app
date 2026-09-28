import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/qf_consistency_heatmap.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import '../../domain/utils/plan_pause_calculator.dart';
import '../bloc/khatam_plan/khatam_plan_bloc.dart';
import '../bloc/khatam_plan/khatam_plan_event.dart';
import '../bloc/khatam_plan/khatam_plan_state.dart';
import '../widgets/edit_plan_sheet.dart';
import '../widgets/emoji_rain_animation.dart';
import '../widgets/khatam_empty_state.dart';
import '../widgets/khatam_progress_card.dart';
import '../widgets/missed_schedule_banner.dart';
import '../widgets/pause_plan_sheet.dart';
import '../widgets/pause_status_banner.dart';
import '../widgets/plan_timeline_header.dart';
import '../widgets/plan_timeline_list.dart';
import '../widgets/recovery_plan_sheet.dart';
import '../widgets/resume_shift_dialog.dart';
import '../widgets/schedule_filter_sheet.dart';
import '../widgets/schedule_timeline_skeleton.dart';
import '../widgets/today_schedule_hero_card.dart';

class KhatamPlanPage extends StatelessWidget {
  final bool initialShowRecovery;
  final String? startReadingToken;

  const KhatamPlanPage({
    super.key,
    this.initialShowRecovery = false,
    this.startReadingToken,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<KhatamPlanBloc>()..add(const LoadActivePlanOverviewEvent()),
      child: _KhatamPlanPageView(
        initialShowRecovery: initialShowRecovery,
        startReadingToken: startReadingToken,
      ),
    );
  }
}

class _KhatamPlanPageView extends StatefulWidget {
  final bool initialShowRecovery;
  final String? startReadingToken;

  const _KhatamPlanPageView({
    this.initialShowRecovery = false,
    this.startReadingToken,
  });

  @override
  State<_KhatamPlanPageView> createState() => _KhatamPlanPageViewState();
}

class _KhatamPlanPageViewState extends State<_KhatamPlanPageView> {
  final ScrollController _scrollController = ScrollController();
  String? _activeRainEmoji;
  String? _handledReadingToken;

  // FASE UI (Mode Jeda): keadaan jeda masih lokal supaya alurnya bisa dilihat
  // tanpa backend. Saat endpoint pause/resume disambung, tiga field ini diganti
  // `plan.isPaused`, `plan.pausedUntil`, dan `plan.pauses[]` dari server.
  DateTime? _demoPausedFrom;
  DateTime? _demoPausedUntil;
  int _demoPauseCount = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant _KhatamPlanPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.startReadingToken != null &&
        widget.startReadingToken != _handledReadingToken) {
      final state = context.read<KhatamPlanBloc>().state;
      _checkAutoStart(state);
    }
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

  void _triggerEmojiRain(String emoji) {
    if (!mounted) return;
    setState(() {
      _activeRainEmoji = emoji;
    });
  }

  void _openFocusModeForSchedule(KhatamSchedule targetSchedule) {
    final state = context.read<KhatamPlanBloc>().state;
    String? planTitle;
    int? totalDays;
    if (state is KhatamPlanLoaded) {
      planTitle = state.plan.title;
      totalDays = state.plan.targetDays;
    }
    AppRouter.openFocusModeSheet(
      context: context,
      schedule: targetSchedule,
      planTitle: planTitle,
      totalDays: totalDays,
      onFinished: (emoji) {
        if (emoji != null && emoji.isNotEmpty) {
          _triggerEmojiRain(emoji);
        }
      },
    );
  }

  void _checkAutoStart(KhatamPlanState state) {
    if (widget.startReadingToken == null ||
        widget.startReadingToken == _handledReadingToken) {
      return;
    }
    if (state is KhatamPlanLoaded && state.currentSchedule != null) {
      _handledReadingToken = widget.startReadingToken;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openFocusModeForSchedule(state.currentSchedule!);
        }
      });
    }
  }

  void _showSmartRecovery(KhatamPlanState state) {
    if (!widget.initialShowRecovery) return;
    if (state is KhatamPlanLoaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        RecoveryPlanSheet.show(
          context,
          plan: state.plan,
          overview: state.overview,
        );
      });
    }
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

  /// Panjang jeda yang sedang berjalan, untuk pratinjau pergeseran target.
  int get _demoShiftDays {
    final from = _demoPausedFrom;
    final until = _demoPausedUntil;
    if (from == null || until == null) return 0;

    return PlanPauseCalculator.pauseLengthInDays(
      startDate: from,
      endDate: until,
    );
  }

  bool get _isPaused => _demoPausedUntil != null;

  void _showPauseSheet(KhatamPlan plan, {bool isExtension = false}) {
    PausePlanSheet.show(
      context,
      plan: plan,
      usedPauseCount: _demoPauseCount,
      isExtension: isExtension,
      // Alasan hanya dipakai di UI: kontrak `POST /plans/:id/pause` belum punya
      // field alasan, jadi teksnya sengaja tidak dikirim ke mana pun.
      onConfirm: (endDate, reason) {
        if (!mounted) return;
        setState(() {
          _demoPausedFrom ??= PlanPauseCalculator.dateOnly(DateTime.now());
          _demoPausedUntil = endDate;
          _demoPauseCount += 1;
        });
      },
    );
  }

  void _resumePlan(KhatamPlan plan, KhatamOverview? overview) {
    final from = _demoPausedFrom;
    final until = _demoPausedUntil;
    if (from == null || until == null) return;

    final shiftDays = _demoShiftDays;

    ResumeShiftDialog.show(
      context,
      oldTargetDate: plan.targetDate,
      newTargetDate: PlanPauseCalculator.projectedTargetDate(
        targetDate: plan.targetDate,
        totalShiftDays: shiftDays,
      ),
      shiftDays: shiftDays,
      resumedFrom: overview?.todaySchedule?.resumePosition,
      onStartReading: () {
        if (!mounted) return;
        setState(() {
          _demoPausedFrom = null;
          _demoPausedUntil = null;
        });
      },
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

    return BlocConsumer<KhatamPlanBloc, KhatamPlanState>(
      listener: (context, state) {
        if (state is KhatamPlanLoading) {
          QfLoadingDialog.show(context);
        } else {
          QfLoadingDialog.hide(context);
        }

        _checkAutoStart(state);
        _showSmartRecovery(state);
      },
      builder: (context, state) {
        final plan = state is KhatamPlanLoaded ? state.plan : null;
        final overview = state is KhatamPlanLoaded ? state.overview : null;
        final hasActivePlan = plan != null;

        final schedule = overview?.todaySchedule;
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

        return Stack(
          children: [
            Scaffold(
              appBar: AppBar(
                actions: (hasActivePlan && plan.isActive)
                    ? [
                        if (!isLocked)
                          IconButton(
                            onPressed: () => _showEditPlanSheet(plan, overview),
                            tooltip: 'Ubah target selesai',
                            icon: Icon(
                              LucideIcons.edit2,
                              color: colors.body,
                              size: QurafySpacing.space4,
                            ),
                          ),
                        // Jeda hanya masuk akal pada rencana yang berjalan, dan
                        // saat sedang dijeda aksinya berubah jadi perpanjang.
                        Container(
                          margin: EdgeInsets.only(right: QurafySpacing.space3),
                          child: IconButton(
                            onPressed: () =>
                                _showPauseSheet(plan, isExtension: _isPaused),
                            tooltip: _isPaused
                                ? 'Perpanjang jeda'
                                : 'Jeda rencana',
                            icon: Icon(
                              _isPaused
                                  ? LucideIcons.calendarClock
                                  : LucideIcons.circlePause,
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
                              // 1. Keadaan jeda (Mode Jeda)
                              if (_demoPausedUntil != null)
                                PauseStatusBanner(
                                  pausedUntil: _demoPausedUntil!,
                                  projectedTargetDate:
                                      PlanPauseCalculator.projectedTargetDate(
                                        targetDate: plan.targetDate,
                                        totalShiftDays: _demoShiftDays,
                                      ),
                                  onResume: () => _resumePlan(plan, overview),
                                  onExtend: () =>
                                      _showPauseSheet(plan, isExtension: true),
                                ),

                              // 2. Missed schedule banner (when locked)
                              if (isLocked)
                                MissedScheduleBanner(
                                  plan: plan,
                                  overview: overview,
                                ),

                              // 2. Progress overview card
                              const SizedBox(height: QurafySpacing.space4),
                              KhatamProgressCard(
                                plan: plan,
                                overview: overview,
                                progressPct: progressPct,
                                daysDone: daysDone,
                                totalDays: totalDays,
                                daysLeft: daysLeft,
                                currentStreak: currentStreak,
                              ),

                              // 3. Today schedule hero card
                              const SizedBox(height: QurafySpacing.space4),
                              TodayScheduleHeroCard(
                                plan: plan,
                                overview: overview,
                                schedule: schedule,
                                daysDone: daysDone,
                                scheduleStatus: scheduleStatus,
                                isLocked: isLocked,
                                onOpenSchedule: _openFocusModeForSchedule,
                              ),

                              // 4. Consistency heatmap
                              const SizedBox(height: QurafySpacing.space4),
                              QfConsistencyHeatmap(
                                title: 'KONSISTENSI BACAAN',
                                subtitle: '30 Hari Terakhir',
                                days: heatmapDays,
                              ),

                              // 5. Timeline Header & Filter
                              const SizedBox(height: QurafySpacing.space4),
                              PlanTimelineHeader(
                                activeFilter: activeFilter,
                                activeFilterLabel: activeFilterLabel,
                                onClearFilter: () {
                                  context.read<KhatamPlanBloc>().add(
                                    const ChangeSchedulesFilterEvent('all'),
                                  );
                                },
                                onOpenFilterMenu: () {
                                  ScheduleFilterSheet.show(
                                    context,
                                    activeFilter: activeFilter,
                                    totalCount: totalCount,
                                    upcomingCount: upcomingCount,
                                    completedCount: completedCount,
                                    onFilterSelected: (newFilter) {
                                      context.read<KhatamPlanBloc>().add(
                                        ChangeSchedulesFilterEvent(newFilter),
                                      );
                                    },
                                  );
                                },
                              ),
                              const SizedBox(height: 12),

                              // 6. Ringkasan khatam, hanya saat plan-nya sudah
                              // tuntas. Tanpa baris ini satu-satunya jalan ke
                              // layar selesai adalah lewat sesi baca terakhir,
                              // dan user yang menutup layar itu kehilangan
                              // ringkasannya untuk selamanya.
                              if (plan.status == 'completed') ...[
                                _CompletedPlanBanner(
                                  daysDone: daysDone,
                                  totalDays: totalDays,
                                  percentCompleted:
                                      (overview?.progressPercentage ?? 100)
                                          .round(),
                                  streakDays: currentStreak,
                                  completedAt: plan.completedDate,
                                  onOpenSummary: () =>
                                      AppRouter.openKhatamCompletion(
                                        context: context,
                                        daysDone: daysDone,
                                        totalDays: totalDays,
                                        percentCompleted:
                                            (overview?.progressPercentage ??
                                                    100)
                                                .round(),
                                        streakDays: currentStreak,
                                        completedAt: plan.completedDate,
                                        planTitle: plan.name,
                                      ),
                                ),
                                const SizedBox(height: 12),
                              ],

                              // 7. Timeline List
                              PlanTimelineList(
                                schedules: paginatedList,
                                currentScheduleId: schedule?.id,
                                emptyMessage: emptyMsg,
                                pausedFrom: _demoPausedFrom,
                                pausedUntil: _demoPausedUntil,
                              ),

                              // 7. Pagination Skeleton
                              if (isLoadingMore) ...[
                                const SizedBox(height: 6.0),
                                const ScheduleTimelineSkeleton(),
                                const SizedBox(height: 6.0),
                                const ScheduleTimelineSkeleton(),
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
            ),
            if (_activeRainEmoji != null && _activeRainEmoji!.isNotEmpty)
              Positioned.fill(
                child: EmojiRainAnimation(
                  emoji: _activeRainEmoji!,
                  onFinished: () {
                    if (mounted) {
                      setState(() {
                        _activeRainEmoji = null;
                      });
                    }
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Baris pengingat bahwa plan ini sudah tuntas, dengan jalan ke layar ringkasan.
///
/// Warnanya netral seperti sisa halaman: pencapaian bukan peringatan, dan aturan
/// desain hanya mengizinkan merah untuk aksi merusak.
class _CompletedPlanBanner extends StatelessWidget {
  final int daysDone;
  final int totalDays;
  final int percentCompleted;
  final int streakDays;
  final DateTime? completedAt;
  final VoidCallback onOpenSummary;

  const _CompletedPlanBanner({
    required this.daysDone,
    required this.totalDays,
    required this.percentCompleted,
    required this.streakDays,
    required this.completedAt,
    required this.onOpenSummary,
  });

  /// Tanggal selesainya dipakai kalau backend mengirimnya. Kalau tidak, yang
  /// tersisa hanya panjang rencananya — dan itu lebih jujur daripada mengarang
  /// tanggal hari ini sebagai tanggal selesai.
  String get _subtitle {
    final date = completedAt;
    final headline = date == null
        ? '$totalDays hari rencana'
        : 'Selesai ${DateFormat('d MMMM yyyy', 'id_ID').format(date.toLocal())}';

    return '$headline · $daysDone hari dibaca';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.trophy, color: colors.accent, size: 20),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Khatam selesai',
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 14.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _subtitle,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onOpenSummary,
            style: TextButton.styleFrom(
              foregroundColor: colors.ink,
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space3,
                vertical: QurafySpacing.space2,
              ),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: colors.edge, width: 1.0),
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
              ),
            ),
            child: Text(
              'Ringkasan',
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
