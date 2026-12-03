import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_overview.dart';
import '../../../domain/entities/khatam_plan.dart';
import '../../../domain/entities/khatam_schedule.dart';
import '../../../domain/entities/pause_result.dart';
import '../../../domain/entities/resume_result.dart';

abstract class KhatamPlanState extends Equatable {
  const KhatamPlanState();

  @override
  List<Object?> get props => [];
}

class KhatamPlanInitial extends KhatamPlanState {
  const KhatamPlanInitial();
}

class KhatamPlanLoading extends KhatamPlanState {
  const KhatamPlanLoading();
}

class KhatamPlanEmpty extends KhatamPlanState {
  const KhatamPlanEmpty();
}

class KhatamPlanLoaded extends KhatamPlanState {
  final KhatamPlan plan;
  final KhatamSchedule? currentSchedule;
  final KhatamOverview? overview;
  final List<KhatamSchedule> paginatedSchedules;

  /// Filter yang sedang tampil di timeline. Satu nilai per pilihan di sheet —
  /// `'all'`, `'today'`, `'upcoming'`, `'completed'` — sehingga UI cukup
  /// membandingkannya untuk menentukan chip mana yang menyala.
  ///
  /// `'today'` **bukan** status jadwal: di wire ia terkirim sebagai
  /// `from=today` dengan `status=all` (§3.9). Karena itu nilainya disimpan
  /// terpisah di sini, bukan disamakan dengan `'all'`.
  final String activeFilter;

  /// Filter tanggal aktif: `'today'` saat chip "Hari ini" menyala, `null` saat
  /// seluruh jadwal ditampilkan. Dikirim apa adanya sebagai `from` (§3.9).
  final String? activeFrom;

  final int currentPage;
  final bool hasNextPage;
  final bool isLoadingMoreSchedules;

  /// Hasil aksi Mode Jeda. Sekali pakai: listener menampilkan dialog/snackbar
  /// lalu mengirim `ClearPlanActionFeedbackEvent`.
  final PauseResult? pauseResult;
  final ResumeResult? resumeResult;
  final bool isActionInProgress;
  final String? actionError;
  final String? actionErrorCode;

  const KhatamPlanLoaded({
    required this.plan,
    this.currentSchedule,
    this.overview,
    this.paginatedSchedules = const [],
    this.activeFilter = 'all',
    this.activeFrom,
    this.currentPage = 1,
    this.hasNextPage = false,
    this.isLoadingMoreSchedules = false,
    this.pauseResult,
    this.resumeResult,
    this.isActionInProgress = false,
    this.actionError,
    this.actionErrorCode,
  });

  /// Chip "Hari ini" sedang menyala.
  bool get isTodayFilterActive => activeFilter == 'today';

  /// Status yang dikirim ke server untuk filter aktif saat ini. `'today'`
  /// berarti seluruh status dalam rentang tanggal — jadi `all`.
  String get wireStatus => activeFilter == 'today' ? 'all' : activeFilter;

  KhatamPlanLoaded copyWith({
    KhatamPlan? plan,
    KhatamSchedule? currentSchedule,
    KhatamOverview? overview,
    List<KhatamSchedule>? paginatedSchedules,
    String? activeFilter,
    String? activeFrom,
    bool clearActiveFrom = false,
    int? currentPage,
    bool? hasNextPage,
    bool? isLoadingMoreSchedules,
    PauseResult? pauseResult,
    ResumeResult? resumeResult,
    bool? isActionInProgress,
    String? actionError,
    String? actionErrorCode,
    bool clearActionFeedback = false,
  }) {
    return KhatamPlanLoaded(
      plan: plan ?? this.plan,
      currentSchedule: currentSchedule ?? this.currentSchedule,
      overview: overview ?? this.overview,
      paginatedSchedules: paginatedSchedules ?? this.paginatedSchedules,
      activeFilter: activeFilter ?? this.activeFilter,
      activeFrom: clearActiveFrom ? null : (activeFrom ?? this.activeFrom),
      currentPage: currentPage ?? this.currentPage,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isLoadingMoreSchedules:
          isLoadingMoreSchedules ?? this.isLoadingMoreSchedules,
      pauseResult: clearActionFeedback
          ? null
          : (pauseResult ?? this.pauseResult),
      resumeResult: clearActionFeedback
          ? null
          : (resumeResult ?? this.resumeResult),
      isActionInProgress: isActionInProgress ?? this.isActionInProgress,
      actionError: clearActionFeedback
          ? null
          : (actionError ?? this.actionError),
      actionErrorCode: clearActionFeedback
          ? null
          : (actionErrorCode ?? this.actionErrorCode),
    );
  }

  @override
  List<Object?> get props => [
    plan,
    currentSchedule,
    overview,
    paginatedSchedules,
    activeFilter,
    activeFrom,
    currentPage,
    hasNextPage,
    isLoadingMoreSchedules,
    pauseResult,
    resumeResult,
    isActionInProgress,
    actionError,
    actionErrorCode,
  ];
}

class KhatamPlanActionSuccess extends KhatamPlanState {
  final String message;

  const KhatamPlanActionSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class KhatamPlanError extends KhatamPlanState {
  final String message;

  const KhatamPlanError(this.message);

  @override
  List<Object?> get props => [message];
}
