import 'package:equatable/equatable.dart';

import '../../../domain/usecases/complete_schedule_use_case.dart';
import '../../../domain/repositories/khatam_repository.dart';

abstract class TodayScheduleEvent extends Equatable {
  const TodayScheduleEvent();

  @override
  List<Object?> get props => [];
}

class LoadTodayScheduleEvent extends TodayScheduleEvent {
  const LoadTodayScheduleEvent();
}

class CompleteTodayScheduleEvent extends TodayScheduleEvent {
  final CompleteScheduleWithReflectionParams params;

  const CompleteTodayScheduleEvent(this.params);

  @override
  List<Object?> get props => [params];
}

class SaveReadingSessionEvent extends TodayScheduleEvent {
  final CreateReadingSessionParams params;

  const SaveReadingSessionEvent(this.params);

  @override
  List<Object?> get props => [params];
}
