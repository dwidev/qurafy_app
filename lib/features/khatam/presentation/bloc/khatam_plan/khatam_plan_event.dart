import 'package:equatable/equatable.dart';

import '../../../domain/entities/complete_schedule_result.dart';
import '../../../domain/repositories/khatam_repository.dart';

abstract class KhatamPlanEvent extends Equatable {
  const KhatamPlanEvent();

  @override
  List<Object?> get props => [];
}

// class LoadActiveKhatamPlanEvent extends KhatamPlanEvent {
//   final bool forceRefresh;

//   const LoadActiveKhatamPlanEvent({this.forceRefresh = false});

//   @override
//   List<Object?> get props => [forceRefresh];
// }

class LoadActivePlanOverviewEvent extends KhatamPlanEvent {
  final bool forceRefresh;

  const LoadActivePlanOverviewEvent({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class LoadPlanOverviewEvent extends KhatamPlanEvent {
  final String planId;
  final bool forceRefresh;

  const LoadPlanOverviewEvent(this.planId, {this.forceRefresh = false});

  @override
  List<Object?> get props => [planId, forceRefresh];
}

class ApplyScheduleCompletedEvent extends KhatamPlanEvent {
  final CompleteScheduleResult result;

  const ApplyScheduleCompletedEvent(this.result);

  @override
  List<Object?> get props => [result];
}

class CreateNewKhatamPlanEvent extends KhatamPlanEvent {
  final CreatePlanParams params;

  const CreateNewKhatamPlanEvent(this.params);

  @override
  List<Object?> get props => [params];
}

class RegenerateKhatamPlanEvent extends KhatamPlanEvent {
  final String planId;
  final String targetDate;

  const RegenerateKhatamPlanEvent({
    required this.planId,
    required this.targetDate,
  });

  @override
  List<Object?> get props => [planId, targetDate];
}

class CancelKhatamPlanEvent extends KhatamPlanEvent {
  final String planId;

  const CancelKhatamPlanEvent(this.planId);

  @override
  List<Object?> get props => [planId];
}

class PlanCancelledNotificationEvent extends KhatamPlanEvent {
  const PlanCancelledNotificationEvent();

  @override
  List<Object?> get props => [];
}
