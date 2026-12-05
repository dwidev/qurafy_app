import 'package:equatable/equatable.dart';

import '../../../domain/usecases/complete_schedule_use_case.dart';
import '../../../domain/repositories/khatam_repository.dart';

abstract class TodayScheduleEvent extends Equatable {
  const TodayScheduleEvent();

  @override
  List<Object?> get props => [];
}

class LoadTodayScheduleEvent extends TodayScheduleEvent {
  const LoadTodayScheduleEvent({required this.language});

  final String language;
}

class CompleteTodayScheduleEvent extends TodayScheduleEvent {
  final CompleteScheduleWithReflectionParams params;
  final String language;

  const CompleteTodayScheduleEvent(this.params, {required this.language});

  @override
  List<Object?> get props => [params];
}

class SaveReadingSessionEvent extends TodayScheduleEvent {
  final CreateReadingSessionParams params;
  final String language;

  const SaveReadingSessionEvent(this.params, {required this.language});

  @override
  List<Object?> get props => [params];
}
