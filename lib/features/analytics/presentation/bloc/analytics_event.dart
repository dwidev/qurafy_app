import 'package:equatable/equatable.dart';

abstract class AnalyticsEvent extends Equatable {
  const AnalyticsEvent();

  @override
  List<Object?> get props => [];
}

class LoadAnalyticsEvent extends AnalyticsEvent {
  final int? month;
  final int? year;
  final int? weekOffset;
  final int? days;
  final int? recentLimit;

  const LoadAnalyticsEvent({
    this.month,
    this.year,
    this.weekOffset,
    this.days,
    this.recentLimit,
  });

  @override
  List<Object?> get props => [month, year, weekOffset, days, recentLimit];
}

class RefreshAnalyticsEvent extends AnalyticsEvent {
  final int? month;
  final int? year;
  final int? weekOffset;
  final int? days;
  final int? recentLimit;

  const RefreshAnalyticsEvent({
    this.month,
    this.year,
    this.weekOffset,
    this.days,
    this.recentLimit,
  });

  @override
  List<Object?> get props => [month, year, weekOffset, days, recentLimit];
}
