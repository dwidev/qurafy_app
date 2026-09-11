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

  const KhatamPlanLoaded({
    required this.plan,
    this.currentSchedule,
    this.overview,
  });

  KhatamPlanLoaded copyWith({
    KhatamPlan? plan,
    KhatamSchedule? currentSchedule,
    KhatamOverview? overview,
  }) {
    return KhatamPlanLoaded(
      plan: plan ?? this.plan,
      currentSchedule: currentSchedule ?? this.currentSchedule,
      overview: overview ?? this.overview,
    );
  }

  @override
  List<Object?> get props => [plan, currentSchedule, overview];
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
