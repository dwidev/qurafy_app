import 'package:equatable/equatable.dart';

import '../../domain/entities/analytics_period.dart';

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

  /// Rentang hitung `speedInsight`; lihat [AnalyticsPeriod].
  final AnalyticsPeriod? period;

  const LoadAnalyticsEvent({
    this.month,
    this.year,
    this.weekOffset,
    this.days,
    this.recentLimit,
    this.period,
  });

  @override
  List<Object?> get props => [
    month,
    year,
    weekOffset,
    days,
    recentLimit,
    period,
  ];
}

class RefreshAnalyticsEvent extends AnalyticsEvent {
  final int? month;
  final int? year;
  final int? weekOffset;
  final int? days;
  final int? recentLimit;

  /// Rentang hitung `speedInsight`; lihat [AnalyticsPeriod].
  final AnalyticsPeriod? period;

  const RefreshAnalyticsEvent({
    this.month,
    this.year,
    this.weekOffset,
    this.days,
    this.recentLimit,
    this.period,
  });

  @override
  List<Object?> get props => [
    month,
    year,
    weekOffset,
    days,
    recentLimit,
    period,
  ];
}
