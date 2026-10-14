import 'package:equatable/equatable.dart';

abstract class YearlyAnalyticsEvent extends Equatable {
  const YearlyAnalyticsEvent();

  @override
  List<Object?> get props => [];
}

class LoadYearlyAnalyticsEvent extends YearlyAnalyticsEvent {
  final int year;

  const LoadYearlyAnalyticsEvent({required this.year});

  @override
  List<Object?> get props => [year];
}
