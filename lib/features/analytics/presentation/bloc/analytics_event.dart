import 'package:equatable/equatable.dart';

abstract class AnalyticsEvent extends Equatable {
  const AnalyticsEvent();

  @override
  List<Object?> get props => [];
}

class LoadAnalyticsEvent extends AnalyticsEvent {
  final int? month;
  final int? year;
  final int? days;
  final int? recentLimit;

  const LoadAnalyticsEvent({
    this.month,
    this.year,
    this.days,
    this.recentLimit,
  });

  @override
  List<Object?> get props => [month, year, days, recentLimit];
}

class RefreshAnalyticsEvent extends AnalyticsEvent {
  final int? month;
  final int? year;
  final int? days;
  final int? recentLimit;

  const RefreshAnalyticsEvent({
    this.month,
    this.year,
    this.days,
    this.recentLimit,
  });

  @override
  List<Object?> get props => [month, year, days, recentLimit];
}
