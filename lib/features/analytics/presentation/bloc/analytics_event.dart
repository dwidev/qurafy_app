import 'package:equatable/equatable.dart';

abstract class AnalyticsEvent extends Equatable {
  const AnalyticsEvent();

  @override
  List<Object?> get props => [];
}

class LoadAnalyticsEvent extends AnalyticsEvent {
  final int? days;
  final int? recentLimit;

  const LoadAnalyticsEvent({this.days, this.recentLimit});

  @override
  List<Object?> get props => [days, recentLimit];
}

class RefreshAnalyticsEvent extends AnalyticsEvent {
  final int? days;
  final int? recentLimit;

  const RefreshAnalyticsEvent({this.days, this.recentLimit});

  @override
  List<Object?> get props => [days, recentLimit];
}
