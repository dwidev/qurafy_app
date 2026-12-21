import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/errors/error_category.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/router/app_navigator.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/qf_error_view.dart';
import '../../../../core/widgets/qf_consistency_heatmap.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_native_confirm_dialog.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import '../../../haid/domain/entities/haid_pause.dart';
import '../../../haid/presentation/bloc/haid_cubit.dart';
import '../../../haid/presentation/bloc/haid_state.dart';
import '../../../milestone/domain/entities/milestone_trophy.dart';
import '../../../milestone/presentation/milestone_unlock_presenter.dart';
import '../../../milestone/presentation/widgets/trophy_reveal_dialog.dart';
import '../../../share_card/domain/entities/share_card_session_reference.dart';
import '../../domain/entities/schedule_filter.dart';
import '../bloc/khatam_plan/khatam_plan_bloc.dart';
import '../bloc/khatam_plan/khatam_plan_event.dart';
import '../utils/plan_formatters.dart';
import '../bloc/khatam_plan/khatam_plan_state.dart';
import '../reader/khatam_schedule_completion.dart';
import 'haid_pause_page.dart';
import '../widgets/edit_plan_sheet.dart';
import '../widgets/khatam_day_completed_share_overlay.dart';
import '../widgets/khatam_empty_state.dart';
import '../widgets/khatam_progress_card.dart';
import '../widgets/missed_schedule_banner.dart';
import '../widgets/pause_overlay_view.dart';
import '../widgets/pause_plan_sheet.dart';
import '../widgets/plan_timeline_header.dart';
import '../widgets/plan_timeline_list.dart';
import '../widgets/ramadan_planner_context_banner.dart';
import '../widgets/recovery_plan_sheet.dart';
import '../widgets/resume_shift_dialog.dart';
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
    // Bloc dipegang satu instance di bawah shell (lihat AppRouter) supaya tab
    // Plan dan halaman buat plan berbagi langganan realtime yang sama.
    return BlocProvider.value(
      value: context.read<KhatamPlanBloc>(),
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
  String? _handledReadingToken;

  /// Smart Recovery hanya ditawarkan sekali per kunjungan layar. Tanpa penanda
  /// ini, setiap `KhatamPlanLoaded` baru — termasuk yang datang setelah sheet
  /// ditutup — akan membuka ulang sheetnya.
  bool _hasShownSmartRecovery = false;

  /// Lencana yang baru terbuka pada penyelesaian hari ini. Ditampilkan sebagai
  /// banner di atas kartu target, bukan overlay otomatis, supaya pengguna bisa
  /// membukanya lagi kapan pun untuk membagikan kartu pencapaian.
  List<MilestoneTrophy> _unlockedTrophies = const [];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // Muat overview sekali saat halaman pertama dibangun. Di panggil di sini,
    // bukan di `build`, supaya rebuild tidak memicu muat ulang berkali-kali.
    context.read<KhatamPlanBloc>().add(
      LoadActivePlanOverviewEvent(
        language: context.read<LocaleCubit>().state.code,
      ),
    );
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

  /// Merayakan jadwal hari ini yang baru tuntas: overlay capaian dengan hujan
  /// emoji, lalu kartu bagikan.
  ///
  /// Yang dibawa ke halaman kartu hanya [ShareCardScheduleReference]; menit,
  /// halaman, dan rentang bacaan dimuat dari server di sana (§3.19). Dengan
  /// begitu kartu tidak pernah menampilkan angka lama dari state BLoC yang
  /// belum memuat sesi penutup.
  Future<void> _celebrateCompletedDay(
    KhatamScheduleCompletion completion,
  ) async {
    if (!mounted) return;

    final reference = completion.reference;
    final state = context.read<KhatamPlanBloc>().state;
    final overview = state is KhatamPlanLoaded ? state.overview : null;

    var shouldShare = false;
    if (reference is ShareCardScheduleReference &&
        reference.scheduleId.isNotEmpty &&
        state is KhatamPlanLoaded &&
        overview != null) {
      final completedSchedule = _scheduleById(overview, reference.scheduleId);

      shouldShare = await KhatamDayCompletedShareOverlay.show(
        context,
        planTitle: state.plan.title,
        dayNumber: completedSchedule?.dayNumber ?? overview.currentDay,
        totalDays: overview.totalDays,
        percentCompleted: overview.progressPercentage.round(),
        streakDays: overview.streakDays,
        emoji: completion.emoji ?? '',
      );
      if (!mounted) return;
    }

    final milestone = completion.milestone;
    final unlocked =
        milestone?.newlyUnlocked
            .map(milestoneTrophyByCode)
            .whereType<MilestoneTrophy>()
            .sortedByTier() ??
        const <MilestoneTrophy>[];
    setState(() => _unlockedTrophies = unlocked);

    // Setelah overlay "Alhamdulillah" ditutup, lencana baru dirayakan sekali.
    // Baris kaca di atas status target tetap disimpan supaya kartu pencapaian
    // bisa dibuka dan dibagikan lagi kapan pun.
    await MilestoneUnlockPresenter.present(context, milestone);
    if (!mounted || !shouldShare || reference is! ShareCardScheduleReference) {
      return;
    }

    AppNavigator.openShareCardSession(context, reference);
  }

  /// Mencari jadwal berdasarkan id di overview: cek `todaySchedule` lebih dulu,
  /// lalu daftar jadwal yang tampil. Dipakai supaya overlay tetap menunjuk hari
  /// yang barusan dibaca walau state sudah bergeser.
  KhatamSchedule? _scheduleById(KhatamOverview? overview, String id) {
    if (overview == null) return null;
    if (overview.todaySchedule?.id == id) return overview.todaySchedule;
    for (final schedule in overview.schedules) {
      if (schedule.id == id) return schedule;
    }
    return null;
  }

  void _openFocusModeForSchedule(KhatamSchedule targetSchedule) {
    final state = context.read<KhatamPlanBloc>().state;
    String? planTitle;
    int? totalDays;
    if (state is KhatamPlanLoaded) {
      planTitle = state.plan.title;
      totalDays = state.plan.targetDays;
    }
    AppNavigator.openFocusModeSheet(
      context: context,
      schedule: targetSchedule,
      planTitle: planTitle,
      totalDays: totalDays,
      onFinished: (result) {
        if (result is KhatamScheduleCompletion) {
          _celebrateCompletedDay(result);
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
    if (_hasShownSmartRecovery) return;
    if (state is KhatamPlanLoaded) {
      _hasShownSmartRecovery = true;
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

  void _navigateToCreatePlan({String? initialName, int? durationDays}) {
    AppNavigator.openCreatePlan(
      context: context,
      initialName: initialName,
      durationDays: durationDays,
    );
  }

  /// Meneruskan pilihan sheet filter ke BLoC.
  ///
  /// `'today'` diterjemahkan BLoC menjadi `from=today` dengan `status=all`
  /// (§3.9) — nilainya sendiri disimpan terpisah dari `'all'` supaya chip di
  /// header tahu filter mana yang sedang menyala.
  void _selectFilter(String filter) {
    context.read<KhatamPlanBloc>().add(ChangeSchedulesFilterEvent(filter));
  }

  /// Satu baris menu filter. Pilihan dan efeknya sama dengan sheet filter lama;
  /// hanya cara membukanya yang pindah ke app bar.
  PopupMenuItem<String> _filterItem({
    required String value,
    required IconData icon,
    required String label,
    required bool isSelected,
    int? count,
  }) {
    return PopupMenuItem<String>(
      value: value,
      height: 44.0,
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
      child: _FilterMenuItem(
        icon: icon,
        label: label,
        count: count,
        isSelected: isSelected,
      ),
    );
  }

  /// Opsi "Hari ini" hanya ditawarkan saat penyaringan itu masuk akal.
  ///
  /// Rencana `upcoming` belum punya hari berjalan — menyaring `from=today`
  /// akan mengosongkan timeline-nya. Chip-nya sendiri tetap tampil selama
  /// filter aktif, supaya selalu ada jalan untuk menutupnya.
  bool _isTodayFilterAvailable({required bool isUpcoming}) => !isUpcoming;

  /// Jeda yang masih berjalan belum punya `shiftDays`, jadi hanya jeda yang
  /// sudah selesai yang dihitung sebagai pergeseran tercatat. Tanpa pemisahan
  /// ini, jeda berjalan terhitung dua kali di pratinjau sheet.
  int _recordedPauseShift(KhatamPlan plan) =>
      plan.pauses.fold<int>(0, (sum, pause) => sum + pause.shiftDays);

  void _showPauseSheet(
    KhatamPlan plan, {
    bool isExtension = false,
    bool isTodayCompleted = false,
  }) {
    PausePlanSheet.show(
      context,
      plan: plan,
      usedPauseCount: plan.pauses.length,
      recordedShiftDays: _recordedPauseShift(plan),
      isExtension: isExtension,
      isTodayCompleted: isTodayCompleted,
      pausedUntil: isExtension ? plan.pausedUntil : null,
      onConfirm: (endDate, reason, reasonNote) {
        context.read<KhatamPlanBloc>().add(
          PauseKhatamPlanEvent(
            planId: plan.id,
            endDate: endDate,
            reason: reason,
            reasonNote: reasonNote,
            language: context.read<LocaleCubit>().state.code,
          ),
        );
      },
    );
  }

  void _resumePlan(KhatamPlan plan) {
    context.read<KhatamPlanBloc>().add(
      ResumeKhatamPlanEvent(
        planId: plan.id,
        language: context.read<LocaleCubit>().state.code,
      ),
    );
  }

  /// Hasil jeda dan lanjut datang dari server, jadi dialog serta pesannya
  /// ditampilkan setelah response diterima — bukan optimistis di sisi klien.
  ///
  /// Konfirmasi jeda dan lanjut kini muncul sebagai notifikasi lokal dari BLoC;
  /// yang tersisa di sini hanya dialog "Mulai baca" (lanjut) karena membawa aksi
  /// yang harus disentuh, dan snackbar galat yang menuntut perhatian langsung.
  void _handlePlanActionFeedback(KhatamPlanState state) {
    if (state is! KhatamPlanLoaded) return;

    if (state.isActionInProgress) {
      QfLoadingDialog.show(context);
      return;
    }

    final pauseResult = state.pauseResult;
    if (pauseResult != null) {
      QfLoadingDialog.hide(context);
      // Pesan jeda ditampilkan sebagai notifikasi lokal oleh BLoC, bukan
      // snackbar di sini — pesannya tetap terlihat setelah layar berganti.
      context.read<KhatamPlanBloc>().add(const ClearPlanActionFeedbackEvent());
      return;
    }

    final resumeResult = state.resumeResult;
    if (resumeResult != null) {
      QfLoadingDialog.hide(context);
      // Tanpa pergeseran target tidak ada yang perlu dikabarkan: lanjut lebih
      // awal dari jadwal cukup diam, seperti resume biasa.
      if (resumeResult.shiftDays > 0) {
        ResumeShiftDialog.show(
          context,
          oldTargetDate: resumeResult.oldTargetDate,
          newTargetDate: resumeResult.newTargetDate,
          shiftDays: resumeResult.shiftDays,
          resumedFrom: resumeResult.resumedFrom,
          onStartReading: () {
            final schedule = state.currentSchedule;
            if (schedule != null) _openFocusModeForSchedule(schedule);
          },
        );
      }
      context.read<KhatamPlanBloc>().add(const ClearPlanActionFeedbackEvent());
      return;
    }

    final actionError = state.actionError;
    if (actionError != null) {
      QfLoadingDialog.hide(context);
      QfSnackBar.error(context, actionError);
      context.read<KhatamPlanBloc>().add(const ClearPlanActionFeedbackEvent());
    }
  }

  /// Bulan yang dibuka pertama di kalender konsistensi.
  ///
  /// Utamanya bulan jadwal hari ini — itulah yang paling relevan dibaca.
  /// Bila plan belum berjalan (`upcoming`) atau sudah selesai, "hari ini"
  /// berada di luar rentang sehingga kalendernya akan terbuka kosong; untuk
  /// itu dipakai bulan pertama / terakhir rentang sebagai gantinya.
  DateTime _calendarInitialMonth({
    required KhatamPlan plan,
    required KhatamSchedule? todaySchedule,
  }) {
    final start = plan.startDate;
    final target = plan.targetDate;
    final now = DateTime.now();

    if (now.isBefore(start)) return start;
    if (now.isAfter(target)) return target;

    // Di dalam rentang: ikuti jadwal hari ini bila ada, kalau tidak `now`.
    return todaySchedule?.scheduledDate ?? now;
  }

  /// Kunci tanggal yang dipakai `consistency[].date` (`YYYY-MM-DD`).
  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  void _showEditPlanSheet(KhatamPlan plan, KhatamOverview? overview) {
    final khatamBloc = context.read<KhatamPlanBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: khatamBloc,
        child: EditPlanSheet(plan: plan, overview: overview),
      ),
    );
  }

  /// Batalkan rencana khatam — aksi merusak, jadi selalu lewat konfirmasi.
  ///
  /// Dulu tombolnya tinggal di layar "Ubah target selesai"; sekarang di menu
  /// app bar supaya aksi merusak tidak berdekatan dengan aksi menyimpan.
  Future<void> _handleCancelPlan(KhatamPlan plan) async {
    final l10n = context.l10n;
    final confirm = await QfNativeConfirmDialog.show(
      context: context,
      title: l10n.khatamCancelPlanTitle,
      message: l10n.khatamCancelPlanMessage,
      confirmLabel: l10n.khatamCancelPlanConfirm,
      cancelLabel: l10n.khatamBack,
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      context.read<KhatamPlanBloc>().add(
        CancelKhatamPlanEvent(
          plan.id,
          language: context.read<LocaleCubit>().state.code,
        ),
      );
    }
  }

  /// Kartu capaian untuk satu hari yang sudah tuntas di daftar rencana.
  ///
  /// Hanya id jadwal yang dikirim; halaman kartu memuat ringkasannya dari
  /// server, jadi angka menit selalu versi final.
  void _shareSchedule(KhatamSchedule schedule) {
    AppNavigator.openShareCardSession(
      context,
      ShareCardScheduleReference(schedule.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HaidCubit, HaidState>(
      listenWhen: (previous, current) => previous.isActive && !current.isActive,
      listener: (context, state) {
        context.read<KhatamPlanBloc>().add(
          LoadActivePlanOverviewEvent(
            forceRefresh: true,
            language: context.read<LocaleCubit>().state.code,
          ),
        );
      },
      builder: (context, haidState) {
        if (haidState.isActive) {
          return const HaidPausePage();
        }
        return _buildPlanner(context);
      },
    );
  }

  Widget _buildPlanner(BuildContext context) {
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
        _handlePlanActionFeedback(state);
      },
      builder: (context, state) {
        final plan = state is KhatamPlanLoaded ? state.plan : null;
        final overview = state is KhatamPlanLoaded ? state.overview : null;
        final hasActivePlan = plan != null;

        final schedule = overview?.todaySchedule;
        final progressPct = (overview?.progressPercentage ?? 0.0) / 100.0;
        final daysDone = overview?.currentDay ?? 0;
        final totalDays = overview?.totalDays ?? (plan?.targetDays ?? 30);
        final daysLeft =
            overview?.remainingDays ??
            (plan?.targetDays != null ? (plan!.targetDays - daysDone) : 0);
        final currentStreak = overview?.streakDays ?? 0;

        final isLocked =
            (overview?.hasMissedSchedule ?? false) ||
            (schedule?.isLocked ?? false);

        final l10n = context.l10n;

        final scheduleStatus = schedule != null
            ? (schedule.isCompleted
                  ? l10n.khatamStatusCompleted
                  : schedule.isMissed
                  ? l10n.khatamStatusMissed
                  : l10n.khatamStatusToday)
            : l10n.khatamStatusToday;

        final consistencyData = overview?.consistency ?? [];

        // Hari yang jadwalnya sudah tuntas selalu hijau, walau strip dari server
        // belum ikut bergerak: menyelesaikan bacaan mengubah state ini lebih
        // dulu daripada response berikutnya, dan menunggu server membuat kotak
        // hari itu terlihat belum selesai padahal sudah.
        final completedDateKeys = <String>{
          for (final s in overview?.schedules ?? const <KhatamSchedule>[])
            if (s.isCompleted) _dateKey(s.scheduledDate),
        };
        final haidDateKeys = HaidPauseCalculator.haidDateKeys(
          context.read<HaidCubit>().state.periods,
          today: DateTime.now(),
        );

        final heatmapDays = consistencyData.isNotEmpty
            ? consistencyData.asMap().entries.map((entry) {
                final i = entry.key;
                final c = entry.value;
                QfHeatmapDayStatus status;
                if (completedDateKeys.contains(c.date)) {
                  status = QfHeatmapDayStatus.completed;
                } else if (haidDateKeys.contains(c.date)) {
                  status = QfHeatmapDayStatus.haid;
                } else {
                  switch (c.status) {
                    case 'completed':
                      status = QfHeatmapDayStatus.completed;
                      break;
                    case 'missed':
                      status = QfHeatmapDayStatus.missed;
                      break;
                    case 'paused':
                      status = QfHeatmapDayStatus.paused;
                      break;
                    case 'today':
                    case 'upcoming':
                    default:
                      status = QfHeatmapDayStatus.upcoming;
                      break;
                  }
                }
                return QfHeatmapDay(
                  status: status,
                  isToday: c.status == 'today',
                  date: DateTime.tryParse(c.date),
                  dayNumber: i + 1,
                );
              }).toList()
            : List.generate(
                totalDays,
                (i) => QfHeatmapDay(
                  status: i < daysDone
                      ? QfHeatmapDayStatus.completed
                      : QfHeatmapDayStatus.upcoming,
                  isToday: i == daysDone,
                  dayNumber: i + 1,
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
        // Timeline dibuka dengan chip "Hari ini" menyala, kecuali rencana
        // `upcoming` (belum ada hari yang berjalan).
        final isTodayOptionAvailable = _isTodayFilterAvailable(
          isUpcoming: plan?.isUpcoming ?? false,
        );
        final paginatedList = state is KhatamPlanLoaded
            ? state.paginatedSchedules
            : (overview?.schedules ?? <KhatamSchedule>[]);
        final isLoadingMore =
            state is KhatamPlanLoaded && state.isLoadingMoreSchedules;

        final String emptyMsg;
        final String activeFilterLabel;
        if (activeFilter == ScheduleFilter.today) {
          emptyMsg = l10n.khatamFilterEmptyToday;
          activeFilterLabel = l10n.khatamFilterToday;
        } else if (activeFilter == ScheduleFilter.upcoming) {
          emptyMsg = l10n.khatamFilterEmptyUpcoming;
          activeFilterLabel = l10n.khatamFilterUpcoming;
        } else if (activeFilter == ScheduleFilter.completed) {
          emptyMsg = l10n.khatamFilterEmptyCompleted;
          activeFilterLabel = l10n.khatamFilterCompleted;
        } else {
          emptyMsg = l10n.khatamFilterEmptyAll;
          activeFilterLabel = l10n.khatamFilterAll;
        }

        return Stack(
          children: [
            Scaffold(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              appBar: AppBar(
                centerTitle: false,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.khatamPlannerTitle,
                      style: typography.heading.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                      ),
                    ),
                    Text(
                      hasActivePlan ? plan.name : l10n.khatamPlannerTitle,
                      style: typography.caption.copyWith(color: colors.muted),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    onPressed: () =>
                        context.push(AppRouter.journeyCalendarPath),
                    tooltip: l10n.khatamTooltipJourneyCalendar,
                    icon: Icon(
                      LucideIcons.calendarDays,
                      color: colors.body,
                      size: QurafySpacing.space4,
                    ),
                  ),
                  IconButton(
                    onPressed: () => context.push(AppRouter.khatamArchivePath),
                    tooltip: l10n.khatamTooltipArchive,
                    icon: Icon(
                      LucideIcons.archive,
                      color: colors.body,
                      size: QurafySpacing.space4,
                    ),
                  ),
                  if (hasActivePlan && plan.isActive && !plan.isPaused)
                    PopupMenuButton<_PlanAction>(
                      onSelected: (action) => switch (action) {
                        _PlanAction.editTarget => _showEditPlanSheet(
                          plan,
                          overview,
                        ),
                        _PlanAction.pause => _showPauseSheet(
                          plan,
                          isExtension: plan.isPaused,
                          isTodayCompleted: schedule?.status == 'completed',
                        ),
                        _PlanAction.cancelTarget => _handleCancelPlan(plan),
                      },
                      tooltip: l10n.khatamTooltipPlanActions,
                      offset: const Offset(0, 6),
                      constraints: const BoxConstraints(minWidth: 232.0),
                      icon: Icon(
                        LucideIcons.moreVertical,
                        color: colors.body,
                        size: QurafySpacing.space4,
                      ),
                      itemBuilder: (context) => [
                        PopupMenuItem<_PlanAction>(
                          enabled: false,
                          height: 34.0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: QurafySpacing.space4,
                          ),
                          child: Text(
                            l10n.khatamMenuPlanActionsHeader,
                            style: context.typography.caption.copyWith(
                              color: context.colors.faint,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        if (!isLocked)
                          PopupMenuItem<_PlanAction>(
                            value: _PlanAction.editTarget,
                            height: 44.0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: QurafySpacing.space4,
                            ),
                            child: _PlanMenuItem(
                              icon: LucideIcons.edit2,
                              label: l10n.khatamMenuEditTarget,
                            ),
                          ),
                        if (!plan.isUpcoming)
                          PopupMenuItem<_PlanAction>(
                            value: _PlanAction.pause,
                            height: 44.0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: QurafySpacing.space4,
                            ),
                            child: _PlanMenuItem(
                              icon: LucideIcons.circlePause,
                              label: l10n.khatamMenuPausePlan,
                            ),
                          ),
                        PopupMenuItem<_PlanAction>(
                          value: _PlanAction.cancelTarget,
                          height: 44.0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: QurafySpacing.space4,
                          ),
                          child: _PlanMenuItem(
                            icon: LucideIcons.trash2,
                            label: l10n.khatamMenuCancelPlan,
                            isDestructive: true,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              body: state is KhatamPlanError
                  ? QfErrorView(
                      category: errorCategoryFromCode(state.code),
                      onRetry: () => context.read<KhatamPlanBloc>().add(
                        LoadActivePlanOverviewEvent(
                          forceRefresh: true,
                          language: context.read<LocaleCubit>().state.code,
                        ),
                      ),
                    )
                  : hasActivePlan
                  ? RefreshIndicator(
                      color: colors.accent,
                      backgroundColor: colors.surface,
                      onRefresh: () {
                        final completer = Completer<void>();
                        context.read<KhatamPlanBloc>().add(
                          LoadActivePlanOverviewEvent(
                            forceRefresh: true,
                            completer: completer,
                            language: context.read<LocaleCubit>().state.code,
                          ),
                        );
                        return completer.future;
                      },
                      // Selama dijeda, isi halaman diganti keadaan jeda —
                      // bukan ditumpuki banner. Tidak ada target harian yang
                      // perlu dikejar, jadi tidak ada yang perlu ditampilkan
                      // di belakangnya.
                      child: plan.isPaused
                          ? PauseOverlayView(
                              plan: plan,
                              overview: overview,
                              todaySchedule: schedule,
                              onResume: () => _resumePlan(plan),
                              onExtend: () =>
                                  _showPauseSheet(plan, isExtension: true),
                              onReadToday: schedule != null
                                  ? () => _openFocusModeForSchedule(schedule)
                                  : null,
                            )
                          : NotificationListener<ScrollNotification>(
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
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // 1. Missed schedule banner (when locked)
                                    if (isLocked)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: QurafySpacing.space4,
                                        ),
                                        child: MissedScheduleBanner(
                                          plan: plan,
                                          overview: overview,
                                        ),
                                      ),

                                    // Banner Ramadan full-bleed menyatu dengan
                                    // sisi kiri/kanan layar tanpa margin.
                                    RamadanPlannerContextBanner(
                                      plan: plan,
                                      onSaveTarget: (targetDate) {
                                        context.read<KhatamPlanBloc>().add(
                                          RegenerateKhatamPlanEvent(
                                            planId: plan.id,
                                            targetDate: formatIsoDate(
                                              targetDate,
                                            ),
                                            operation:
                                                RegenerateOperation.targetChange,
                                            language: context
                                                .read<LocaleCubit>()
                                                .state
                                                .code,
                                          ),
                                        );
                                      },
                                      margin: EdgeInsets.zero,
                                    ),

                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: QurafySpacing.space4,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // 2. Progress overview card
                                          const SizedBox(
                                            height: QurafySpacing.space4,
                                          ),
                                          KhatamProgressCard(
                                            plan: plan,
                                            overview: overview,
                                            progressPct: progressPct,
                                            days: daysDone,
                                            totalDays: totalDays,
                                            daysLeft: daysLeft,
                                            currentStreak: currentStreak,
                                          ),

                                          // 3. Today schedule hero card
                                          const SizedBox(
                                            height: QurafySpacing.space4,
                                          ),
                                          TodayScheduleHeroCard(
                                            plan: plan,
                                            overview: overview,
                                            schedule: schedule,
                                            daysDone: daysDone,
                                            scheduleStatus: scheduleStatus,
                                            isLocked: isLocked,
                                            unlockedTrophies: _unlockedTrophies,
                                            onMilestonesTap: () =>
                                                showTrophyCarousel(
                                                  context,
                                                  trophies: _unlockedTrophies,
                                                  achieved: true,
                                                  caption: l10n
                                                      .khatamMilestoneAchievedCaption,
                                                ),
                                            onOpenSchedule:
                                                _openFocusModeForSchedule,
                                            // Saat countdown plan `upcoming` habis,
                                            // muat ulang overview supaya kartu beralih
                                            // ke tampilan aktif tanpa buka-tutup app.
                                            onCountdownComplete: () => context
                                                .read<KhatamPlanBloc>()
                                                .add(
                                                  LoadActivePlanOverviewEvent(
                                                    language: context
                                                        .read<LocaleCubit>()
                                                        .state
                                                        .code,
                                                  ),
                                                ),
                                          ),

                                          // 4. Consistency heatmap
                                          const SizedBox(
                                            height: QurafySpacing.space4,
                                          ),
                                          QfConsistencyHeatmap(
                                            title: l10n.khatamHeatmapTitle,
                                            subtitle:
                                                l10n.khatamHeatmapSubtitle,
                                            days: heatmapDays,
                                            streakDays: currentStreak,
                                            rangeStart: plan.startDate,
                                            rangeEnd: plan.targetDate,
                                            initialMonth: _calendarInitialMonth(
                                              plan: plan,
                                              todaySchedule: schedule,
                                            ),
                                          ),

                                          // 5. Timeline Header & Filter
                                          const SizedBox(
                                            height: QurafySpacing.space4,
                                          ),
                                          PlanTimelineHeader(
                                            activeFilter: activeFilter,
                                            activeFilterLabel:
                                                activeFilterLabel,
                                            onClearFilter: () {
                                              context.read<KhatamPlanBloc>().add(
                                                const ClearTodayFilterEvent(),
                                              );
                                            },
                                            filterAction: _FilterTrigger(
                                              isActive:
                                                  activeFilter !=
                                                  ScheduleFilter.all,
                                              onSelected: _selectFilter,
                                              itemBuilder: (context) => [
                                                PopupMenuItem<String>(
                                                  enabled: false,
                                                  height: 34.0,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal:
                                                            QurafySpacing
                                                                .space4,
                                                      ),
                                                  child: Text(
                                                    l10n.khatamFilterSheetTitle,
                                                    style: context
                                                        .typography
                                                        .caption
                                                        .copyWith(
                                                          color: context
                                                              .colors
                                                              .faint,
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          letterSpacing: 0.8,
                                                        ),
                                                  ),
                                                ),
                                                if (isTodayOptionAvailable)
                                                  _filterItem(
                                                    value: ScheduleFilter.today,
                                                    icon: LucideIcons
                                                        .calendarDays,
                                                    label:
                                                        l10n.khatamFilterToday,
                                                    isSelected:
                                                        activeFilter ==
                                                        ScheduleFilter.today,
                                                  ),
                                                _filterItem(
                                                  value: ScheduleFilter.all,
                                                  icon: LucideIcons.layoutList,
                                                  label: l10n
                                                      .khatamFilterAllSchedules,
                                                  count: totalCount,
                                                  isSelected:
                                                      activeFilter ==
                                                      ScheduleFilter.all,
                                                ),
                                                _filterItem(
                                                  value:
                                                      ScheduleFilter.upcoming,
                                                  icon: LucideIcons.circle,
                                                  label: l10n
                                                      .khatamFilterRemainingTargets,
                                                  count: upcomingCount,
                                                  isSelected:
                                                      activeFilter ==
                                                      ScheduleFilter.upcoming,
                                                ),
                                                _filterItem(
                                                  value:
                                                      ScheduleFilter.completed,
                                                  icon:
                                                      LucideIcons.checkCircle2,
                                                  label: l10n
                                                      .khatamFilterCompletedTargets,
                                                  count: completedCount,
                                                  isSelected:
                                                      activeFilter ==
                                                      ScheduleFilter.completed,
                                                ),
                                              ],
                                            ),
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
                                                  (overview?.progressPercentage ??
                                                          100)
                                                      .round(),
                                              streakDays: currentStreak,
                                              completedAt: plan.completedDate,
                                              onCreateNew: () => context
                                                  .read<KhatamPlanBloc>()
                                                  .add(
                                                    LoadPlanOverviewEvent(
                                                      language: context
                                                          .read<LocaleCubit>()
                                                          .state
                                                          .code,
                                                    ),
                                                  ),
                                            ),
                                            const SizedBox(height: 12),
                                          ],

                                          // 7. Timeline List
                                          PlanTimelineList(
                                            schedules: paginatedList,
                                            currentScheduleId: schedule?.id,
                                            emptyMessage: emptyMsg,
                                            pauses: plan.pauses,
                                            onShareSchedule: _shareSchedule,
                                          ),

                                          // 7. Pagination Skeleton
                                          if (isLoadingMore) ...[
                                            const SizedBox(height: 6.0),
                                            const ScheduleTimelineSkeleton(),
                                            const SizedBox(height: 6.0),
                                            const ScheduleTimelineSkeleton(),
                                          ],

                                          // 8. Aksi rencana (ubah target & jeda) kini
                                          // dikumpulkan di menu overflow app bar —
                                          // tidak lagi diduplikasi di ujung halaman.
                                          const SizedBox(
                                            height: QurafySpacing.space4,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    )
                  : KhatamEmptyState(
                      onCreatePlanPressed: () => _navigateToCreatePlan(),
                      onRefresh: () {
                        final completer = Completer<void>();
                        context.read<KhatamPlanBloc>().add(
                          LoadActivePlanOverviewEvent(
                            forceRefresh: true,
                            completer: completer,
                            language: context.read<LocaleCubit>().state.code,
                          ),
                        );
                        return completer.future;
                      },
                      // Template: satu ketukan langsung membuka form dengan
                      // nama & durasi terisi. Titik awal tetap Juz 1 — template
                      // hanya membedakan tempo.
                      onTemplateSelected: (template) => _navigateToCreatePlan(
                        initialName: template.localizedSuggestedName(context),
                        durationDays: template.durationDays,
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Aksi rencana yang dikumpulkan di menu overflow app bar.
enum _PlanAction { editTarget, pause, cancelTarget }

/// Satu baris menu aksi rencana: ikon + label.
///
/// [isDestructive] menyalakan warna merah untuk aksi merusak (mis. batalkan
/// target), memakai token `danger` agar konsisten di light & dark.
/// Pemicu menu filter di baris header timeline.
///
/// Netral di kedua keadaan; penanda "sedang menyaring" cukup lewat ikon, bukan
/// warna hijau.
class _FilterTrigger extends StatelessWidget {
  static const double _radius = 10.0;

  final bool isActive;
  final ValueChanged<String> onSelected;
  final List<PopupMenuEntry<String>> Function(BuildContext context) itemBuilder;

  const _FilterTrigger({
    required this.isActive,
    required this.onSelected,
    required this.itemBuilder,
  });

  Future<void> _openMenu(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final buttonRect = Rect.fromPoints(
      box.localToGlobal(Offset.zero, ancestor: overlay),
      box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
    );

    final selected = await showMenu<String>(
      context: context,
      // Sama seperti PopupMenuButton: menu menempel di bawah tombol.
      position: RelativeRect.fromRect(
        buttonRect.shift(const Offset(0, 6)),
        Offset.zero & overlay.size,
      ),
      constraints: const BoxConstraints(minWidth: 232.0),
      items: itemBuilder(context),
    );
    if (selected != null) onSelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Material(
      color: colors.edgeSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_radius),
        side: BorderSide(color: isActive ? colors.edge : Colors.transparent),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(_radius),
        onTap: () => _openMenu(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.listFilter,
                size: 14,
                color: isActive ? colors.ink : colors.body,
              ),
              const SizedBox(width: 5),
              Text(
                context.l10n.khatamFilterLabel,
                style: typography.caption.copyWith(
                  color: isActive ? colors.ink : colors.body,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu pilihan filter di menu header timeline. Pilihan aktif ditandai centang
/// di kanan, bukan latar hijau, supaya menunya tetap tenang.
class _FilterMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final int? count;

  const _FilterMenuItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Icon(icon, size: 18.0, color: colors.body),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 14.0,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: QurafySpacing.space2),
          Text(
            '$count',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (isSelected) ...[
          const SizedBox(width: QurafySpacing.space2),
          Icon(LucideIcons.check, size: 16.0, color: colors.accent),
        ],
      ],
    );
  }
}

class _PlanMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDestructive;

  const _PlanMenuItem({
    required this.icon,
    required this.label,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final foreground = isDestructive ? colors.danger : colors.ink;

    return Row(
      children: [
        Icon(
          icon,
          size: 18.0,
          color: isDestructive ? colors.danger : colors.body,
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.copyWith(
              color: foreground,
              fontSize: 14.0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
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
  final VoidCallback onCreateNew;

  const _CompletedPlanBanner({
    required this.daysDone,
    required this.totalDays,
    required this.percentCompleted,
    required this.streakDays,
    required this.completedAt,
    required this.onCreateNew,
  });

  String _subtitle(BuildContext context) {
    final l10n = context.l10n;
    final date = completedAt;
    final headline = date == null
        ? l10n.khatamCompletedBannerPlanDays(totalDays)
        : l10n.khatamCompletedBannerDate(
            DateFormat(
              'd MMMM yyyy',
              Localizations.localeOf(context).toString(),
            ).format(date.toLocal()),
          );

    return l10n.khatamCompletedBannerSubtitle(headline, daysDone);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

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
                  l10n.khatamCompletedBadge,
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 14.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _subtitle(context),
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
            onPressed: onCreateNew,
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
              l10n.khatamRestartCta,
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
