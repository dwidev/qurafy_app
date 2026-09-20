import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_overview.dart';
import '../../../domain/entities/khatam_plan.dart';
import '../../../domain/entities/khatam_schedule.dart';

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

  const KhatamPlanLoaded({
    required this.plan,
    this.currentSchedule,
    this.overview,
    this.paginatedSchedules = const [],
    this.activeFilter = 'all',
    this.currentPage = 1,
    this.hasNextPage = false,
    this.isLoadingMoreSchedules = false,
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
