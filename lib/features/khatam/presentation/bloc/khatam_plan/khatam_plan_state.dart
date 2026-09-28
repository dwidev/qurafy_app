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
  final String activeFilter; // 'all', 'upcoming', 'completed'
  final int currentPage;
  final bool hasNextPage;
  final bool isLoadingMoreSchedules;

  /// Hasil aksi Mode Jeda. Sekali pakai: listener menampilkan dialog/snackbar
  /// lalu mengirim `ClearPlanActionFeedbackEvent`.
  final PauseResult? pauseResult;
  final ResumeResult? resumeResult;
  final bool isActionInProgress;
  final String? actionError;

  /// Alasan menjeda yang diketik pengguna. Server belum menyimpannya, jadi
  /// nilainya hanya bertahan selama sesi ini.
  final String? pauseNote;

  const KhatamPlanLoaded({
    required this.plan,
    this.currentSchedule,
    this.overview,
    this.paginatedSchedules = const [],
    this.activeFilter = 'all',
    this.currentPage = 1,
    this.hasNextPage = false,
    this.isLoadingMoreSchedules = false,
    this.pauseResult,
    this.resumeResult,
    this.isActionInProgress = false,
    this.actionError,
    this.pauseNote,
  });

  KhatamPlanLoaded copyWith({
    KhatamPlan? plan,
    KhatamSchedule? currentSchedule,
    KhatamOverview? overview,
    List<KhatamSchedule>? paginatedSchedules,
    String? activeFilter,
    int? currentPage,
    bool? hasNextPage,
    bool? isLoadingMoreSchedules,
    PauseResult? pauseResult,
    ResumeResult? resumeResult,
    bool? isActionInProgress,
    String? actionError,
    String? pauseNote,
    bool clearActionFeedback = false,
    bool clearPauseNote = false,
  }) {
    return KhatamPlanLoaded(
      plan: plan ?? this.plan,
      currentSchedule: currentSchedule ?? this.currentSchedule,
      overview: overview ?? this.overview,
      paginatedSchedules: paginatedSchedules ?? this.paginatedSchedules,
      activeFilter: activeFilter ?? this.activeFilter,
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
      pauseNote: clearPauseNote ? null : (pauseNote ?? this.pauseNote),
    );
  }

  @override
  List<Object?> get props => [
    plan,
    currentSchedule,
    overview,
    paginatedSchedules,
    activeFilter,
    currentPage,
    hasNextPage,
    isLoadingMoreSchedules,
    pauseResult,
    resumeResult,
    isActionInProgress,
    actionError,
    pauseNote,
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
