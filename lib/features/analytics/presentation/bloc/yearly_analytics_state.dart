import 'package:equatable/equatable.dart';

import '../../domain/entities/yearly_analytics.dart';

abstract class YearlyAnalyticsState extends Equatable {
  const YearlyAnalyticsState();

  @override
  List<Object?> get props => [];
}

class YearlyAnalyticsInitial extends YearlyAnalyticsState {
  const YearlyAnalyticsInitial();
}

class YearlyAnalyticsLoading extends YearlyAnalyticsState {
  const YearlyAnalyticsLoading();
}

class YearlyAnalyticsLoaded extends YearlyAnalyticsState {
  final YearlyAnalytics data;

  const YearlyAnalyticsLoaded({required this.data});

  @override
  List<Object?> get props => [data];
}

class YearlyAnalyticsFailure extends YearlyAnalyticsState {
  final String message;

  const YearlyAnalyticsFailure(this.message);

  @override
  List<Object?> get props => [message];
}
