import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_schedule.dart';

abstract class TodayScheduleState extends Equatable {
  const TodayScheduleState();

  @override
  List<Object?> get props => [];
}

class TodayScheduleInitial extends TodayScheduleState {
  const TodayScheduleInitial();
}

class TodayScheduleLoading extends TodayScheduleState {
  const TodayScheduleLoading();
}

class TodayScheduleLoaded extends TodayScheduleState {
  final KhatamSchedule? schedule;

  const TodayScheduleLoaded(this.schedule);

  @override
  List<Object?> get props => [schedule];
}

class TodayScheduleCompleteSuccess extends TodayScheduleState {
  const TodayScheduleCompleteSuccess();
}

class TodayScheduleError extends TodayScheduleState {
  final String message;

  const TodayScheduleError(this.message);

  @override
  List<Object?> get props => [message];
}
