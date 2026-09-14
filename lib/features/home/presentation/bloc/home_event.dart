import 'package:equatable/equatable.dart';

import '../../../khatam/domain/entities/complete_schedule_result.dart';
import '../../../khatam/domain/entities/reading_session.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

class LoadHomeDataEvent extends HomeEvent {
  final bool forceRefresh;

  const LoadHomeDataEvent({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class ApplyHomeScheduleCompletedEvent extends HomeEvent {
  final CompleteScheduleResult result;

  const ApplyHomeScheduleCompletedEvent(this.result);

  @override
  List<Object?> get props => [result];
}

class HomePlanCancelledEvent extends HomeEvent {
  const HomePlanCancelledEvent();
}

class ApplyHomeSessionCreatedEvent extends HomeEvent {
  final ReadingSession session;

  const ApplyHomeSessionCreatedEvent(this.session);

  @override
  List<Object?> get props => [session];
}
