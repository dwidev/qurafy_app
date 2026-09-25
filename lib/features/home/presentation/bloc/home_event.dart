import 'package:equatable/equatable.dart';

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

class HomePlanCancelledEvent extends HomeEvent {
  const HomePlanCancelledEvent();
}

class ApplyHomeSessionCreatedEvent extends HomeEvent {
  final ReadingSession session;

  const ApplyHomeSessionCreatedEvent(this.session);

  @override
  List<Object?> get props => [session];
}
