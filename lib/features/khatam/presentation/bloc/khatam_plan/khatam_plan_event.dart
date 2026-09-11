import 'package:equatable/equatable.dart';

import '../../../domain/repositories/khatam_repository.dart';

abstract class KhatamPlanEvent extends Equatable {
  const KhatamPlanEvent();

  @override
  List<Object?> get props => [];
}

class LoadActiveKhatamPlanEvent extends KhatamPlanEvent {
  const LoadActiveKhatamPlanEvent();
}

class LoadPlanOverviewEvent extends KhatamPlanEvent {
  final String planId;

  const LoadPlanOverviewEvent(this.planId);

  @override
  List<Object?> get props => [planId];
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
